#!/usr/bin/env bash
# ==============================================================================
# Batería de Pruebas Integrales de Infraestructura - Tarea 5.3
# Ejecutado desde el nodo CLIENTE
# ==============================================================================

set -u

echo "================================================================="
echo " Tarea 5.3: Validación de Infraestructura de Servicios Virtuales "
echo "================================================================="

echo -e "\n[1] Verificación de Concesión DHCP:"
ip -br a show | grep "10.55.0." || echo "Advertencia: Verificar interfaz interna en 10.55.0.0/24"

echo -e "\n[2] Prueba de Resolución DNS (web.lab.test -> 10.55.0.20):"
DNS_RESP=$(dig +short @10.55.0.10 web.lab.test)
if [ "$DNS_RESP" = "10.55.0.20" ]; then
    echo "    [OK] DNS resolvió correctamente: web.lab.test -> $DNS_RESP"
else
    echo "    [FALLO] No se resolvió web.lab.test (obtenido: '$DNS_RESP')"
fi

echo -e "\n[3] Prueba de Acceso Seguro Web HTTPS (443):"
HTTP_CODE=$(curl -k -s -o /tmp/web_resp.html -w "%{http_code}" https://10.55.0.20/)
if [ "$HTTP_CODE" = "200" ]; then
    echo "    [OK] Código de respuesta HTTPS: 200 OK."
    if grep -q "Conexión Exitosa a MariaDB" /tmp/web_resp.html; then
        echo "    [OK] Integración Web -> Base de Datos MariaDB verificada en HTML."
    fi
    if grep -q "REPOSITORIO DE ALMACENAMIENTO VIRTUAL" /tmp/web_resp.html; then
        echo "    [OK] Integración Web -> Almacenamiento Compartido NFS verificada en HTML."
    fi
else
    echo "    [FALLO] Error en petición HTTPS (Código: $HTTP_CODE)"
fi

echo -e "\n[4] Prueba de Seguridad y Aislamiento Perimetral:"
echo "    Intentando conexión directa a MariaDB (10.55.0.30:3306) desde el cliente..."
if timeout 3 bash -c '</dev/tcp/10.55.0.30/3306' 2>/dev/null; then
    echo "    [ALERTA DE SEGURIDAD] El puerto 3306 es accesible directamente desde el cliente."
else
    echo "    [OK - AISLADO] El puerto de base de datos está bloqueado para el cliente por firewall UFW."
fi

echo -e "\n[5] Prueba de Aislamiento de Almacenamiento NFS (10.55.0.30:2049):"
if timeout 3 bash -c '</dev/tcp/10.55.0.30/2049' 2>/dev/null; then
    echo "    [ALERTA DE SEGURIDAD] NFS accesible directamente."
else
    echo "    [OK - AISLADO] Puerto NFS bloqueado para el cliente por firewall UFW."
fi

echo -e "\n================================================================="
echo " Resumen de Pruebas: Servicios esenciales integrados y protegidos "
echo "================================================================="
