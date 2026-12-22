#!/usr/bin/env bash
# Guarda la lista de paquetes instalados para poder reinstalar/reproducir el sistema.
set -euo pipefail
OUT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/packages"
mkdir -p "$OUT"
pacman -Qqen > "$OUT/pkglist-oficiales.txt"   # repos oficiales (explícitos)
pacman -Qqem > "$OUT/pkglist-aur.txt"          # AUR / externos
systemctl list-unit-files --state=enabled --type=service --no-legend 2>/dev/null \
  | awk '{print $1}' > "$OUT/servicios-activos.txt" || true
echo "Guardado en $OUT:"
printf "  oficiales: %s\n  aur: %s\n" \
  "$(wc -l < "$OUT/pkglist-oficiales.txt")" "$(wc -l < "$OUT/pkglist-aur.txt")"
