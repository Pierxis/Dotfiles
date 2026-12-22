#!/usr/bin/env bash
# Instala estos dotfiles en ~/.config, respaldando lo que haya antes.
set -euo pipefail
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/.config"
DEST="$HOME/.config"
BACKUP="$HOME/.config-backup-$(date +%Y%m%d-%H%M%S)"

echo "Se copiará:"
for d in "$SRC"/*; do echo "  - $(basename "$d")"; done
read -rp "¿Continuar? Se respaldará lo existente en $BACKUP [s/N] " a
[[ "$a" =~ ^[sS]$ ]] || { echo "Cancelado."; exit 0; }

mkdir -p "$BACKUP"
for item in "$SRC"/*; do
    name="$(basename "$item")"
    if [ -e "$DEST/$name" ]; then
        cp -a "$DEST/$name" "$BACKUP/" && echo "respaldado: $name"
    fi
done

cp -a "$SRC"/. "$DEST"/
echo "Listo. Respaldo en: $BACKUP"
echo "Reinicia Hyprland (o 'qs -c ii kill' para recargar Quickshell)."
