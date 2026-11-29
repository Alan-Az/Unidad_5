# Guion del video: Tarea 5.2

**Duración orientativa:** 8–12 minutos. Mantener la cámara web en la esquina inferior derecha. Mostrar solo resultados reales.

## 1. Inicio y diagrama

«Voy a mostrar dos entornos de virtualización, cómo se conectan sus servidores y cómo se comprueba qué conexiones están permitidas». Mostrar el diagrama real y señalar anfitrión, redes, servidores y direcciones.

## 2. Consolas y recursos

Mostrar una VM de servidor en cada hipervisor. Abrir sus ajustes y explicar: «La vCPU es capacidad de procesador que ve la máquina; la RAM es su memoria de trabajo; un disco dinámico crece conforme se utilizan bloques, hasta su límite». Mostrar los ajustes efectivos de memoria dinámica o ballooning, el tamaño real del disco y la carpeta compartida. Si una función no está disponible, indicarlo.

## 3. Explicación detallada del Vagrantfile

Mostrar el archivo sin desplazarlo demasiado rápido:

1. `Vagrant.configure("2")` abre la configuración de Vagrant. El número indica el formato de configuración, no la cantidad de máquinas.
2. `config.vm.box` indica la imagen base del sistema. Es comparable a una plantilla desde la que se crean las máquinas.
3. La lista entre llaves relaciona cada nombre con su dirección privada. `each` repite los pasos para cada pareja; así se evita escribir la misma configuración dos veces.
4. `config.vm.define nombre` crea una definición de VM por cada nombre. `hostname` asigna el nombre dentro del sistema invitado.
5. `private_network` pide una segunda red con la dirección indicada. En este proveedor se utiliza habitualmente una red host-only; confirmar en la consola que se creó así.
6. El bloque `provider "virtualbox"` contiene ajustes propios de VirtualBox. `vb.name` fija el nombre visible, `vb.memory` pide 2048 MB y `vb.cpus` pide dos procesadores virtuales.
7. Cada `end` cierra un bloque abierto. El archivo no configura por sí solo el puente, la memoria dinámica ni Hyper-V; mostrar esos ajustes por separado.

## 4. Red y pruebas

Mostrar cada adaptador: «Puente conecta la VM a la red física; NAT traduce direcciones para permitir salida; host-only conecta anfitrión y VM en una red privada». Ejecutar `ip -br a`, `ping` y `traceroute` o `tracert`; antes de cada comando explicar origen, destino y resultado esperado. Probar también un servicio y un acceso que deba estar bloqueado. Explicar cualquier diferencia con la matriz.

## 5. Cierre

Mostrar la carpeta compartida y el repositorio. «La evidencia registra no solo si hubo respuesta, sino por qué red viajó y qué regla permitió o impidió el acceso».
