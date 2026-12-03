#!/bin/bash
# ASSIO P4 · Miembro C: fecha y uso de los sistemas de archivos.
set -euo pipefail
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
export LC_ALL=C
umask 027

if [[ ${1:-} == --help ]]; then
    echo 'Uso: status_disco.sh [RUTA]  |  LOG_DIR=/ruta status_disco.sh [RUTA]'
    echo 'Sin ruta registra todos los sistemas de archivos. Salida: LOG_DIR/status_disco.log.'
    exit 0
fi
[[ $# -le 1 ]] || { echo 'Error: indica como máximo una ruta.' >&2; exit 2; }
if [[ $# -eq 1 && ! -e "$1" ]]; then
    printf 'Error: no existe la ruta %s.\n' "$1" >&2
    exit 2
fi

LOG_DIR="${LOG_DIR:-/var/log/aurora6}"
mkdir -p -- "$LOG_DIR"
{
    printf '=== %s | ruta=%s ===\n' "$(date --iso-8601=seconds)" "${1:-todos}"
    if [[ $# -eq 1 ]]; then df -h -- "$1"; else df -h; fi
    printf '\n'
} >> "$LOG_DIR/status_disco.log"
