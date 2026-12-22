#!/usr/bin/env bash
# Copia la config en vivo (~/.config) de vuelta al repo, excluyendo basura y secretos.
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
for d in hypr quickshell/ii matugen fuzzel; do
    [ -e "$HOME/.config/$d" ] || continue
    mkdir -p "$REPO/.config/$(dirname "$d")"
    rsync -a --delete \
        --exclude '.git' --exclude '.venv' --exclude '__pycache__' --exclude 'node_modules' \
        --exclude '*.log' --exclude 'generated/' --exclude 'cache/' --exclude '*_thumbnails/' \
        --exclude 'colors.conf' --exclude 'colorgen/' \
        "$HOME/.config/$d/" "$REPO/.config/$d/"
done
echo "Sincronizado. Revisa 'git status' y commitea."
