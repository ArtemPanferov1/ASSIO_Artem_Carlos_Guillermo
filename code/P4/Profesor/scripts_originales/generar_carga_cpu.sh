#!/usr/bin/env bash
# ASSIO P4 - carga acotada de CPU y RAM. Ejecutar como usuario normal.
set -euo pipefail

if [[ ${1:-} == -h || ${1:-} == --help ]]; then
    cat <<'AYUDA'
Uso: generar_carga_cpu.sh [segundos] [procesos] [RAM_total_MiB]
Predeterminados: 60 segundos, 1 proceso y 64 MiB de RAM en total.
Límites: 1-120 s, 1-4 procesos (sin superar las CPU lógicas), 1-256 MiB.
La RAM solicitada no puede superar el 25 % de MemAvailable.
Ejemplo: ./generar_carga_cpu.sh 60 1 64
En otra sesión SSH: top; ps aux --sort=-%cpu | head; free -h; uptime
Los procesos se llaman aurora6-cpu. Ctrl+C detiene y libera la carga.
Una CPU lógica ocupada no implica que toda la máquina esté saturada.
AYUDA
    exit 0
fi
if (( $# > 3 )); then
    printf 'Error: demasiados argumentos. Usa --help.\n' >&2
    exit 2
fi
command -v python3 >/dev/null || { printf 'Falta python3.\n' >&2; exit 1; }
exec python3 - "${1:-60}" "${2:-1}" "${3:-64}" <<'PY'
import datetime
import hashlib
import multiprocessing as mp
import os
import shutil
import signal
import subprocess
import sys
import time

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

def trabajo(numero, memoria_bytes, fin):
    signal.signal(signal.SIGINT, signal.SIG_IGN)
    signal.signal(signal.SIGTERM, signal.SIG_DFL)
    try:
        with open("/proc/self/comm", "w", encoding="ascii") as f:
            f.write("aurora6-cpu")
    except OSError:
        pass
    memoria = bytearray(memoria_bytes)
    for pos in range(0, memoria_bytes, 4096):
        memoria[pos] = 1  # Tocar páginas para que la RAM sea observable.
    bloque = bytes(range(256)) * 256
    print(f"Trabajador {numero}: PID={os.getpid()}, RAM={memoria_bytes / 2**20:.1f} MiB",
          flush=True)
    while time.monotonic() < fin:
        hashlib.sha256(bloque).digest()
    # Mantener la reserva de memoria hasta que termine este trabajador.
    assert memoria[0] == 1

try:
    if any(not s.isascii() or not s.isdigit() for s in sys.argv[1:]):
        raise ValueError("los tres parámetros deben ser enteros positivos")
    segundos, procesos, mib = map(int, sys.argv[1:])
    max_procesos = min(4, os.cpu_count() or 1)
    if not 1 <= segundos <= 120:
        raise ValueError("duración admitida: 1-120 segundos")
    if not 1 <= procesos <= max_procesos:
        raise ValueError(f"procesos admitidos en este equipo: 1-{max_procesos}")
    if not 1 <= mib <= 256:
        raise ValueError("RAM total admitida: 1-256 MiB")
    with open("/proc/meminfo", encoding="ascii") as f:
        disponible = next(int(line.split()[1]) * 1024
                          for line in f if line.startswith("MemAvailable:"))
    if mib * 2**20 > disponible // 4:
        raise ValueError("la RAM solicitada supera el 25 % de MemAvailable; reduce los MiB")
except (ValueError, OSError, StopIteration) as error:
    print(f"Error: {error}", file=sys.stderr)
    sys.exit(2)

def interrumpir(_senal, _marco):
    raise KeyboardInterrupt

signal.signal(signal.SIGTERM, interrumpir)
trabajadores = []
resultado = 0
# El programa está en stdin: fork evita que otro método intente importar <stdin>.
# Este script está destinado a Linux/Ubuntu.
contexto = mp.get_context("fork")
evento(f"CPU inicio PID={os.getpid()} segundos={segundos} procesos={procesos} RAM_total_MiB={mib}")
try:
    fin = time.monotonic() + segundos
    total = mib * 2**20
    for i in range(procesos):
        cuota = total // procesos + (1 if i < total % procesos else 0)
        p = contexto.Process(target=trabajo, args=(i + 1, cuota, fin))
        p.start()
        trabajadores.append(p)
    for p in trabajadores:
        p.join()
    if any(p.exitcode != 0 for p in trabajadores):
        resultado = 1
        print("Algún trabajador terminó con error; consulta su salida.", file=sys.stderr)
except KeyboardInterrupt:
    resultado = 130
    print("Carga interrumpida; liberando los procesos y la RAM.", flush=True)
finally:
    for p in trabajadores:
        if p.is_alive():
            p.terminate()
    for p in trabajadores:
        p.join(timeout=2)
        if p.is_alive():
            p.kill()
            p.join()
    evento(f"CPU fin PID={os.getpid()} resultado={resultado}")
sys.exit(resultado)
PY
