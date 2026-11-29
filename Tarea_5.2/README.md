# Tarea 5.2: Despliegue de Entorno Virtualizado y Gestión de Redes Virtuales

**Unidad 5 — Virtualización**  
**Competencia específica:** Conoce, implementa y gestiona la virtualización de servidores de distintos sistemas operativos para el manejo en distintos escenarios de red.

---

## Estructura del Proyecto

Esta carpeta contiene la arquitectura completa en código y los scripts de automatización para dos hipervisores (VirtualBox y Hyper-V), cubriendo redes en Modo Puente (Bridged), Modo NAT y Modo Red Interna / Host-Only, además de la gestión y compartición de recursos físicos:

```
Tarea_5.2/
├── Vagrantfile                    # IaC multi-nodo para VirtualBox (servidor-a y servidor-b)
├── reporte_tecnico.md             # Reporte técnico con topología, matriz de pruebas y evidencias
├── guion_video.md                 # Guion detallado para grabación en YouTube (cámara inf. der.)
├── shared_data/                   # Carpeta compartida anfitrión <-> huéspedes
│   └── test_host_share.txt
└── scripts/
    ├── provision_vbox.sh          # Aprovisionamiento Linux (Nginx, UFW, red, diagnóstico)
    ├── deploy_hyperv.ps1          # Automatización en PowerShell para Hyper-V (Tipo 1)
    ├── test_connectivity.ps1      # Batería de pruebas de red y aislamiento desde el Host
    └── test_connectivity.sh       # Pruebas in-guest (interconexión, NAT, HTTP, aislamiento)
```

---

## 1. Despliegue en Hipervisor 1: Oracle VirtualBox (Vagrant)

El archivo `Vagrantfile` automatiza la creación de dos máquinas virtuales Ubuntu Server 22.04 LTS:
- **`servidor-a`:** IP Host-Only `192.168.56.11`
- **`servidor-b`:** IP Host-Only `192.168.56.12`
- **Recursos dinámicos:** 2 vCPUs con `--cpuexecutioncap 100`, 2048 MB RAM con `--guestmemoryballoon 512`, disco dinámico VDI (Thin Provisioning) y carpeta sincronizada `./shared_data` montada en `/mnt/shared`.

### Comandos de ejecución:
```powershell
# Validar sintaxis del Vagrantfile
vagrant validate

# Levantar las máquinas virtuales
vagrant up --provider virtualbox

# Verificar estado
vagrant status

# Conectarse por SSH
vagrant ssh servidor-a
```

---

## 2. Despliegue en Hipervisor 2: Microsoft Hyper-V (PowerShell)

El script `scripts/deploy_hyperv.ps1` crea de forma desatendida:
- Conmutador virtual interno (`vSwitch-Internal-HostOnly`) con IP `192.168.100.1` en el anfitrión.
- Conmutador virtual NAT (`vSwitch-NAT-External`) con prefijo `192.168.200.0/24`.
- Disco VHDX dinámico de 30 GB (Thin Provisioning).
- Máquina virtual `U5-Tarea5.2-servidor-c` con Memoria Dinámica (1 GB Mínimo, 2 GB Inicio, 4 GB Máximo), 2 vCPUs y servicio de integración para transferencia de archivos.

### Ejecución (como Administrador):
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\deploy_hyperv.ps1
```

---

## 3. Batería de Pruebas de Red y Aislamiento

### Pruebas desde el Anfitrión (PowerShell):
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\test_connectivity.ps1
```

### Pruebas dentro de la Máquina Virtual (Bash):
```bash
# Dentro de servidor-a:
bash /vagrant/scripts/test_connectivity.sh 192.168.56.12
```

Valida:
1. Ping en segmento Host-Only (`192.168.56.11` <-> `192.168.56.12`).
2. Salida a Internet por NAT.
3. Consumo de servicio HTTP en puerto 80.
4. Aislamiento de puertos restringidos por firewall UFW (puerto 8080 denegado).
5. Aislamiento estricto entre el segmento de VirtualBox y el de Hyper-V.
6. Persistencia de datos en la carpeta compartida `/mnt/shared`.

---

## 4. Entregables Asociados

- **PDF del Reporte Técnico:** Generado a partir de [reporte_tecnico.md](reporte_tecnico.md).
- **Código y Scripts:** Publicados en el repositorio en la carpeta `Unidad_5/Tarea_5.2/`.
- **Video en YouTube:** Demostración con cámara web en esquina inferior derecha siguiendo el [guion_video.md](guion_video.md).
