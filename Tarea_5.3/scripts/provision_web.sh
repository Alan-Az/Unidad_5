#!/usr/bin/env bash
# ==============================================================================
# Aprovisionamiento Nodo WEB (Servidor Nginx HTTPS, Aplicación y Cliente NFS)
# IP Fija: 10.55.0.20 en red interna aislada
# ==============================================================================

set -euo pipefail

echo "[*] [WEB] Configurando Servidor HTTPS, Conexión a Base de Datos y NFS..."

export DEBIAN_FRONTEND=noninteractive
cat <<'APT' > /etc/apt/apt.conf.d/99fix-vbox-nat
Acquire::ForceIPv4 "true";
Acquire::http::Pipeline-Depth "0";
Acquire::https::Pipeline-Depth "0";
Acquire::Retries "5";
APT
if ! getent hosts archive.ubuntu.com >/dev/null 2>&1; then
    echo "nameserver 8.8.8.8" > /etc/resolv.conf
fi
sed -i 's|https\?://mirrors\.edge\.kernel\.org/ubuntu|http://archive.ubuntu.com/ubuntu|g' /etc/apt/sources.list
apt-get update -y
apt-get install -y nginx php-fpm php-mysql nfs-common openssl mariadb-client ufw curl

# 1. Montaje de Almacenamiento Compartido NFS desde nodo DATOS (10.55.0.30)
mkdir -p /mnt/storage
mount -t nfs 10.55.0.30:/srv/nfs_storage /mnt/storage || echo "[!] Advertencia: Verificar disponibilidad del nodo datos antes de montar."

# Agregar a fstab para persistencia
if ! grep -q "10.55.0.30:/srv/nfs_storage" /etc/fstab; then
    echo "10.55.0.30:/srv/nfs_storage /mnt/storage nfs defaults,_netdev 0 0" >> /etc/fstab
fi

# 2. Generación de Certificados SSL/TLS con SAN (Subject Alternative Name) para HTTPS
SSL_DIR="/etc/ssl/u5_lab"
mkdir -p "${SSL_DIR}"

cat <<EOF > "${SSL_DIR}/openssl.cnf"
[req]
distinguished_name = req_distinguished_name
x509_extensions = v3_req
prompt = no

[req_distinguished_name]
C = MX
ST = CDMX
L = Mexico
O = IT Superior
OU = Virtualizacion U5
CN = web.lab.test

[v3_req]
keyUsage = keyEncipherment, dataEncipherment
extendedKeyUsage = serverAuth
subjectAltName = @alt_names

[alt_names]
DNS.1 = web.lab.test
DNS.2 = localhost
IP.1 = 10.55.0.20
EOF

openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout "${SSL_DIR}/web.key" \
  -out "${SSL_DIR}/web.crt" \
  -config "${SSL_DIR}/openssl.cnf"

chmod 600 "${SSL_DIR}/web.key"
chmod 644 "${SSL_DIR}/web.crt"

# 3. Aplicación Web Dinámica (PHP) con integración a DB MariaDB y Almacenamiento NFS
cat <<'PHP' > /var/www/html/index.php
<?php
header('Content-Type: text/html; charset=UTF-8');
$db_host = "10.55.0.30";
$db_user = "app_user";
$db_pass = "SecureLabPass2026!";
$db_name = "u5_integrador";

$db_status = "Desconectado";
$records = [];

try {
    $mysqli = new mysqli($db_host, $db_user, $db_pass, $db_name);
    if (!$mysqli->connect_errno) {
        $db_status = "Conexión Exitosa a MariaDB ($db_host)";
        $res = $mysqli->query("SELECT id, servicio, nodo, estado, fecha FROM inventario");
        if ($res) {
            while ($row = $res->fetch_assoc()) {
                $records[] = $row;
            }
        }
    }
} catch (Exception $e) {
    $db_status = "Error: " . $e->getMessage();
}

$storage_file = "/mnt/storage/data/datos_compartidos.txt";
$storage_content = file_exists($storage_file) ? file_get_contents($storage_file) : "Almacenamiento NFS no disponible.";
?>
<!DOCTYPE html>
<html>
<head>
    <title>Portal Integrador - Unidad 5 Virtualización</title>
    <style>
        body { font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; background: #0f172a; color: #f8fafc; margin: 0; padding: 30px; }
        .container { max-width: 900px; margin: auto; background: #1e293b; padding: 30px; border-radius: 12px; box-shadow: 0 4px 15px rgba(0,0,0,0.5); }
        h1 { color: #38bdf8; border-bottom: 2px solid #334155; padding-bottom: 12px; }
        .badge { background: #10b981; color: white; padding: 4px 10px; border-radius: 4px; font-weight: bold; }
        .badge-err { background: #ef4444; }
        table { width: 100%; border-collapse: collapse; margin-top: 20px; }
        th, td { border: 1px solid #334155; padding: 12px; text-align: left; }
        th { background: #334155; color: #38bdf8; }
        pre { background: #0f172a; padding: 15px; border-radius: 6px; overflow-x: auto; color: #a5f3fc; }
    </style>
</head>
<body>
<div class="container">
    <h1>Panel Integrador de Servicios Virtuales (HTTPS)</h1>
    <p><strong>Nodo Web:</strong> <code>web.lab.test (10.55.0.20)</code> | <strong>Cifrado:</strong> TLSv1.3 Activo</p>
    <p><strong>Estado Base de Datos:</strong> <span class="badge"><?= htmlspecialchars($db_status) ?></span></p>

    <h3>Inventario de Servicios Registrados en MariaDB</h3>
    <table>
        <tr><th>ID</th><th>Servicio</th><th>Nodo Host</th><th>Estado</th><th>Fecha Registro</th></tr>
        <?php foreach ($records as $r): ?>
        <tr>
            <td><?= $r['id'] ?></td>
            <td><strong><?= htmlspecialchars($r['servicio']) ?></strong></td>
            <td><?= htmlspecialchars($r['nodo']) ?></td>
            <td><span class="badge"><?= htmlspecialchars($r['estado']) ?></span></td>
            <td><?= htmlspecialchars($r['fecha']) ?></td>
        </tr>
        <?php endforeach; ?>
    </table>

    <h3>Contenido del Almacenamiento Compartido (NFS: 10.55.0.30)</h3>
    <pre><?= htmlspecialchars($storage_content) ?></pre>
</div>
</body>
</html>
PHP

# 4. Configuración de Sitio Nginx con HTTPS
cat <<EOF > /etc/nginx/sites-available/default
server {
    listen 80;
    server_name web.lab.test;
    return 301 https://\$host\$request_uri;
}

server {
    listen 443 ssl http2;
    server_name web.lab.test;

    ssl_certificate /etc/ssl/u5_lab/web.crt;
    ssl_certificate_key /etc/ssl/u5_lab/web.key;

    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;

    root /var/www/html;
    index index.php index.html;

    location / {
        try_files \$uri \$uri/ =404;
    }

    location ~ \.php$ {
        include snippets/fastcgi-php.conf;
        fastcgi_pass unix:/run/php/php-fpm.sock;
    }
}
EOF

# Ajustar versión de PHP en socket
PHP_SOCK=$(find /run/php/ -name "php*-fpm.sock" | head -n 1)
if [ -n "$PHP_SOCK" ]; then
    sed -i "s|unix:/run/php/php-fpm.sock|unix:$PHP_SOCK|" /etc/nginx/sites-available/default
fi

systemctl restart nginx
systemctl enable nginx

# 5. Configurar UFW
ufw default allow outgoing
ufw default deny incoming
ufw allow 22/tcp
ufw allow 80/tcp
ufw allow 443/tcp
ufw --force enable

echo "[+] [WEB] Servidor Nginx HTTPS (443) y aplicación desplegados correctamente."
