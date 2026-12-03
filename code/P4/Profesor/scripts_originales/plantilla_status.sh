#!/bin/bash
# ASSIO P4 · Copia como status_TU_METRICA.sh y adapta las dos líneas indicadas.
set -euo pipefail
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
export LC_ALL=C
umask 027

# ADAPTAR 1: nombre sin espacios (por ejemplo: cpu, red o disco).
METRICA="mi_metrica"
LOG_DIR="${LOG_DIR:-/var/log/aurora6}"
mkdir -p -- "$LOG_DIR"
{
    printf '=== %s ===\n' "$(date --iso-8601=seconds)"
    # ADAPTAR 2: uptime (A), ip -s link (B) o df -h (C).
    uptime
    printf '\n'
} >> "$LOG_DIR/status_${METRICA}.log"
