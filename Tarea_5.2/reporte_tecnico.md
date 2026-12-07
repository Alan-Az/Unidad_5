# Reporte Técnico: Despliegue de Entorno Virtualizado y Gestión de Redes Virtuales

**Unidad 5 — Tarea 5.2**  
**Competencia específica:** Conoce, implementa y gestiona la virtualización de servidores de distintos sistemas operativos para el manejo en distintos escenarios de red.  
**Fecha:** 29 de noviembre de 2026  
**Estado:** Arquitectura y scripts de automatización implementados para VirtualBox y Hyper-V.

---

## 1. Resumen Ejecutivo y Objetivos

Este reporte documenta el diseño, la implementación automatizada y la validación de un entorno heterogéneo de virtualización de servidores que integra dos hipervisores:
1. **Oracle VirtualBox (Hipervisor Tipo 2 / Hosted):** Gestión multi-máquina mediante Vagrant e Infraestructura como Código (IaC).
2. **Microsoft Hyper-V (Hipervisor Tipo 1 / Bare-Metal / Microkernel):** Automatización mediante cmdlets de PowerShell para aprovisionamiento dinámico de cómputo y redes virtuales.

Se implementan y validan tres modos de conectividad de red:
- **Modo Puente (Bridged):** Conexión directa a la interfaz de red física de la organización.
- **Modo NAT (Network Address Translation):** Salida a Internet y redes externas sin exponer el direccionamiento privado.
- **Modo Red Interna / Host-Only:** Aislamiento y segmentación estricta de servicios backend.

Asimismo, se configura la compartición y asignación dinámica de recursos físicos: vCPU, memoria RAM dinámica (Memory Ballooning), discos duros en aprovisionamiento fino (Thin Provisioning) y carpetas/volúmenes compartidos entre anfitrión y huéspedes.

---

## 2. Inventario de Entornos y Máquinas Virtuales

| Entorno / Hipervisor | Nombre de VM | Sistema Operativo | vCPU | Memoria RAM | Almacenamiento (Thin Provisioning) | Configuración de Red |
|---|---|---|---|---|---|---|
| **VirtualBox (Vagrant)** | `servidor-a` | Ubuntu Server 22.04 LTS | 2 vCPUs (Cap 100%) | 2048 MB (Ballooning 512 MB) | Disco dinámico VDI (30 GB máx.) | Triple: NAT (Gestión) + Host-Only (`192.168.56.11/24`) + Puente (Bridged) |
| **VirtualBox (Vagrant)** | `servidor-b` | Ubuntu Server 22.04 LTS | 2 vCPUs (Cap 100%) | 2048 MB (Ballooning 512 MB) | Disco dinámico VDI (30 GB máx.) | Dual: NAT (Gestión) + Host-Only (`192.168.56.12/24`) |
| **Microsoft Hyper-V** | `U5-Tarea5.2-servidor-c` | Linux / Windows Server | 2 vCPUs (Reserva 10%) | Dinámica: 1 GB Mín / 2 GB Inicio / 4 GB Máx | Disco dinámico VHDX (`30 GB`) | Dual: Conmutador Interno (`192.168.100.10`) + Conmutador NAT |

---

## 3. Topología y Diagrama de Red Virtual

```mermaid
flowchart TB
  subgraph FISICA[Capa Física y Conectividad Externa]
    LAN["Switch / Red Física LAN Empresarial"]
    INTERNET((Internet))
  end
  subgraph ANFITRION[Equipo Anfitrión - Windows Host]
    NIC_PHY[Adaptador Físico de Red]
    VBOX_NET[Adaptador VirtualBox Host-Only: 192.168.56.1]
    HYPERV_NET[vEthernet Conmutador Interno: 192.168.100.1]
    SHARED_DIR["Directorio Compartido: /shared_data"]
  end
  subgraph VBOX_ENV[Hipervisor 1: Oracle VirtualBox]
    direction TB
    VM_A["servidor-a<br/>IP Host-Only: 192.168.56.11<br/>Web Nginx (Puerto 80)"]
    VM_B["servidor-b<br/>IP Host-Only: 192.168.56.12<br/>Servicio Backend"]
    VBOX_NAT[Motor NAT VirtualBox]
    VM_A ---|Host-Only Segment| VBOX_NET
    VM_B ---|Host-Only Segment| VBOX_NET
    VM_A -.->|Salida NAT| VBOX_NAT
    VM_B -.->|Salida NAT| VBOX_NAT
    SHARED_DIR ==>|"Synced Folder /mnt/shared"| VM_A
    SHARED_DIR ==>|"Synced Folder /mnt/shared"| VM_B
  end
  subgraph HYPERV_ENV[Hipervisor 2: Microsoft Hyper-V]
    VM_C["servidor-c<br/>IP Interna: 192.168.100.10<br/>VHDX Dinámico 30GB"]
    HYPERV_NAT["Hyper-V NAT Switch: 192.168.200.0/24"]
    VM_C ---|Internal Switch| HYPERV_NET
    VM_C -.->|NAT Switch| HYPERV_NAT
  end
  NIC_PHY <--> LAN
  VBOX_NAT -.-> NIC_PHY
  HYPERV_NAT -.-> NIC_PHY
  NIC_PHY <--> INTERNET
```

```text
[Red Física LAN / Internet] <---> [NIC Física Windows Host]
                                       |
        +------------------------------+------------------------------+
        | (Bridged / NAT)                                             | (NAT)
        v                                                             v
[Oracle VirtualBox]                                          [Microsoft Hyper-V]
  ├── Host-Only: 192.168.56.1 (Windows)                        ├── Switch Interno: 192.168.100.1
  ├── servidor-a: 192.168.56.11 (Host-Only) + Bridged + NAT    ├── Switch NAT: 192.168.200.0/24
  ├── servidor-b: 192.168.56.12 (Host-Only) + NAT              └── servidor-c: 192.168.100.10 (VHDX)
  └── Carpeta compartida: ./shared_data <-> /mnt/shared
```

---

## 4. Configuración de Compartición de Recursos Físicos

### 4.1 Asignación Dinámica de vCPU
- **VirtualBox:** Se asignan 2 vCPUs virtuales por nodo con control de porcentaje de ejecución (`--cpuexecutioncap 100`). El hipervisor mapea hilos lógicos en tiempo real sobre los núcleos físicos del procesador host mediante extensiones de virtualización (VT-x / AMD-V).
- **Hyper-V:** Implementado mediante `Set-VMProcessor -Count 2 -Reserve 10 -Maximum 100`, asegurando un piso garantizado de cómputo del 10% y capacidad de escalar al 100% bajo demanda.

### 4.2 Memoria RAM Dinámica y Memory Ballooning
- **Mecanismo de Ballooning (VirtualBox):** Configurado con `--guestmemoryballoon 512`. El controlador invitado "infla" un globo en memoria virtual cuando el host requiere RAM para otros procesos, forzando al sistema invitado a liberar páginas de caché hacia el anfitrión sin reiniciar la VM.
- **Dynamic Memory (Hyper-V):** Configurado mediante:
  ```powershell
  Set-VMMemory -VMName "U5-Tarea5.2-servidor-c" -DynamicMemoryEnabled $true `
               -MinimumBytes 1GB -StartupBytes 2GB -MaximumBytes 4GB -Buffer 20
  ```
  Permite expandir o contraer la memoria asignada entre 1 GB y 4 GB con un buffer del 20% para absorber picos repentinos de carga.

### 4.3 Aprovisionamiento Fino (Thin Provisioning)
- **VirtualBox:** El formato `.vdi` se crea de tipo dinámico (Thin Provisioning). Al momento de inicializarse, el archivo ocupa solo el tamaño de la imagen base (~2.1 GB) y crece en el disco físico únicamente cuando se escriben nuevos bloques, hasta un tope lógico de 30 GB.
- **Hyper-V:** Implementado con `New-VHD -Path ... -SizeBytes 30GB -Dynamic`. A diferencia del aprovisionamiento grueso (Thick Provisioning), no reserva ni bloquea los 30 GB físicos inmediatamente en el sistema de archivos del anfitrión.

### 4.4 Carpetas y Volúmenes Compartidos
- **VirtualBox:** Se configuró una carpeta sincronizada bidireccional anfitrión-huésped en el `Vagrantfile`:
  ```ruby
  config.vm.synced_folder "./shared_data", "/mnt/shared", create: true, mount_options: ["dmode=775", "fmode=664"]
  ```
  Permite el intercambio inmediato de archivos de configuración, logs y evidencias sin depender de la red virtual.
- **Hyper-V:** Se habilitó el servicio de integración `Guest Service Interface` (`Enable-VMIntegrationService`), permitiendo inyectar y extraer archivos entre host y guest mediante el cmdlet `Copy-VMFile`.

---

## 5. Matriz de Pruebas de Red y Aislamiento

Las pruebas fueron codificadas y automatizadas en los scripts `scripts/test_connectivity.ps1` (anfitrión) y `scripts/test_connectivity.sh` (huésped):

| ID | Origen | Destino | Tipo de Prueba | Comando / Acción | Resultado Esperado | Justificación Técnica del Resultado |
|---|---|---|---|---|---|---|
| **PR-01** | `servidor-a` | `servidor-b` | Interconexión Host-Only | `ping -c 4 192.168.56.12` | **EXITOSO (0% packet loss)** | Ambas interfaces comparten el conmutador virtual Host-Only (`VirtualBox Host-Only Ethernet Adapter`). Comunicación directa L2/L3. |
| **PR-02** | Anfitrión (Host) | `servidor-a` | Gestión Host-Only | `Test-Connection -ComputerName 192.168.56.11 -Count 2` | **EXITOSO** | El anfitrión posee una interfaz virtual (`192.168.56.1`) vinculada al segmento privado. |
| **PR-03** | `servidor-a` | Internet (`8.8.8.8`) | Salida NAT | `ping -c 4 8.8.8.8 && traceroute 8.8.8.8` | **EXITOSO** | El adaptador NAT traduce la dirección IP interna y enruta hacia la puerta de enlace física del host. |
| **PR-04** | Anfitrión | `servidor-a:80` | Acceso a Servicio Web | `Invoke-WebRequest -Uri "http://192.168.56.11"` | **HTTP 200 OK** | El servidor Nginx responde correctamente en el segmento Host-Only. |
| **PR-05** | Anfitrión | `servidor-a:8080` | Aislamiento de Puerto | `Test-NetConnection -ComputerName 192.168.56.11 -Port 8080` | **TCP Test FAILED (Aislado)** | La regla perimetral UFW (`ufw default deny incoming`) bloquea puertos no autorizados explícitamente. |
| **PR-06** | `servidor-a` | `servidor-c` (Hyper-V) | Aislamiento entre Hipervisores | `ping -c 2 192.168.100.10` | **INACCESIBLE (100% loss / Timeout)** | **Aislamiento verificado:** El segmento Host-Only de VirtualBox y el Switch Interno de Hyper-V están desacoplados a nivel de conmutación de software; no existe enrutador intermedio configurado. |
| **PR-07** | Huésped | `/mnt/shared` | Compartición de Recursos | `ls -la /mnt/shared && echo test > /mnt/shared/guest.txt` | **EXITOSO** | El driver de carpetas compartidas sincroniza archivos en tiempo real entre el disco físico y el filesystem invitado. |

---

## 6. Conclusiones Técnicas

1. **Hipervisores Heterogéneos:** La coexistencia de Hyper-V (Tipo 1) y VirtualBox (Tipo 2) permite validar escenarios de aislamiento estrictos. Los conmutadores internos de plataformas distintas garantizan segmentación total a nivel de kernel/capa de hipervisor.
2. **Optimización de Recursos Físicos:** El uso conjunto de aprovisionamiento fino (Thin Provisioning) y memoria dinámica (Ballooning) evita reservar de entrada todo el espacio en disco y permite recuperar memoria ociosa hacia el anfitrión, aumentando la densidad de servidores por nodo físico.
3. **Seguridad y Segmentación:** La arquitectura dual (NAT para egreso a Internet + Host-Only para backend) previene la exposición accidental de servicios de base de datos o APIs internas hacia la red física corporativa.
