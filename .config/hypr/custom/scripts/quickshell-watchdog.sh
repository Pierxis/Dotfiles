#!/usr/bin/env bash
# Reabre Quickshell si se cierra y guarda el motivo.
# Registro: ~/.local/state/quickshell-watchdog/
# Para detenerlo: pkill -f quickshell-watchdog.sh

config="${qsConfig:-ii}"
state="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell-watchdog"
runtime="${XDG_RUNTIME_DIR:-/run/user/$UID}"
events="$state/eventos.log"
output="$state/salida.log"
max_restarts=4      # intentos permitidos...
window=300          # ...en estos segundos

mkdir -p "$state"
exec 9>"$runtime/quickshell-watchdog.lock"
flock -n 9 || exit 0    # ya hay otro vigilante

log() { printf '%s %s\n' "$(date '+%F %T')" "$*" >>"$events"; }
# Coincidencia exacta: ignora las llamadas "qs -c ii ipc call ..."
running() { pgrep -u "$UID" -xf "(/usr/bin/)?(qs|quickshell) -c $config" >/dev/null; }
session_alive() { hyprctl version >/dev/null 2>&1; }

log "Vigilante iniciado"
sleep 10 9>&-
restarts=()

while session_alive; do
    if running; then sleep 3 9>&-; continue; fi
    # Margen por si es un reinicio manual de la barra
    sleep 3 9>&-
    running && continue
    session_alive || break

    now=$(date +%s)
    recent=()
    for t in "${restarts[@]}"; do (( now - t < window )) && recent+=("$t"); done
    restarts=("${recent[@]}")
    if (( ${#restarts[@]} >= max_restarts )); then
        log "Demasiados cierres seguidos; dejo de intentarlo"
        notify-send -u critical "Quickshell" "Se cerró varias veces seguidas. Registro: $state" 9>&-
        exit 1
    fi
    restarts+=("$now")

    # Conserva el registro interno de la instancia que se cerró
    last=$(ls -t "$runtime"/quickshell/by-id/*/log.log 2>/dev/null | head -n1)
    [[ -n $last ]] && cp -- "$last" "$state/cierre-$(date +%Y%m%d-%H%M%S).log"
    ls -t "$state"/cierre-*.log 2>/dev/null | tail -n +11 | xargs -r -d '\n' rm -f --

    log "Quickshell no estaba abierto; lo reabro"
    [[ -f $output ]] && mv -f -- "$output" "$output.anterior"
    qs -c "$config" >"$output" 2>&1 9>&-
    log "Quickshell terminó con código $?"
done
log "Sesión terminada"
