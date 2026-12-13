#!/usr/bin/env bash
# ASSIO P4 - actividad ICMP moderada hacia el destino indicado en la práctica.
set -euo pipefail

if [[ ${1:-} == -h || ${1:-} == --help ]]; then
    cat <<'AYUDA'
Uso: generar_trafico_red.sh DESTINO [segundos] [intervalo_s]
DESTINO: IP o nombre del equipo autorizado por el docente; es obligatorio.
Predeterminados: 60 segundos e intervalo de 1 segundo (máximo 1 paquete/s).
Límites: 1-120 segundos; intervalo entero de 1-5 segundos.
Ejemplo de comprobación local: ./generar_trafico_red.sh 127.0.0.1 5 1
En otra SSH: ping -c 10 DESTINO; ip -s link; ss -tuna
Usar 127.0.0.1 mide loopback: sus paquetes aparecen en lo, no en la NIC.
Genera ICMP para observar actividad y latencia; no satura la red.
ss -tuna lista TCP/UDP y no muestra las solicitudes ICMP de ping.
Ctrl+C detiene la prueba. No requiere sudo.
AYUDA
    exit 0
fi
if (( $# < 1 || $# > 3 )); then
    printf 'Uso: %s DESTINO [segundos=60] [intervalo_s=1]\n' "$0" >&2
    exit 2
fi
destino=$1
segundos=${2:-60}
intervalo=${3:-1}
if [[ -z $destino || $destino == -* || $destino =~ [[:space:]] ]]; then
    printf 'Error: indica una sola IP o nombre de destino válido.\n' >&2
    exit 2
fi
if [[ ! $segundos =~ ^[0-9]{1,3}$ || ! $intervalo =~ ^[0-9]$ ]]; then
    printf 'Error: segundos e intervalo deben ser enteros; usa --help.\n' >&2
    exit 2
fi
segundos=$((10#$segundos))
intervalo=$((10#$intervalo))
if (( segundos < 1 || segundos > 120 || intervalo < 1 || intervalo > 5 )); then
    printf 'Error: duración 1-120 s e intervalo 1-5 s.\n' >&2
    exit 2
fi
for herramienta in ping timeout; do
    command -v "$herramienta" >/dev/null || {
        printf 'Falta %s. En Ubuntu, ping pertenece a iputils-ping.\n' "$herramienta" >&2
        exit 1
    }
done
evento() {
    printf '[%s] %s\n' "$(date --iso-8601=seconds)" "$*"
    if command -v logger >/dev/null; then
        timeout 2s logger -t aurora6-p4 -- "$*" 2>/dev/null || true
    fi
}
prueba_pid=
finalizar() {
    local codigo=$?
    trap - EXIT INT TERM
    if [[ -n $prueba_pid ]] && kill -0 "$prueba_pid" 2>/dev/null; then
        # timeout reenvía TERM a ping; wait impide dejar la carga huérfana.
        kill -TERM "$prueba_pid" 2>/dev/null || true
        wait "$prueba_pid" 2>/dev/null || true
    fi
    evento "RED fin PID=$$ destino=$destino resultado=$codigo"
}
trap finalizar EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
cantidad=$(( (segundos + intervalo - 1) / intervalo ))
evento "RED inicio PID=$$ destino=$destino segundos=$segundos intervalo_s=$intervalo paquetes_max=$cantidad"
printf 'Prueba ICMP moderada. Observa la interfaz con ip -s link en otra sesión SSH.\n'
if command -v ip >/dev/null; then
    if [[ $destino == *:* ]]; then
        ip -6 route get "$destino" 2>/dev/null || true
    else
        ip route get "$destino" 2>/dev/null || true
    fi
fi
# -w limita ping; timeout añade un límite total incluso si falla la resolución DNS.
# Se conserva el código de ping: 0 si responde, 1 sin respuesta, 2 error.
set +e
timeout --signal=TERM --kill-after=2s "$((segundos + 5))s" \
    ping -n -c "$cantidad" -i "$intervalo" -W 2 -w "$segundos" -- "$destino" &
prueba_pid=$!
wait "$prueba_pid"
resultado=$?
prueba_pid=
set -e
if (( resultado != 0 )); then
    printf 'La prueba terminó con código %s; conserva la pérdida o error como evidencia.\n' "$resultado" >&2
fi
exit "$resultado"
