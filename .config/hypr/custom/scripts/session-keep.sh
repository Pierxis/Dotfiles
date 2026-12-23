#!/usr/bin/env bash
# Elegir, antes de apagar o reiniciar, qué apps abiertas se reabren en el próximo inicio.
# Al iniciar, session-start.sh las abre solas, sin preguntar (una sola vez).
STATE="${XDG_STATE_HOME:-$HOME/.local/state}"
KEEP="$STATE/hypr-session-keep.txt"
DIR="$(dirname "$(readlink -f "$0")")"

mapfile -t lines < <("$DIR/session-save.sh" --print)
[ "${#lines[@]}" -gt 0 ] || { notify-send "Sesión" "No hay apps abiertas que se puedan guardar"; exit 0; }

rows=()
for i in "${!lines[@]}"; do
    IFS=$'\t' read -r ws class _ <<<"${lines[i]}"
    rows+=(TRUE "$i" "$class" "$ws")
done

extra=""
[ -f "$KEEP" ] && extra="\n(Ya habías elegido $(grep -c . "$KEEP") apps; esta elección la reemplaza.)"

chosen=$(zenity --list --checklist \
    --title="Mantener para el próximo inicio" \
    --text="Marca las apps que quieres que se abran solas\nla próxima vez que enciendas el PC:$extra" \
    --column="Mantener" --column="id" --column="Aplicación" --column="Escritorio" \
    --hide-column=2 --print-column=2 --separator=$'\n' \
    --ok-label="Guardar" --cancel-label="Cancelar" \
    --width=460 --height=$((190 + 34 * ${#lines[@]})) \
    "${rows[@]}" 2>/dev/null) || exit 0

: > "$KEEP"
n=0
while read -r idx; do
    [ -n "$idx" ] || continue
    printf '%s\n' "${lines[idx]}" >> "$KEEP"; n=$((n+1))
done <<<"$chosen"

if [ "$n" -eq 0 ]; then
    notify-send "Sesión" "Listo: en el próximo inicio no se abrirá ninguna app"
else
    notify-send "Sesión" "Listo: en el próximo inicio se abrirán $n apps"
fi
