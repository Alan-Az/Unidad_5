# Guion de video — Tarea 5.1

**Duración orientativa:** 7–9 minutos. Mantener la cámara en la esquina inferior derecha y evitar que tape los diagramas. Esta actividad es analítica: no necesita mostrar código de despliegue.

## 1. Presentación (0:00–0:40)

**Mostrar:** portada y objetivo.

**Decir:** «En este video voy a explicar cómo una sola computadora física puede ejecutar varias máquinas virtuales. Compararé dos tipos de hipervisores y los contenedores, y comentaré cuándo puede convenir cada tecnología».

## 2. Conceptos básicos (0:40–1:35)

**Mostrar:** hardware, anfitrión y dos máquinas virtuales.

**Decir:** «El equipo físico es el anfitrión. Una máquina virtual es un entorno que se comporta como otra computadora y puede tener su propio sistema operativo. El hipervisor organiza el acceso al procesador, la memoria, el disco y la red. Podemos imaginar el servidor físico como un edificio y las máquinas virtuales como espacios independientes que comparten sus instalaciones».

## 3. Tipo 1 (1:35–2:35)

**Mostrar:** diagrama tipo 1.

**Decir:** «En el tipo 1, la capa de virtualización administra las máquinas sobre el hardware. Las plataformas tienen componentes de administración que pueden funcionar de maneras distintas. Proxmox VE, ESXi y Hyper-V son ejemplos que se estudian en este grupo. Son frecuentes cuando se administran servidores y varias máquinas a la vez».

## 4. Tipo 2 (2:35–3:25)

**Mostrar:** diagrama tipo 2.

**Decir:** «Aquí primero tenemos un sistema operativo anfitrión, como Windows o Linux, y después instalamos un programa de virtualización. VirtualBox y VMware Workstation son ejemplos. Es una forma práctica de crear laboratorios sin dedicar un equipo exclusivamente a esa tarea».

## 5. KVM/QEMU y contenedores (3:25–4:45)

**Mostrar:** ambos diagramas.

**Decir:** «KVM es una capacidad de virtualización integrada en el núcleo de Linux. QEMU puede utilizarla para ejecutar máquinas virtuales y proporcionar dispositivos. Por eso, incluir la combinación sin explicación en tipo 2 simplifica demasiado su arquitectura. En cambio, los contenedores comparten el núcleo del anfitrión: aíslan procesos y dependencias, pero no arrancan un núcleo independiente para cada entorno».

## 6. Tabla y conceptos técnicos (4:45–6:45)

**Mostrar:** tabla comparativa, una fila a la vez.

**Decir:** «La sobrecarga es el trabajo adicional para que funcione la virtualización. En memoria, sobrecomprometer significa prometer entre varias máquinas más memoria de la que existe físicamente, suponiendo que no la usarán toda al mismo tiempo. El ballooning permite recuperar memoria con ayuda del sistema invitado. Si todas las máquinas necesitan mucha memoria simultáneamente, el rendimiento puede bajar. El almacenamiento compartido permite que varios sistemas accedan a recursos comunes cuando la plataforma y la configuración lo admiten. En red, el desempeño real se comprueba con pruebas de velocidad, latencia y uso de procesador».

## 7. Elección y cierre (6:45–8:00)

**Mostrar:** conclusión y referencias.

**Decir:** «Para aprender en una computadora personal, un programa de escritorio puede ser suficiente. Para una organización con varios servidores, conviene evaluar plataformas orientadas a administración centralizada. Los contenedores pueden ser útiles para aplicaciones compatibles con un núcleo compartido. La mejor opción depende de los recursos, la seguridad, el soporte y las pruebas reales. Gracias».

**Antes de publicar:** comprobar el audio y que la cámara sea visible; usar el documento como apoyo y colocar el enlace público del video en el README.
