# Guion del video: Tarea 5.3

**Duración orientativa:** 10–15 minutos. Mantener la cámara en la esquina inferior derecha y ocultar contraseñas y claves. Mostrar únicamente infraestructura y pruebas realmente ejecutadas.

## 1. Presentación y arquitectura

«Voy a presentar una pequeña red de servidores virtuales. Un cliente obtiene su dirección, encuentra el servidor por nombre y accede a una página segura que consulta una base de datos». Mostrar el diagrama real y explicar que cada VM es una computadora virtual independiente.

## 2. Inventario y red

Mostrar las VM en la consola del hipervisor y después las interfaces. Señalar `infra`, `web`, `datos` y `cliente`, sus direcciones y la red interna. «Esta red está separada de la red física. El servicio que entrega direcciones se limita al laboratorio para no afectar a otros equipos».

## 3. DHCP y DNS

Mostrar la configuración efectiva y la concesión del cliente. «DHCP entrega automáticamente una dirección disponible y otros datos de red. DNS funciona como una agenda: convierte `web.lab.test` en la dirección del servidor». Ejecutar la consulta DNS y relacionar el resultado con el inventario.

## 4. HTTPS, base de datos y almacenamiento

Abrir `https://web.lab.test`, mostrar la validación del certificado y ejecutar una acción que escriba y lea un dato de prueba. «HTTPS cifra la comunicación entre el cliente y el servidor web. El servidor web consulta la base de datos sin entregar la contraseña al usuario». Mostrar el archivo de prueba en el almacenamiento y explicar qué cuenta tiene permiso.

## 5. Explicación del código real

Mostrar los archivos de creación y configuración una vez implementados. Para cada bloque, explicar en este orden:

1. **Entrada:** qué nombre, dirección o valor recibe y dónde se cambia.
2. **Acción:** si crea una VM, conecta una red, instala un paquete o escribe una configuración.
3. **Motivo:** qué necesidad del servicio resuelve; por ejemplo, limitar DHCP a la interfaz interna.
4. **Comprobación:** el comando o captura que demuestra el resultado.

Leer línea por línea los parámetros relevantes. Cuando aparezca una variable, explicar que guarda un valor para usarlo después; cuando aparezca una condición, explicar qué ocurre si se cumple y si no se cumple. Mostrar dónde se entregan los secretos sin enseñar su contenido. Esta sección debe actualizarse para reflejar los scripts efectivamente creados.

## 6. Contingencia

Mostrar la página funcionando, crear la instantánea, introducir el fallo controlado y comprobar el error. Restaurar y volver a probar. «La instantánea guarda un punto de recuperación, pero no reemplaza una copia de seguridad». Indicar si hubo interrupción, cuánto duró y si la VM tuvo que reiniciarse; no describir como continua una restauración que se interrumpió.

## 7. Cierre

Mostrar el manual y las evidencias. Explicar los valores de desempeño realmente medidos y qué limitaciones tuvo la prueba. «Para reconstruir este laboratorio se siguen los archivos y pasos del repositorio; las contraseñas y claves deben configurarse por separado».
