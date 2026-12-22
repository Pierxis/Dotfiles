#!/usr/bin/env bash
# Downloads a random safe Konachan image for use as a LOCK-SCREEN-ONLY background.
# Does NOT touch the desktop wallpaper. Prints "IMAGE:<path>" on success, "ERROR:<msg>" on failure.

XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
LOCK_DIR="$XDG_CONFIG_HOME/illogical-impulse/lock_backgrounds"
CONFIG_JSON="$XDG_CONFIG_HOME/illogical-impulse/config.json"
mkdir -p "$LOCK_DIR"

if ! command -v jq &>/dev/null; then echo "ERROR:falta jq"; exit 1; fi
if ! command -v curl &>/dev/null; then echo "ERROR:falta curl"; exit 1; fi

userAgent=$(jq -r '.networking.userAgent // empty' "$CONFIG_JSON" 2>/dev/null)
[ -z "$userAgent" ] && userAgent="Mozilla/5.0"

page=$((1 + RANDOM % 1000))
response=$(curl -sfA "$userAgent" "https://konachan.net/post.json?tags=rating%3Asafe&limit=1&page=$page")
if [ -z "$response" ]; then echo "ERROR:sin respuesta de Konachan (revisa tu conexion)"; exit 1; fi

link=$(echo "$response" | jq -r '.[0].file_url // empty')
if [ -z "$link" ]; then echo "ERROR:no se encontro imagen"; exit 1; fi
[[ "$link" == //* ]] && link="https:$link"

ext=$(echo "$link" | awk -F. '{print $NF}' | cut -d'?' -f1)
case "$ext" in jpg|jpeg|png|webp) ;; *) ext="jpg" ;; esac

# Rotate between two files so the lock background actually changes (same path = no visual update)
if [ -f "$LOCK_DIR/lock_konachan.$ext" ]; then
    out="$LOCK_DIR/lock_konachan_b.$ext"
    rm -f "$LOCK_DIR/lock_konachan_b."* 2>/dev/null
else
    out="$LOCK_DIR/lock_konachan.$ext"
    rm -f "$LOCK_DIR/lock_konachan."* 2>/dev/null
fi

if ! curl -sfA "$userAgent" "$link" -o "$out"; then echo "ERROR:no se pudo descargar"; exit 1; fi
if [ ! -s "$out" ]; then echo "ERROR:descarga vacia"; exit 1; fi

echo "IMAGE:$out"
