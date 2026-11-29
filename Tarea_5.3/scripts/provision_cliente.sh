#!/usr/bin/env bash
# ==============================================================================
# Aprovisionamiento Nodo CLIENTE (Pruebas de Validación y Consumo de Servicios)
# IP Asignada dinámicamente vía DHCP (10.55.0.100 - 150)
# ==============================================================================

set -euo pipefail

echo "[*] [CLIENTE] Configurando herramientas de prueba en nodo cliente..."

export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y dnsutils curl net-tools traceroute ca-certificates mariadb-client

# Asegurar resolución mediante servidor DNS de laboratorio (10.55.0.10)
cat <<EOF > /etc/resolv.conf
nameserver 10.55.0.10
search lab.test
EOF

# Obtener e instalar certificado SSL del servidor Web para validación HTTPS estricta
mkdir -p /usr/local/share/ca-certificates/u5_lab
echo -n | openssl s_client -connect 10.55.0.20:443 -servername web.lab.test 2>/dev/null \
  | openssl x509 > /usr/local/share/ca-certificates/u5_lab/web_lab.crt || true

update-ca-certificates || true

echo "[+] [CLIENTE] Nodo cliente listo para ejecutar batería de pruebas."
