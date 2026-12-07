#!/usr/bin/env bash
# ==============================================================================
# Aprovisionamiento Nodo INFRA (DNS y DHCP) - Tarea 5.3
# IP Fija: 10.55.0.10 en red interna aislada
# ==============================================================================

set -euo pipefail

echo "[*] [INFRA] Configurando servidor DNS y DHCP con Dnsmasq..."

export DEBIAN_FRONTEND=noninteractive
if ! getent hosts archive.ubuntu.com >/dev/null 2>&1; then
    echo "nameserver 8.8.8.8" > /etc/resolv.conf
fi
sed -i 's|https\?://mirrors\.edge\.kernel\.org/ubuntu|http://archive.ubuntu.com/ubuntu|g' /etc/apt/sources.list
apt-get update -y
# Deshabilitar systemd-resolved en puerto 53 para evitar conflicto con dnsmasq
systemctl stop systemd-resolved || true
systemctl disable systemd-resolved || true
rm -f /etc/resolv.conf
echo "nameserver 8.8.8.8" > /etc/resolv.conf

apt-get install -y dnsmasq net-tools ufw

# Configuración de Dnsmasq para la red interna aislada (10.55.0.0/24)
cat <<EOF > /etc/dnsmasq.conf
# Interfaces y opciones generales
listen-address=10.55.0.10,127.0.0.1
bind-interfaces
domain=lab.test

# Mapeo DNS local
address=/infra.lab.test/10.55.0.10
address=/web.lab.test/10.55.0.20
address=/datos.lab.test/10.55.0.30

# Ámbito DHCP para clientes de la red interna
dhcp-range=10.55.0.100,10.55.0.150,255.255.255.0,12h
dhcp-option=option:router,10.55.0.10
dhcp-option=option:dns-server,10.55.0.10
dhcp-option=option:domain-name,lab.test

# Registro de eventos
log-queries
log-dhcp
EOF

systemctl restart dnsmasq
systemctl enable dnsmasq

# Configuración de Firewall UFW
ufw default allow outgoing
ufw default deny incoming
ufw allow 22/tcp
ufw allow 53/udp
ufw allow 53/tcp
ufw allow 67/udp
ufw --force enable

echo "[+] [INFRA] Servidor DNS (10.55.0.10) y DHCP (10.55.0.100-150) operativo."
