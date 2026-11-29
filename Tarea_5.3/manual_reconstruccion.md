# Manual de Reconstrucción Paso a Paso — Tarea 5.3

**Proyecto Integrador:** Virtualización de Servicios y Migración de Infraestructura  
**Objetivo:** Guía operativa para reconstruir, aprovisionar, verificar y restaurar la infraestructura multicapa en cualquier equipo anfitrión.

---

## 1. Requisitos Previos del Anfitrión

1. **Hipervisor:** Oracle VirtualBox (versión 6.1 o 7.0+) instalado.
2. **Herramienta de Orquestación:** Vagrant instalado y disponible en el PATH.
3. **Recursos de Hardware Mínimos:**
   - Procesador con virtualización VT-x / AMD-V activada en BIOS/UEFI.
   - 8 GB de Memoria RAM física (la topología consume ~6 GB dinámicos).
   - 25 GB de espacio libre en disco (aprovisionamiento fino / thin provisioning).

---

## 2. Despliegue Automatizado de la Infraestructura

Ejecutar los siguientes comandos en PowerShell dentro del directorio `Unidad_5/Tarea_5.3/`:

```powershell
# 1. Validar la sintaxis del archivo Vagrantfile
vagrant validate

# 2. Iniciar el despliegue de los 4 nodos (infra, datos, web, cliente)
vagrant up

# 3. Comprobar el estado de ejecución de las máquinas virtuales
vagrant status
```

### Orden de Aprovisionamiento Ejecutado por Vagrant:
1. **`infra` (`10.55.0.10`):** Instala Dnsmasq, levanta el DNS para la zona `lab.test` y habilita el servidor DHCP en el rango `10.55.0.100 - 150`.
2. **`datos` (`10.55.0.30`):** Instala MariaDB, crea la base `u5_integrador`, la tabla `inventario` y los usuarios de aplicación. Configura y exporta el volumen NFS en `/srv/nfs_storage`.
3. **`web` (`10.55.0.20`):** Genera certificados SSL/TLS con SAN para `web.lab.test`, monta el volumen NFS en `/mnt/storage`, despliega Nginx con HTTPS (443) y publica la aplicación web en PHP.
4. **`cliente` (DHCP):** Solicita dirección IP dinámica al nodo `infra`, importa el certificado SSL para confianza del navegador/curl y prepara las herramientas de diagnóstico.

---

## 3. Verificación y Pruebas de Servicios

Para ejecutar la batería completa de pruebas automáticas:

```powershell
# Conectarse al nodo cliente por SSH
vagrant ssh cliente

# Ejecutar el script de pruebas automatizadas
bash /vagrant/scripts/test_infrastructure.sh
```

### Comandos de Verificación Manual (desde el cliente):
- **Verificar IP asignada por DHCP:**
  ```bash
  ip -br a
  ```
- **Probar resolución de nombres DNS:**
  ```bash
  dig @10.55.0.10 web.lab.test +short
  # Debe responder: 10.55.0.20
  ```
- **Probar acceso web seguro HTTPS:**
  ```bash
  curl -k -i https://10.55.0.20/
  # Debe responder HTTP/2 200 OK con el contenido dinámico de la base de datos
  ```
- **Validar aislamiento de base de datos:**
  ```bash
  nc -zv -w 3 10.55.0.30 3306
  # Debe arrojar Timeout / Connection Refused (bloqueado por firewall UFW)
  ```

---

## 4. Prueba de Contingencia: Snapshot y Restauración en Caliente

Para reproducir la prueba de recuperación ante desastres solicitada en la actividad:

```powershell
# Ejecutar el script automatizado de contingencia desde PowerShell
powershell -ExecutionPolicy Bypass -File .\scripts\manage_snapshots.ps1
```

### Procedimiento Manual:
1. **Tomar Instantánea en Caliente:**
   ```powershell
   vagrant snapshot save web Snapshot_Golden_State
   ```
2. **Simular Fallo Crítico (Corrupción del servicio Web):**
   ```powershell
   vagrant ssh web -c "sudo systemctl stop nginx && sudo rm -f /etc/nginx/sites-enabled/default"
   ```
3. **Comprobar la Caída:**
   Intentar acceder a `https://10.55.0.20` -> Fallo de conexión confirmado.
4. **Restaurar el Snapshot:**
   ```powershell
   vagrant snapshot restore web Snapshot_Golden_State
   ```
5. **Comprobar Recuperación Inmediata:**
   El servicio Nginx y la conexión a MariaDB vuelven a estar 100% operativos.

---

## 5. Exportación de Plantilla / Appliance Virtual (OVA)

Para exportar la máquina virtual configurada a formato OVA estándar:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\export_appliance.ps1
```

El archivo empaquetado resultante se almacenará en `Unidad_5/Tarea_5.3/appliances/U5-Tarea5.3-web.ova` listo para ser importado en cualquier plataforma de virtualización compatible con OVF/OVA.
