# Estudio analítico de arquitecturas de virtualización e hipervisores

**Unidad 5 — Tarea 5.1**  
**Alumno:** Alan Azeim Rdz. Villanueva  
**Fecha:** 6 de diciembre de 2026

## Introducción

La virtualización permite ejecutar entornos informáticos aislados sobre recursos físicos compartidos. En lugar de dedicar un servidor físico a cada servicio, una organización puede crear varias máquinas virtuales (VM) en un mismo equipo, asignarles recursos y administrarlas de manera independiente. Esta consolidación puede mejorar el aprovechamiento del hardware, aunque también concentra cargas y exige controlar capacidad, seguridad y recuperación.

El objetivo de este estudio es explicar las arquitecturas de hipervisores tipo 1 y tipo 2, distinguirlas de los contenedores y comparar sus mecanismos de memoria, almacenamiento y red. La comparación es cualitativa: no presenta mediciones propias y no sustituye pruebas sobre la carga y el hardware seleccionados.

## 1. Principios de virtualización

El **anfitrión** es el equipo físico que aporta procesador, memoria, almacenamiento y conectividad. Una **máquina virtual** es un entorno que presenta hardware virtual a un **sistema operativo invitado**, el cual ejecuta sus propias aplicaciones. El **hipervisor** administra el acceso de las VM a los recursos físicos y ayuda a mantener su separación.

Una **vCPU** es un procesador lógico presentado al invitado. Varias vCPU pueden compartir el tiempo de ejecución de los procesadores físicos; esto no significa que cada vCPU tenga un núcleo físico reservado. El exceso de asignación puede producir esperas cuando varias VM demandan CPU al mismo tiempo.

La **sobrecarga** es el tiempo o los recursos adicionales necesarios para virtualizar. Depende de la carga, la aceleración por hardware, los controladores de dispositivos y la configuración. En consecuencia, no es correcto asignar un porcentaje universal sin medir.

**Overcommit de memoria** significa comprometer, en conjunto, más memoria virtual de la disponible físicamente, confiando en que las VM no utilicen toda a la vez. **Ballooning** coordina un componente del invitado con el hipervisor para recuperar o devolver memoria. Si la demanda real supera la memoria disponible, puede aparecer paginación y una reducción importante del rendimiento. Hyper-V ofrece memoria dinámica con valores de inicio, mínimo y máximo [1].

## 2. Hipervisor tipo 1

Un hipervisor tipo 1 se sitúa en la capa de virtualización que administra el hardware para las máquinas virtuales. Las implementaciones reales difieren: pueden incluir un sistema de gestión o una partición privilegiada para controladores y administración. Proxmox VE, VMware ESXi y Hyper-V son ejemplos habituales en el estudio de plataformas para servidores.

```mermaid
flowchart TB
  subgraph T1_V1[Máquina virtual 1]
    T1_A1[Aplicación] --> T1_O1[Sistema invitado]
  end
  subgraph T1_V2[Máquina virtual 2]
    T1_A2[Aplicación] --> T1_O2[Sistema invitado]
  end
  T1_O1 --> T1_H[Hipervisor y componentes de administración]
  T1_O2 --> T1_H
  T1_H --> T1_F[Hardware físico: CPU, RAM, disco y red]
```

Su utilidad aumenta cuando se necesitan varias VM, administración centralizada y, según producto e infraestructura, funciones de clúster o almacenamiento compartido. Su instalación y operación pueden requerir un equipo dedicado y conocimientos de administración.

## 3. Hipervisor tipo 2

Un hipervisor tipo 2 funciona como aplicación sobre un sistema operativo anfitrión de propósito general. VirtualBox y VMware Workstation son ejemplos habituales. Esta arquitectura es cómoda para aprender, desarrollar o probar sistemas desde una computadora de escritorio, aunque el anfitrión también consume recursos y debe mantenerse actualizado.

```mermaid
flowchart TB
  T2_V1[VM 1: aplicaciones y sistema invitado] --> T2_H[Aplicación de virtualización]
  T2_V2[VM 2: aplicaciones y sistema invitado] --> T2_H
  T2_H --> T2_SO[Sistema operativo anfitrión]
  T2_SO --> T2_F[Hardware físico: CPU, RAM, disco y red]
```

La clasificación es un modelo explicativo: la ruta real de ejecución depende de la plataforma, de la aceleración disponible y de si coexisten otros componentes de virtualización.

## 4. KVM/QEMU: precisión sobre la clasificación

La consigna enumera KVM/QEMU entre los sistemas hosted. Sin embargo, KVM está integrado en el núcleo Linux y proporciona capacidades de hipervisor; QEMU es un proceso en espacio de usuario que puede utilizar KVM para acelerar la ejecución de una VM y ofrecer dispositivos virtuales. Por ello, clasificar toda la combinación como un tipo 2 convencional oculta una diferencia arquitectónica relevante [2]. Sin KVM, QEMU también puede emular mediante software, con características de rendimiento distintas.

```mermaid
flowchart TB
  KVM_VM[Máquina virtual y sistema invitado] --> KVM_Q[QEMU: proceso y dispositivos virtuales]
  KVM_Q --> KVM_K[KVM integrado en el núcleo Linux]
  KVM_K --> KVM_F[Hardware físico con aceleración compatible]
```

## 5. Contenedores de sistema operativo

Un contenedor aísla procesos y recursos, pero comparte el núcleo del sistema anfitrión con otros contenedores. No incluye necesariamente un sistema operativo completo con núcleo propio como una VM. Esto suele reducir el costo de arranque y recursos, aunque condiciona la compatibilidad al núcleo disponible. El aislamiento, los permisos, las imágenes y la configuración de red deben administrarse correctamente.

```mermaid
flowchart TB
  CNT_C1[Contenedor 1: aplicación y dependencias] --> CNT_M[Motor de contenedores]
  CNT_C2[Contenedor 2: aplicación y dependencias] --> CNT_M
  CNT_M --> CNT_N[Núcleo compartido del anfitrión]
  CNT_N --> CNT_F[Hardware físico]
```

## 6. Comparación técnica

| Criterio | Tipo 1: Proxmox VE, ESXi, Hyper-V | Tipo 2: VirtualBox, Workstation | KVM/QEMU | Contenedores |
|---|---|---|---|---|
| Sobrecarga | Generalmente baja con aceleración y controladores adecuados; depende de la carga. | Depende también del anfitrión, controladores y configuración. | Generalmente baja con KVM y dispositivos adecuados; la emulación por software tiene otro costo. | Suele ser reducida al compartir el núcleo; depende de redes, almacenamiento y aislamiento. |
| Memoria | Las funciones dependen del producto; pueden existir asignación dinámica y recuperación de memoria. | El soporte de ballooning y sus requisitos dependen del producto y del invitado. | Puede usar ballooning y sobrecompromiso si el entorno está configurado para ello. | Límites y control de recursos del anfitrión; no equivale a RAM de una VM independiente. |
| Almacenamiento compartido | Algunas plataformas soportan almacenamiento de red y clúster, sujeto a edición y configuración. | Carpetas compartidas y almacenamiento de red según producto; no asumir capacidades de clúster. | Puede utilizar almacenamiento compartido con componentes y administración adecuados. | Volúmenes locales o de red según motor, permisos y proveedor. |
| Red | Redes virtuales y opciones avanzadas según plataforma, controladores y hardware. | NAT, puente y redes privadas según producto. | Puentes y redes virtuales; VirtIO puede reducir el costo de E/S cuando está configurado. | Redes virtuales y conexiones directas o mediadas según implementación. |

El rendimiento de red debe evaluarse midiendo ancho de banda, latencia y utilización de CPU bajo la misma carga y condiciones. Las filas no representan un resultado de benchmark propio.

## 7. Selección según escala y necesidades

Para aprendizaje individual, un hipervisor de escritorio puede ser suficiente porque se instala sobre el sistema habitual y facilita probar varias configuraciones. Para una organización con múltiples servidores, una plataforma orientada a centros de datos puede facilitar la administración y la integración con almacenamiento compartido. Para desplegar aplicaciones compatibles con un núcleo compartido, los contenedores pueden reducir consumo y acelerar el despliegue. La escala por sí sola no determina la decisión: también importan el presupuesto, la continuidad del servicio, la seguridad y el soporte.

## Conclusiones

La virtualización permite consolidar sistemas, pero requiere planificar recursos y recuperación. Los hipervisores tipo 1 y tipo 2 describen arquitecturas útiles para comparar escenarios; KVM/QEMU necesita una explicación adicional por la relación entre núcleo y espacio de usuario. Los contenedores ofrecen aislamiento de procesos compartiendo el núcleo. La elección final debe comprobarse con mediciones y con los requisitos del servicio.

## Referencias

1. Microsoft. [Hyper-V Dynamic Memory Overview](https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/dynamic-memory).
2. Kivity, A. y otros. [kvm: the Linux Virtual Machine Monitor](https://www.kernel.org/doc/mirror/ols2007v1.pdf).
3. Oracle. [VirtualBox User Manual](https://www.virtualbox.org/manual/).
4. Proxmox. [Proxmox VE Administration Guide](https://pve.proxmox.com/pve-docs/pve-admin-guide.html).
