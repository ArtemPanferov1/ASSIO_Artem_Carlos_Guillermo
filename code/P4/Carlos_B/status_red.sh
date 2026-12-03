#!/bin/bash
# ASSIO P4 · Miembro B: fecha y estadísticas básicas de interfaz.
set -euo pipefail
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
export LC_ALL=C
umask 027

if [[ ${1:-} == --help ]]; then
    echo 'Uso: status_red.sh [INTERFAZ]  |  LOG_DIR=/ruta status_red.sh [INTERFAZ]'
    echo 'Sin interfaz registra todas. Salida: LOG_DIR/status_red.log.'
    exit 0
fi
[[ $# -le 1 ]] || { echo 'Error: indica como máximo una interfaz.' >&2; exit 2; }
command -v ip >/dev/null || { echo 'Error: falta ip (paquete iproute2).' >&2; exit 1; }
INTERFAZ="${1:-}"
if [[ -n "$INTERFAZ" ]]; then
    ip link show dev "$INTERFAZ" >/dev/null || {
        printf 'Error al consultar %s. Revisa el nombre (ip -br link) y los permisos.\n' "$INTERFAZ" >&2
        exit 2
    }
fi

LOG_DIR="${LOG_DIR:-/var/log/aurora6}"
mkdir -p -- "$LOG_DIR"
{
    printf '=== %s | interfaz=%s ===\n' "$(date --iso-8601=seconds)" "${INTERFAZ:-todas}"
    if [[ -n "$INTERFAZ" ]]; then ip -s link show dev "$INTERFAZ"; else ip -s link show; fi
    printf '\n'
} >> "$LOG_DIR/status_red.log"
