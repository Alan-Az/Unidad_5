# Tarea 5.3: Proyecto Integrador de Virtualización de Servicios y Migración de Infraestructura

**Unidad 5 — Virtualización**  
**Competencia específica:** Conoce, implementa y gestiona la virtualización de servidores de distintos sistemas operativos para el manejo en distintos escenarios de red.

---

## Estructura del Proyecto

Esta carpeta contiene la arquitectura completa en código (IaC), aprovisionamiento de servicios de red esenciales, políticas de seguridad perimetral, contingencia con snapshots y manual de reconstrucción:

```
Tarea_5.3/
├── Vagrantfile                      # IaC multi-nodo: 4 VMs (infra, datos, web, cliente)
├── memoria_tecnica.md               # Memoria técnica completa con topología, métricas y RTO
├── Reporte unidad 5.3.pdf         # Memoria técnica final en PDF
├── manual_reconstruccion.md         # Guía de despliegue paso a paso y comandos de replicación
└── scripts/
    ├── provision_infra.sh           # Aprovisionamiento DNS y DHCP con Dnsmasq (10.55.0.10)
    ├── provision_datos.sh           # MariaDB + Servidor NFS + Firewall UFW (10.55.0.30)
    ├── provision_web.sh             # Nginx HTTPS (443) + TLSv1.3 + PHP App + Cliente NFS (10.55.0.20)
    ├── provision_cliente.sh         # Configuración del cliente para consumo de servicios
    ├── test_infrastructure.sh       # Batería automatizada de validación y aislamiento
    ├── manage_snapshots.ps1         # Gestión de snapshot, inyección de fallos y restauración en caliente
    └── export_appliance.ps1         # Exportación de appliance virtual a estándar abierto OVA
```

---

## Despliegue Rápido de la Infraestructura

```powershell
# Iniciar las 4 máquinas virtuales en la red interna aislada (10.55.0.0/24)
vagrant up

# Ejecutar validación de servicios desde el nodo cliente
vagrant ssh cliente -c "bash /vagrant/scripts/test_infrastructure.sh"

# Ejecutar prueba de contingencia y restauración de snapshot
powershell -ExecutionPolicy Bypass -File .\scripts\manage_snapshots.ps1

# Exportar appliance virtual OVA
powershell -ExecutionPolicy Bypass -File .\scripts\export_appliance.ps1
```

---

## Documentación y Entregables

- **Memoria Técnica en PDF:** [Reporte unidad 5.3.pdf](Reporte%20unidad%205.3.pdf) (generado desde [memoria_tecnica.md](memoria_tecnica.md)).
- **Manual de Reconstrucción:** Disponible en [manual_reconstruccion.md](manual_reconstruccion.md).
- **Código Fuente y Scripts:** Versionados en Git bajo la carpeta `Unidad_5/Tarea_5.3/`.
