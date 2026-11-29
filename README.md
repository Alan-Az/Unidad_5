# Unidad 5: Virtualización de Servidores y Gestión de Redes

**Competencia específica:** Conoce, implementa y gestiona la virtualización de servidores de distintos sistemas operativos para el manejo en distintos escenarios de red.

---

## Estructura del Repositorio

El proyecto se encuentra estructurado en tres tareas técnicas modulares conforme a la rúbrica oficial de la unidad:

### 1. [Tarea 5.1: Estudio Analítico de Arquitecturas de Virtualización e Hipervisores](Tarea_5.1/)
- **Documento Analítico:** [estudio_analitico.md](Tarea_5.1/estudio_analitico.md) — Análisis de Hipervisores Tipo 1 (Bare-Metal: Proxmox VE, VMware ESXi, Hyper-V), Hipervisores Tipo 2 (Hosted: VirtualBox, VMware Workstation, KVM/QEMU) y Contenedores de SO.
- **Tabla Comparativa Técnica:** Evaluación rigurosa de sobrecarga de hardware (overhead), administración de memoria (overcommit/ballooning), almacenamiento compartido y rendimiento de red.
- **Guion de Exposición YouTube:** [guion_video.md](Tarea_5.1/guion_video.md) con cámara en esquina inferior derecha y análisis de escala organizacional.

### 2. [Tarea 5.2: Despliegue de Entorno Virtualizado y Gestión de Redes Virtuales](Tarea_5.2/)
- **Multi-Hipervisor:** Despliegue automatizado en Oracle VirtualBox (Tipo 2) mediante Vagrant y en Microsoft Hyper-V (Tipo 1) mediante PowerShell.
- **Topología de Redes:** Implementación de Modo Puente (Bridged), Modo NAT y Modo Red Interna / Host-Only.
- **Gestión de Recursos Físicos:** Asignación dinámica de vCPU, memoria RAM dinámica (Memory Ballooning), discos duros con aprovisionamiento fino (Thin Provisioning) y carpetas/volúmenes compartidos.
- **Reporte Técnico:** [reporte_tecnico.md](Tarea_5.2/reporte_tecnico.md) con diagramas Mermaid, inventario y matriz de pruebas de conectividad y aislamiento.
- **Scripts:** [Vagrantfile](Tarea_5.2/Vagrantfile), `deploy_hyperv.ps1`, `test_connectivity.ps1` y `test_connectivity.sh`.

### 3. [Tarea 5.3: Proyecto Integrador de Virtualización de Servicios y Migración](Tarea_5.3/)
- **Servicios Esenciales Integrados:**
  - **DNS & DHCP:** Servidor centralizado `infra.lab.test` (`10.55.0.10`) con Dnsmasq.
  - **Base de Datos & Almacenamiento:** Servidor backend `datos.lab.test` (`10.55.0.30`) con MariaDB y NFS Server.
  - **Web HTTPS:** Servidor frontend `web.lab.test` (`10.55.0.20`) con Nginx, TLSv1.3, certificado SAN y aplicación dinámica.
  - **Cliente de Pruebas:** Nodo `cliente.lab.test` con obtención de IP por DHCP y batería de pruebas de aislamiento perimetral.
- **Contingencia y Recuperación:** Scripts de creación de snapshots en caliente, inyección de fallos controlados y restauración inmediata (`manage_snapshots.ps1` con RTO registrado).
- **Portabilidad:** Exportación a plantilla estándar abierta OVA (`export_appliance.ps1`).
- **Memoria Técnica y Manual:** [memoria_tecnica.md](Tarea_5.3/memoria_tecnica.md) y [manual_reconstruccion.md](Tarea_5.3/manual_reconstruccion.md).

---

## Requisitos y Despliegue Rápido

- VirtualBox 7.0+ y Vagrant instalados.
- Windows PowerShell 5.1 / PowerShell 7 con módulo Hyper-V habilitado (para la parte de Hyper-V de Tarea 5.2).

```powershell
# Clonar y acceder
cd Unidad_5

# Desplegar Tarea 5.2 (Redes y Recursos)
cd Tarea_5.2
vagrant up
powershell -ExecutionPolicy Bypass -File .\scripts\test_connectivity.ps1

# Desplegar Tarea 5.3 (Servicios Integrados)
cd ..\Tarea_5.3
vagrant up
powershell -ExecutionPolicy Bypass -File .\scripts\manage_snapshots.ps1
```
