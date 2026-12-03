#!/bin/bash
# ASSIO P4 · Miembro A: fecha, uptime y carga media del sistema.
set -euo pipefail
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
export LC_ALL=C
umask 027

if [[ ${1:-} == --help ]]; then
    echo 'Uso: status_cpu.sh  |  LOG_DIR=/ruta status_cpu.sh'
    echo 'Añade fecha ISO, uptime y carga media a LOG_DIR/status_cpu.log.'
    exit 0
fi
[[ $# -eq 0 ]] || { echo 'Error: no se admiten argumentos. Usa --help.' >&2; exit 2; }

LOG_DIR="${LOG_DIR:-/var/log/aurora6}"
mkdir -p -- "$LOG_DIR"
{
    printf '=== %s ===\n' "$(date --iso-8601=seconds)"
    # uptime muestra tiempo encendido, usuarios y carga media de 1, 5 y 15 min.
    uptime
    printf '\n'
} >> "$LOG_DIR/status_cpu.log"
