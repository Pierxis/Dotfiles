#!/usr/bin/env bash
# Muestra las apps de la sesión anterior para elegir cuáles reabrir, cada una en su escritorio.
# Uso: session-restore.sh          -> pregunta con una lista (todas marcadas)
#      session-restore.sh --all    -> reabre todo sin preguntar
STATE="${XDG_STATE_HOME:-$HOME/.local/state}"
IN="$STATE/hypr-session-prev.txt"          # copia tomada al iniciar Hyprland
[ -s "$IN" ] || IN="$STATE/hypr-session.txt"
[ -s "$IN" ] || { notify-send "Sesión" "No hay sesión guardada todavía"; exit 0; }

# Comandos de las ventanas que ya están abiertas, para no duplicarlas
running=$(hyprctl clients -j 2>/dev/null | jq -r '.[].pid' | while read -r pid; do
    tr '\0' ' ' < "/proc/$pid/cmdline" 2>/dev/null | sed 's/[[:space:]]*$//'; echo; done)

ws_list=(); cmd_list=(); rows=()
i=0
while IFS=$'\t' read -r ws f2 f3; do
    if [ -n "$f3" ]; then class="$f2"; cmd="$f3"; else class=$(basename "${f2%% *}"); cmd="$f2"; fi
    [ -n "$cmd" ] || continue
    grep -qxF -- "$cmd" <<<"$running" && continue            # ya abierta
    ws_list[i]="$ws"; cmd_list[i]="$cmd"
    rows+=(TRUE "$i" "$class" "$ws")
    i=$((i+1))
done < "$IN"

[ "$i" -gt 0 ] || { [ "$1" = "--all" ] || notify-send "Sesión" "Todas las apps de la sesión anterior ya están abiertas"; exit 0; }

if [ "$1" = "--all" ]; then
    chosen=$(seq 0 $((i-1)))
else
    chosen=$(zenity --list --checklist \
        --title="Restaurar sesión" \
        --text="Apps abiertas en la sesión anterior.\nDesmarca las que no quieras reabrir:" \
        --column="Abrir" --column="id" --column="Aplicación" --column="Escritorio" \
        --hide-column=2 --print-column=2 --separator=$'\n' \
        --ok-label="Reabrir" --cancel-label="Ninguna" \
        --width=460 --height=$((170 + 34 * i)) \
        "${rows[@]}" 2>/dev/null) || exit 0
fi
[ -n "$chosen" ] || exit 0

n=0
while read -r idx; do
    [ -n "$idx" ] || continue
    ws="${ws_list[idx]}"; cmd="${cmd_list[idx]}"
    hyprctl dispatch "hl.dsp.exec_cmd([==[$cmd]==], { workspace = \"$ws silent\" })" >/dev/null 2>&1
    n=$((n+1)); sleep 0.4
done <<<"$chosen"
notify-send "Sesión" "Reabiertas $n aplicaciones"
