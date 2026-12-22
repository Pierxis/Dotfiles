#!/usr/bin/env bash
# Relanza las apps guardadas en su escritorio. Uso: session-restore.sh
IN="${XDG_STATE_HOME:-$HOME/.local/state}/hypr-session.txt"
[ -f "$IN" ] || { notify-send "Sesión" "No hay sesión guardada todavía"; exit 0; }
n=0
while IFS=$'\t' read -r ws cmd; do
    [ -n "$cmd" ] || continue
    hyprctl dispatch exec "[workspace $ws silent] $cmd" >/dev/null 2>&1
    n=$((n+1)); sleep 0.3
done < "$IN"
notify-send "Sesión" "Restauradas $n ventanas"
