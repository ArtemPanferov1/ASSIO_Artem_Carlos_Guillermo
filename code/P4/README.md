# P4 — Monitorización del sistema, tareas programadas y mantenimiento

Práctica 4 de Administración y Servicios de Sistemas Operativos (88020), Universidad Camilo José Cela. Proyecto AURORA Aerospace — AURORA-6.

| Responsable | Escenario | Script periódico |
| --- | --- | --- |
| Guillermo García González | A · CPU y RAM | `Guillermo_A/status_cpu.sh` |
| Carlos Alberto Chaparro | B · Red y latencia | `Carlos_B/status_red.sh` |
| Guillermo y Carlos | C · Disco, cobertura compartida pendiente de confirmación docente | `Disco_Compartido/status_disco.sh` |

`Profesor/scripts_originales/` conserva los ocho ficheros del ZIP docente. El archivo `LEEME.txt` que menciona la plantilla no venía en el ZIP. Los tres scripts de las carpetas de rol son copias idénticas a los originales. Se comprobó la sintaxis de todos los archivos Bash.

## Preparación

Usar Ubuntu Server con Bash, Python 3, procps, util-linux, GNU coreutils, iproute2, iputils-ping y cron, según el escenario. Ejecutar los tres generadores como usuario sin privilegios. Consultar `--help` en los originales para verificar los parámetros. Si ya hay archivos en `/opt/aurora6/tools/`, comparar sus sumas con las del ZIP antes de usarlos.

Antes de las pruebas, cada integrante conserva `date -Is`, `whoami`, `hostname`, `nproc`, `top`, `free -h`, `df -h`, `ip a` y `uptime` desde su sesión SSH. Una captura no interactiva de CPU puede tomarse con `top -b -d 1 -n 2` y leerse en la segunda muestra, cuyo intervalo es de un segundo.

- **A · CPU/RAM.** Ejecutar `generar_carga_cpu.sh 60 1 64` y medir `top`, `ps aux --sort=-%cpu | head`, `free -h` y `uptime` antes, durante y después. Relacionar el PID informado por el generador con el observado en la segunda terminal. El generador limita la memoria en función de `MemAvailable`.
- **B · Red.** Identificar primero el destino autorizado y la interfaz de la ruta. Ejecutar `generar_trafico_red.sh DESTINO 60 1` y conservar `ping -c 10 DESTINO`, `ip -s link` y `ss -tuna` en las tres fases. Anotar hora, interfaz y contadores absolutos. Para cada intervalo restar la lectura anterior a la posterior de cada contador RX/TX. Comparar tasas solo entre ventanas de duración conocida. Los pings de diagnóstico y el propio SSH también pueden sumar al tráfico de la interfaz. El generador emite ICMP a un máximo de un paquete por segundo y `ss -tuna` lista sockets TCP/UDP.
- **C · Disco.** Comprobar `findmnt -T /tmp` y `df -B1 /tmp`. Si el montaje es `tmpfs`, usar un directorio autorizado sobre almacenamiento persistente para probar E/S de disco. Ejecutar `generar_carga_disco.sh 128 45 /tmp` si la ubicación es adecuada. Conservar `df`, `du` de la ruta exacta y `top` antes, durante y después. Medir mientras exista el temporal y repetir después de retirar solo los dos archivos y su directorio, según la ruta que imprimió el generador.

En cada escenario el otro integrante recoge evidencia real desde una segunda sesión SSH con su propia cuenta. Guardar fecha, hostname, usuario, comandos, métricas y qué cambio pudo observar. Correlacionar un evento real con la hora de la prueba mediante `journalctl -t aurora6-p4`, y acompañarlo de las consultas generales, de advertencias y de SSH pedidas en el enunciado.

## Cron temporal

`Profesor/scripts_originales/cron_ejemplo.txt` contiene la configuración de sistema con las tres tareas comentadas. Comprobar previamente `/etc/cron.d/aurora6-p4`, `/var/log/aurora6/` y el comando que va a ejecutar root. El ejemplo usa scripts `root:root` con modo `0755`, directorio de logs `0750` y archivo cron `0644`. Comprobar la sintaxis con `bash -n` y validar manualmente en otra carpeta mediante `LOG_DIR` si se quiere evitar mezclar esa comprobación con el log de cron. El script de red admite la interfaz como argumento y el de disco admite el montaje o la ruta.

Habilitar la línea del rol correspondiente durante la prueba. Verificar que cron está activo, conservar tres entradas automáticas con marcas de minutos distintos y acreditar la retirada de la tarea temporal. Registrar cualquier configuración previa y conservarla.

## Mantenimiento y evidencias

Conservar fecha, `du -sh /var/log` y `df -h` antes y después sobre el mismo montaje. Revisar la simulación de `apt autoremove` antes de actuar y conservar las salidas de las operaciones autorizadas. Guardar las evidencias por persona e identificar en cada archivo el escenario, la sesión y la fase. Evitar credenciales y datos innecesarios de conexiones ajenas a la prueba.
