#!/usr/bin/env bash
# Al iniciar Hyprland: respalda la sesión anterior, habilita el guardado periódico y:
#  - si elegiste apps con Super+Alt+K antes de apagar, las abre solas;
#  - si no, tras unos segundos pregunta qué apps reabrir.
STATE="${XDG_STATE_HOME:-$HOME/.local/state}"
KEEP="$STATE/hypr-session-keep.txt"
DIR="$(dirname "$(readlink -f "$0")")"
mkdir -p "$STATE"
[ -s "$STATE/hypr-session.txt" ] && cp -f "$STATE/hypr-session.txt" "$STATE/hypr-session-prev.txt"
touch "$XDG_RUNTIME_DIR/hypr-session-ready-$HYPRLAND_INSTANCE_SIGNATURE"

sleep 6   # dejar que cargue la barra y las notificaciones

if [ -f "$KEEP" ]; then
    mv -f "$KEEP" "$STATE/hypr-session-prev.txt"   # se usa una sola vez
    [ -s "$STATE/hypr-session-prev.txt" ] || exit 0 # elegiste no abrir ninguna
    exec "$DIR/session-restore.sh" --all
fi
exec "$DIR/session-restore.sh"
