#!/usr/bin/env bash
# ==============================================================================
# Aprovisionamiento Nodo DATOS (Base de Datos & Almacenamiento Compartido)
# IP Fija: 10.55.0.30 en red interna aislada
# ==============================================================================

set -euo pipefail

echo "[*] [DATOS] Configurando MariaDB y Almacenamiento NFS..."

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
apt-get install -y mariadb-server nfs-kernel-server ufw net-tools

# 1. Configuración de MariaDB
# Permitir escuchar en la IP interna del cluster
sed -i 's/^bind-address.*/bind-address = 10.55.0.30/' /etc/mysql/mariadb.conf.d/50-server.cnf || true
systemctl restart mariadb
systemctl enable mariadb

# Inicializar Base de Datos, Tablas y Usuario de Aplicación
mariadb <<SQL
CREATE DATABASE IF NOT EXISTS u5_integrador;
USE u5_integrador;

CREATE TABLE IF NOT EXISTS inventario (
    id INT AUTO_INCREMENT PRIMARY KEY,
    servicio VARCHAR(100) NOT NULL,
    nodo VARCHAR(50) NOT NULL,
    estado VARCHAR(20) NOT NULL,
    fecha TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO inventario (servicio, nodo, estado) VALUES
('DNS Dnsmasq', 'infra.lab.test', 'ACTIVO'),
('DHCP Server', 'infra.lab.test', 'ACTIVO'),
('Web Nginx HTTPS', 'web.lab.test', 'ACTIVO'),
('MariaDB Database', 'datos.lab.test', 'ACTIVO'),
('NFS Shared Storage', 'datos.lab.test', 'ACTIVO');

-- Crear usuario autorizado exclusivamente desde el servidor Web (10.55.0.20)
CREATE USER IF NOT EXISTS 'app_user'@'10.55.0.20' IDENTIFIED BY 'SecureLabPass2026!';
GRANT ALL PRIVILEGES ON u5_integrador.* TO 'app_user'@'10.55.0.20';
FLUSH PRIVILEGES;
SQL

# 2. Configuración de Almacenamiento Compartido (NFS)
STORAGE_DIR="/srv/nfs_storage"
mkdir -p "${STORAGE_DIR}/data"
chmod -R 777 "${STORAGE_DIR}"

cat <<TXT > "${STORAGE_DIR}/data/datos_compartidos.txt"
=====================================================
 REPOSITORIO DE ALMACENAMIENTO VIRTUAL CENTRALIZADO
 Unidad 5 - Proyecto Integrador de Virtualización
=====================================================
Nodo Origen: datos.lab.test (10.55.0.30)
Protocolo: NFSv4 / POSIX Shared Volume
Permisos: Restringido al nodo Web (10.55.0.20)
TXT

# Exportar volumen NFS exclusivamente hacia el nodo Web (10.55.0.20)
cat <<EOF > /etc/exports
${STORAGE_DIR} 10.55.0.20(rw,sync,no_subtree_check,no_root_squash)
EOF

exportfs -ra
systemctl restart nfs-kernel-server
systemctl enable nfs-kernel-server

# 3. Reglas de Firewall UFW (Seguridad y Aislamiento Estricto)
ufw default allow outgoing
ufw default deny incoming
ufw allow 22/tcp

# MySQL/MariaDB: Permitido ÚNICAMENTE desde nodo web (10.55.0.20)
ufw allow from 10.55.0.20 to 10.55.0.30 port 3306 proto tcp

# NFS: Permitido ÚNICAMENTE desde nodo web (10.55.0.20)
ufw allow from 10.55.0.20 to 10.55.0.30 port 2049 proto tcp

ufw --force enable

echo "[+] [DATOS] Base de Datos MariaDB y NFS configurados con aislamiento perimetral."
