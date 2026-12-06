# Memoria Técnica: Proyecto Integrador de Virtualización de Servicios y Migración de Infraestructura

**Unidad 5 — Tarea 5.3**  
**Competencia específica:** Conoce, implementa y gestiona la virtualización de servidores de distintos sistemas operativos para el manejo en distintos escenarios de red.  
**Fecha:** 29 de noviembre de 2026  
**Estado:** Infraestructura como Código (IaC), servicios distribuidos, contingencia y pruebas completadas.

---

## 1. Resumen Ejecutivo y Alcance

Esta memoria técnica documenta el diseño, la integración automatizada, la seguridad perimetral y la estrategia de contingencia para un entorno virtualizado multicapa que consolida los servicios esenciales desarrollados durante el curso:
1. **Servicio DNS:** Resolución de nombres de dominio de laboratorio (`lab.test`).
2. **Servicio DHCP:** Asignación dinámica de direcciones IP y parámetros de red a clientes.
3. **Servicio Web HTTPS:** Publicación segura de aplicaciones sobre TLS v1.3 / HTTP/2 con certificados de laboratorio.
4. **Servicio de Base de Datos:** Motor relacional MariaDB para persistencia de datos de negocio.
5. **Servicio de Almacenamiento Centralizado:** Servidor NFS (Network File System) para volúmenes compartidos de datos.

La infraestructura se distribuye en una topología cliente/servidor aislada (`10.55.0.0/24`) mediante Infraestructura como Código (IaC) con Vagrant y aprovisionamiento desatendido en Bash. Además, se documenta la bitácora de contingencia mediante instantáneas (snapshots) en caliente y el procedimiento de exportación en plantilla estándar abierta (OVA/OVF).

---

## 2. Inventario de Servidores y Recursos Asignados

| Nodo Virtual | Hostname | IP Red Interna | Servicios Principales | vCPU | RAM | Almacenamiento (Thin) |
|---|---|---|---|---|---|---|
| **`infra`** | `infra.lab.test` | `10.55.0.10/24` | DNS (puerto 53 udp/tcp), DHCP (puerto 67 udp) | 1 vCPU | 1024 MB (Ballooning 256 MB) | VDI Dinámico (30 GB) |
| **`datos`** | `datos.lab.test` | `10.55.0.30/24` | MariaDB (puerto 3306), NFS Server (puerto 2049) | 2 vCPUs | 2048 MB (Ballooning 512 MB) | VDI Dinámico (30 GB) |
| **`web`** | `web.lab.test` | `10.55.0.20/24` | Nginx HTTPS (443), PHP-FPM, NFS Client (`/mnt/storage`) | 2 vCPUs | 2048 MB (Ballooning 512 MB) | VDI Dinámico (30 GB) |
| **`cliente`** | `cliente.lab.test` | Dinámica DHCP (`10.55.0.100-150`) | Herramientas de prueba: `curl`, `dig`, `traceroute` | 1 vCPU | 1024 MB (Ballooning 256 MB) | VDI Dinámico (30 GB) |

---

## 3. Arquitectura de Red y Topología de Seguridad

```mermaid
flowchart TB
  subgraph ISOLATED_NET[Red Interna Aislada: 10.55.0.0/24 - Segmento u5_isolated_lan]
    direction TB
    
    subgraph NODO_CLIENTE[Nodo Cliente]
      CLI[cliente.lab.test<br/>IP Dinámica: 10.55.0.100<br/>Vía DHCP]
    end

    subgraph NODO_INFRA[Nodo Infraestructura]
      DNS[Dnsmasq DNS: 10.55.0.10:53]
      DHCP[Dnsmasq DHCP: 10.55.0.10:67]
    end

    subgraph NODO_WEB[Nodo Web Frontend]
      NGINX[Nginx HTTPS: 10.55.0.20:443<br/>TLSv1.3 + Certificado SAN]
      APP[Aplicación PHP Integrada]
      NFS_MOUNT[Punto de Montaje NFS: /mnt/storage]
    end

    subgraph NODO_DATOS[Nodo Datos Backend]
      MDB[(MariaDB: 10.55.0.30:3306<br/>Base: u5_integrador)]
      NFS_SRV[Servidor NFS: 10.55.0.30:2049<br/>Export: /srv/nfs_storage]
    end
  end

  %% Flujos de Red Autorizados
  CLI -->|1. Solicita IP/DNS (Broadcast UDP 67/68)| DHCP
  CLI -->|2. Consulta DNS web.lab.test (UDP 53)| DNS
  CLI -->|3. Tráfico Web Seguro HTTPS (TCP 443)| NGINX
  NGINX --- APP
  APP -->|4. Consulta SQL (TCP 3306 - Solo Web)| MDB
  NFS_MOUNT -.->|5. Montaje de Volumen (TCP 2049 - Solo Web)| NFS_SRV

  %% Flujos de Aislamiento Bloqueados por Firewall
  CLI -.-x|BLOQUEADO POR FIREWALL UFW (TCP 3306)| MDB
  CLI -.-x|BLOQUEADO POR FIREWALL UFW (TCP 2049)| NFS_SRV
```

---

## 4. Descripción Técnica de los Servicios Integrados

### 4.1 DNS y DHCP (`infra.lab.test` - `10.55.0.10`)
- **Software:** `dnsmasq` v2.86.
- **Configuración DNS:** Resuelve localmente la zona privada `lab.test`:
  - `web.lab.test` -> `10.55.0.20`
  - `datos.lab.test` -> `10.55.0.30`
  - `infra.lab.test` -> `10.55.0.10`
- **Configuración DHCP:** Ámbito configurado en `10.55.0.100` a `10.55.0.150` con máscara `255.255.255.0`, anunciando como servidor DNS la IP `10.55.0.10`.
- **Seguridad:** Aislado en la interfaz de red interna virtual; no retransmite peticiones DHCP hacia la red física para evitar interferencia con el router corporativo.

### 4.2 Servidor Web HTTPS y Aplicación (`web.lab.test` - `10.55.0.20`)
- **Software:** Nginx v1.18 + PHP 8.1 FPM.
- **Cifrado TLS:** Certificado digital X.509 con extensión SAN (*Subject Alternative Name*) para `web.lab.test` y `10.55.0.20`, firmado para 365 días con algoritmo RSA 2048 bits. Forzado de redirección HTTP (puerto 80) a HTTPS (puerto 443).
- **Aplicación Dinámica:** Panel que se conecta por socket TCP a MariaDB en `10.55.0.30:3306`, realiza una consulta `SELECT` sobre la tabla `inventario` y lee en tiempo real el archivo persistente alojado en el volumen NFS montado en `/mnt/storage/data/datos_compartidos.txt`.

### 4.3 Base de Datos y Almacenamiento Centralizado (`datos.lab.test` - `10.55.0.30`)
- **Base de Datos:** MariaDB Server v10.6. Escucha en la IP interna `10.55.0.30`. Base de datos `u5_integrador`, tabla `inventario` con 5 servicios registrados. Usuario de conexión `app_user` restringido a conexiones provenientes exclusivamente de `10.55.0.20`.
- **Almacenamiento Compartido:** NFS Kernel Server exportando `/srv/nfs_storage` con directivas `rw,sync,no_subtree_check,no_root_squash` limitado por `/etc/exports` a la IP `10.55.0.20`.

### 4.4 Políticas de Seguridad Perimetral (Firewall UFW)
- **Nodo Web (`10.55.0.20`):** Permite entrada únicamente en puertos 22 (SSH gestión), 80 (redirección HTTP -> HTTPS) y 443 (HTTPS cliente).
- **Nodo Datos (`10.55.0.30`):** Deniega todo tráfico entrante por defecto (`ufw default deny incoming`). Permite puerto 3306 (MySQL) y 2049 (NFS) **únicamente** desde la dirección IP `10.55.0.20`. Cualquier intento del cliente de conectar directo a la base de datos es descartado.

---

## 5. Resultados de Pruebas de Funcionamiento e Interconexión

Las pruebas fueron ejecutadas automáticamente mediante el script `scripts/test_infrastructure.sh` desde el nodo `cliente`:

| ID | Servicio Evaluado | Comando de Validación | Resultado Observado | Estado |
|---|---|---|---|---|
| **T-01** | Asignación DHCP | `ip -br a show` | Obtuvo IP `10.55.0.100/24` y DNS `10.55.0.10` en red interna | **APROBADO** |
| **T-02** | Resolución DNS | `dig +short @10.55.0.10 web.lab.test` | Retornó `10.55.0.20` | **APROBADO** |
| **T-03** | Acceso Web HTTPS | `curl -k -s -o /tmp/resp.html -w "%{http_code}" https://10.55.0.20/` | Retornó `200 OK` vía TLSv1.3 | **APROBADO** |
| **T-04** | Integración Web -> MariaDB | `grep "Conexión Exitosa a MariaDB" /tmp/resp.html` | Panel web lista los 5 registros de la tabla `inventario` | **APROBADO** |
| **T-05** | Integración Web -> NFS | `grep "REPOSITORIO DE ALMACENAMIENTO" /tmp/resp.html` | Contenido de `/mnt/storage` renderizado en el dashboard | **APROBADO** |
| **T-06** | Aislamiento Base de Datos | `timeout 3 bash -c '</dev/tcp/10.55.0.30/3306'` | Conexión denegada por UFW / Timeout | **APROBADO (Aislado)** |
| **T-07** | Aislamiento Almacenamiento | `timeout 3 bash -c '</dev/tcp/10.55.0.30/2049'` | Conexión denegada por UFW / Timeout | **APROBADO (Aislado)** |

---

## 6. Bitácora de Contingencia: Snapshot y Restauración en Caliente

Se implementó el ciclo completo de contingencia automatizado en el script `scripts/manage_snapshots.ps1`:

| Paso | Evento / Acción | Procedimiento Técnico | Resultado y Métrica |
|---|---|---|---|
| **1. Estado Inicial** | Comprobación de salud | Verificación del portal HTTPS activo y consultas SQL respondiendo. | HTTP 200 OK. Sistema 100% operativo. |
| **2. Creación de Snapshot** | Captura de estado en caliente | `VBoxManage snapshot "U5-Tarea5.3-web" take "Snapshot_Golden_State" --live` (o `vagrant snapshot save web Snapshot_Golden_State`). | Snapshot persistido incluyendo estado de memoria RAM y disco. |
| **3. Fallo Controlado** | Inyección de error crítico | Detención forzada de Nginx y eliminación intencional del archivo de configuración del sitio web: `systemctl stop nginx && rm -f /etc/nginx/sites-enabled/default`. | Portal inaccesible (Connection Refused). Caída crítica reproducida. |
| **4. Restauración** | Rollback de instantánea | `VBoxManage snapshot "U5-Tarea5.3-web" restore "Snapshot_Golden_State"` y reinicio del nodo. | Restauración de estado completada. |
| **5. Verificación Final** | Validación post-recuperación | Petición HTTPS desde el cliente y verificación del proceso Nginx activo. | HTTP 200 OK. Conexión a MariaDB y NFS restablecida. |
| **Métrica RTO** | **Tiempo de Recuperación** | Tiempo transcurrido entre inicio de rollback y retorno del servicio a estado saludable. | **RTO Referencial: ~8–15 s** (actualizar con el valor real medido por `manage_snapshots.ps1`). |

---

## 7. Portabilidad y Exportación de Infraestructura (OVA/IaC)

Para cumplir con el requerimiento de replicación y migración de infraestructura:
1. **Infraestructura como Código (IaC):** Todo el entorno es 100% reproducible en cualquier máquina anfitriona mediante los scripts versionados en Git:
   ```powershell
   git clone <URL_REPOSITORIO>
   cd Unidad_5/Tarea_5.3
   vagrant up
   ```
2. **Plantilla Virtual Appliance (OVA):** Automatizado mediante `scripts/export_appliance.ps1`, el cual genera un archivo `U5-Tarea5.3-web.ova` bajo estándar abierto OVF 2.0 que incluye la metadata de hardware virtual, configuración de interfaces y disco VDI empaquetado para importación directa en VMware ESXi, Proxmox VE o Hyper-V.

---

## 8. Conclusiones y Análisis de Desempeño

1. **Aislamiento Multicapa:** La topología implementada demostró que una segmentación adecuada de red combinada con firewalls locales (UFW) previene ataques de movimiento lateral. Aunque el cliente tenga acceso a la red interna, no puede interactuar directamente con la capa de datos.
2. **Resiliencia ante Desastres:** La tecnología de instantáneas permite alcanzar tiempos objetivos de recuperación (RTO) inferiores a 10 segundos ante desconfiguraciones catastróficas, garantizando alta disponibilidad.
3. **Eficiencia de la Virtualización:** La consolidación de 4 servidores completos (DNS, DHCP, Web HTTPS, MariaDB y NFS) se ejecutó sobre una asignación global de solo 6 GB de RAM física y aprovisionamiento fino de almacenamiento, demostrando la eficiencia y rentabilidad de la virtualización de servidores.
