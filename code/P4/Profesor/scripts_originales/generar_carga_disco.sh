#!/usr/bin/env bash
# ASSIO P4 - escritura acotada y pausada; conserva los archivos para medir df/du.
set -euo pipefail

if [[ ${1:-} == -h || ${1:-} == --help ]]; then
    cat <<'AYUDA'
Uso: generar_carga_disco.sh [MiB] [segundos] [directorio_base]
Predeterminados: 128 MiB, 45 segundos y /tmp.
Límites: 1-512 MiB y 1-120 s. No necesita sudo.
Ejemplo: ./generar_carga_disco.sh 128 45
Crea un directorio único aurora6-disco-* con datos.bin y LEEME.txt.
Distribuye la escritura durante la duración indicada y sincroniza los datos.
Reserva al menos 256 MiB libres y no usa más del 25 % del espacio disponible.
En tmpfs también limita la RAM y avisa de que se mide memoria, no disco físico.
En otra SSH: df -h; du -sh /tmp/aurora6-* 2>/dev/null; top
Los archivos se conservan, incluso al interrumpir. Al acabar se muestra un
comando que elimina solo los dos archivos propios y su directorio si queda vacío.
Si /tmp es tmpfs, usa una carpeta propia en un disco para estudiar E/S real;
anota el cambio de ubicación en el informe y adapta el comando du.
AYUDA
    exit 0
fi
if (( $# > 3 )); then
    printf 'Error: demasiados argumentos. Usa --help.\n' >&2
    exit 2
fi
command -v python3 >/dev/null || { printf 'Falta python3.\n' >&2; exit 1; }
exec python3 - "${1:-128}" "${2:-45}" "${3:-/tmp}" <<'PY'
import datetime
import os
import pathlib
import shlex
import shutil
import signal
import subprocess
import sys
import tempfile
import time

MIB = 2**20
RESERVA = 256 * MIB

def fecha():
    return datetime.datetime.now().astimezone().isoformat(timespec="seconds")

def evento(texto):
    print(f"[{fecha()}] {texto}", flush=True)
    if shutil.which("logger"):
        try:
            subprocess.run(["logger", "-t", "aurora6-p4", "--", texto],
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                           timeout=2, check=False)
        except (OSError, subprocess.TimeoutExpired):
            pass

try:
    if any(not s.isascii() or not s.isdigit() for s in sys.argv[1:3]):
        raise ValueError("MiB y segundos deben ser enteros positivos")
    mib, segundos = map(int, sys.argv[1:3])
    if not 1 <= mib <= 512 or not 1 <= segundos <= 120:
        raise ValueError("límites admitidos: 1-512 MiB y 1-120 segundos")
    base = pathlib.Path(sys.argv[3]).resolve(strict=True)
    if not base.is_dir():
        raise ValueError("el directorio base debe existir y ser un directorio")
    libre = shutil.disk_usage(base).free
    if mib * MIB > libre // 4 or libre - mib * MIB < RESERVA:
        raise ValueError("espacio insuficiente para mantener el margen; reduce los MiB")
    tipo = "desconocido"
    if shutil.which("findmnt"):
        consulta = subprocess.run(["findmnt", "-f", "-n", "-o", "FSTYPE", "-T", str(base)],
                                  capture_output=True, text=True, timeout=3, check=False)
        tipo = consulta.stdout.strip() or "desconocido"
    if tipo in ("tmpfs", "ramfs"):
        print(f"AVISO: {base} está en {tipo}; esta prueba ocupa RAM y NO mide disco físico.",
              flush=True)
        with open("/proc/meminfo", encoding="ascii") as f:
            disponible = next(int(line.split()[1]) * 1024
                              for line in f if line.startswith("MemAvailable:"))
        if mib * MIB > disponible // 4:
            raise ValueError("en tmpfs, los MiB superan el 25 % de MemAvailable; reduce el tamaño")
    elif tipo == "desconocido":
        print("AVISO: no se pudo identificar el sistema de archivos; compruébalo con findmnt.",
              flush=True)
except (ValueError, OSError, StopIteration, subprocess.TimeoutExpired) as error:
    print(f"Error: {error}", file=sys.stderr)
    sys.exit(2)

def interrumpir(_senal, _marco):
    raise KeyboardInterrupt

signal.signal(signal.SIGTERM, interrumpir)
carpeta = pathlib.Path(tempfile.mkdtemp(prefix="aurora6-disco-", dir=base))
datos = carpeta / "datos.bin"
nota = carpeta / "LEEME.txt"
comando_limpieza = (f"rm -f -- {shlex.quote(str(datos))} {shlex.quote(str(nota))} "
                    f"&& rmdir -- {shlex.quote(str(carpeta))}")
nota.write_text(f"ASSIO P4: datos de prueba, no son medidas inventadas.\n"
                f"Inicio: {fecha()}\nPID: {os.getpid()}\n"
                f"Objetivo: {mib} MiB durante aproximadamente {segundos} s.\n"
                f"Sistema de archivos: {tipo}\n"
                f"Borrado después de recoger evidencias:\n{comando_limpieza}\n",
                encoding="utf-8")
resultado = 0
escritos = 0
evento(f"DISCO inicio PID={os.getpid()} ruta={datos} MiB={mib} segundos={segundos} fs={tipo}")
print(f"Ruta para du/df: {carpeta}", flush=True)
inicio = time.monotonic()
try:
    with open(datos, "xb", buffering=0) as f:
        for indice in range(mib):
            if shutil.disk_usage(base).free < RESERVA + MIB:
                raise OSError("el espacio libre cayó por debajo del margen de reserva")
            bloque = os.urandom(MIB)
            vista = memoryview(bloque)
            while vista:
                n = f.write(vista)
                if not n:
                    raise OSError("la escritura no avanzó")
                escritos += n
                vista = vista[n:]
            if (indice + 1) % 8 == 0 or indice + 1 == mib:
                os.fsync(f.fileno())
            espera = inicio + segundos * (indice + 1) / mib - time.monotonic()
            if espera > 0:
                time.sleep(espera)
        os.fsync(f.fileno())
except KeyboardInterrupt:
    resultado = 130
    print("Escritura interrumpida. Se conserva el archivo parcial para identificarlo.", flush=True)
except OSError as error:
    resultado = 1
    print(f"Error de escritura: {error}", file=sys.stderr)
finally:
    transcurrido = time.monotonic() - inicio
    evento(f"DISCO fin PID={os.getpid()} ruta={datos} bytes={escritos} segundos_reales={transcurrido:.2f} resultado={resultado}")
    print("Se conservan los archivos. Recoge df y du ANTES de borrarlos.", flush=True)
    print(f"Limpieza exacta de esta ejecución:\n{comando_limpieza}", flush=True)
sys.exit(resultado)
PY
