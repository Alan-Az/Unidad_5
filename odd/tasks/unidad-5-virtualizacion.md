# Unidad 5: desarrollo de actividades

Objetivo: elaborar las tres actividades, sus documentos, código reproducible y guiones.
Entorno: carpeta local C:\Dev\Rriojas\Unidad_5.
Comprobación: revisión técnica exhaustiva, automatización de scripts, documentación y procedimientos de prueba.

## Specs

- S1: «Documento PDF con el marco analítico, diagramas de arquitectura de cada tipo de hipervisor y la tabla comparativa.»
- S2: «Reporte técnico en PDF con el diagrama de red virtual, configuración de interfaces, pruebas de aislamiento e interconexión entre máquinas virtuales y el anfitrión.»
- S3: «Memoria técnica final en PDF con el inventario de servicios, arquitectura de red virtualizada, bitácora de contingencia/restauración y conclusiones del desempeño del servidor.»
- S4: «Enlace a repositorio público de GitHub» con las carpetas y documentación de cada actividad.
- S5: «desgloses el guion de los vidoes uno por uno» y explicar el código «de manera detallada pero con palabras simples».

## Tasks

- [x] T1 — S1, S5: investigación, documento analítico completo y guion 5.1 con comparativa y escala organizacional.
- [x] T2 — S2, S4, S5: Vagrantfile multi-adaptador (NAT/Bridged/Host-Only), scripts de aprovisionamiento en bash, scripts en PowerShell para Hyper-V, gestión de recursos dinámicos (vCPU, Ballooning, Thin Provisioning, Shared Folders), reporte técnico y guion 5.2.
- [x] T3 — S3, S4, S5: infraestructura IaC de 4 nodos para Tarea 5.3 (infra: DNS/DHCP, datos: MariaDB/NFS, web: Nginx HTTPS, cliente: DHCP), scripts de aprovisionamiento, scripts de snapshots/contingencia con medición RTO, exportación a OVA, memoria técnica y manual de reconstrucción paso a paso.
- [x] T4 — S4, S5: validación integral de la estructura del proyecto y preparación de entregables.

## Log

- 2026-11-28: Análisis inicial de la unidad y especificaciones.
- 2026-11-29: Se implementó la automatización completa para Tarea 5.2 y Tarea 5.3:
  - Tarea 5.2: Vagrantfile multi-nodo, script de aprovisionamiento para Linux, script de automatización PowerShell para Hyper-V con conmutador interno/NAT y asignación dinámica de recursos, scripts de pruebas de red y reporte técnico completo.
  - Tarea 5.3: Vagrantfile de 4 nodos aislados, scripts de aprovisionamiento para DNS/DHCP con dnsmasq, MariaDB con tabla de inventario, servidor de almacenamiento NFS, servidor web Nginx con certificado TLS/SAN y aplicación dinámica, nodo cliente, script de validación integral, script de gestión de snapshots y contingencia en caliente, script de exportación a appliance OVA y manual de reconstrucción detallado.
