#!/usr/bin/env bash
# ==============================================================================
# Script de pruebas ejecutado dentro de las máquinas virtuales (In-Guest)
# Comprueba:
#   - Conectividad interna entre servidor-a y servidor-b (Host-Only)
#   - Salida a Internet a través de NAT
#   - Acceso al servicio Web
#   - Trazas de ruta (traceroute)
# ==============================================================================

set -u

PEER_IP="${1:-192.168.56.12}"
INTERNET_TARGET="8.8.8.8"

echo "=========================================================="
echo " Ejecutando pruebas de conectividad desde $(hostname) "
echo "=========================================================="

echo -e "\n[1] Prueba ICMP (Ping) hacia nodo par (${PEER_IP}):"
if ping -c 3 "${PEER_IP}" > /dev/null 2>&1; then
    echo "    [OK] Conectividad directa en segmento Host-Only establecida."
else
    echo "    [FALLO] Sin respuesta de ${PEER_IP}."
fi

echo -e "\n[2] Prueba de resolución y salida a Internet vía NAT (${INTERNET_TARGET}):"
if ping -c 3 "${INTERNET_TARGET}" > /dev/null 2>&1; then
    echo "    [OK] Salida a Internet operativa vía interfaz NAT."
else
    echo "    [FALLO] No hay salida a Internet."
fi

echo -e "\n[3] Prueba de consulta HTTP al servidor par:"
if curl -s -m 3 "http://${PEER_IP}" | grep -q "Servidor Activo"; then
    echo "    [OK] Servicio HTTP accesible entre máquinas virtuales."
else
    echo "    [FALLO / BLOQUEADO] No se pudo obtener respuesta HTTP de ${PEER_IP}."
fi

echo -e "\n[4] Trazas de ruta hacia el exterior (Traceroute):"
traceroute -m 5 "${INTERNET_TARGET}" 2>/dev/null || echo "Traceroute finalizado."

echo -e "\n[5] Prueba de aislamiento entre hipervisores (VirtualBox -> Hyper-V 192.168.100.10):"
if ping -c 2 -W 2 192.168.100.10 > /dev/null 2>&1; then
    echo "    [AVISO] Se alcanzó 192.168.100.10 (verificar enrutamiento en host)."
else
    echo "    [OK - AISLADO] Sin ruta directa hacia el segmento interno de Hyper-V."
fi

echo -e "\n[6] Verificación de carpeta compartida montada:"
if [ -d "/mnt/shared" ]; then
    echo "    [OK] Directorio /mnt/shared disponible. Contenido:"
    ls -la /mnt/shared
else
    echo "    [AVISO] /mnt/shared no montado."
fi

echo -e "\n[+] Pruebas in-guest finalizadas."
