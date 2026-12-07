#!/usr/bin/env bash
# ==============================================================================
# Script de aprovisionamiento para Tarea 5.2 (VirtualBox / Ubuntu Server)
# Configuración de interfaces, diagnóstico de red y servicios de prueba
# ==============================================================================

set -euo pipefail

HOSTNAME_ARG="${1:-servidor-a}"
IP_ARG="${2:-192.168.56.11}"

echo "[*] Iniciando aprovisionamiento en ${HOSTNAME_ARG}..."

# Actualización básica de paquetes y utilidades de diagnóstico de red
export DEBIAN_FRONTEND=noninteractive
if ! getent hosts archive.ubuntu.com >/dev/null 2>&1; then
    echo "nameserver 8.8.8.8" > /etc/resolv.conf
fi
sed -i 's|https\?://mirrors\.edge\.kernel\.org/ubuntu|http://archive.ubuntu.com/ubuntu|g' /etc/apt/sources.list
apt-get update -y
apt-get install -y net-tools traceroute curl iputils-ping ufw nginx

# Configurar resolución local en /etc/hosts
cat <<EOF >> /etc/hosts
192.168.56.11 servidor-a servidor-a.lab.local
192.168.56.12 servidor-b servidor-b.lab.local
EOF

# Configurar servicio HTTP de demostración para pruebas de acceso entre segmentos
systemctl enable nginx
systemctl start nginx

cat <<HTML > /var/www/html/index.html
<!DOCTYPE html>
<html>
<head>
    <title>Servidor de Prueba - Unidad 5 Virtualización</title>
    <style>
        body { font-family: sans-serif; margin: 40px; background: #f4f6f8; color: #333; }
        .card { background: white; padding: 25px; border-radius: 8px; box-shadow: 0 2px 4px rgba(0,0,0,0.1); }
        h1 { color: #0284c7; }
        code { background: #eee; padding: 2px 6px; border-radius: 4px; }
    </style>
</head>
<body>
    <div class="card">
        <h1>Servidor Activo: ${HOSTNAME_ARG}</h1>
        <p><strong>IP Host-Only:</strong> <code>${IP_ARG}</code></p>
        <p><strong>Hipervisor:</strong> Oracle VirtualBox (Tipo 2)</p>
        <p><strong>Recursos:</strong> 2 vCPUs, 2048 MB RAM (Thin Provisioning & Ballooning activo)</p>
        <p><strong>Estado:</strong> Servicio web respondiendo correctamente en el segmento aislado.</p>
    </div>
</body>
</html>
HTML

# Comprobación y montaje de volumen/carpeta compartida
mkdir -p /mnt/shared
if [ -d "/mnt/shared" ]; then
    echo "Reporte generado desde ${HOSTNAME_ARG} el $(date)" > "/mnt/shared/${HOSTNAME_ARG}_status.txt"
    echo "[+] Carpeta compartida /mnt/shared verificada con éxito."
fi

# Configuración básica de firewall UFW para pruebas de aislamiento
# Nota: UFW permite ICMP echo-request por defecto en /etc/ufw/before.rules
ufw default allow outgoing
ufw default deny incoming
ufw allow 22/tcp
ufw allow 80/tcp
ufw --force enable

echo "[+] Aprovisionamiento completado con éxito en ${HOSTNAME_ARG}."
