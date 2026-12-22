#!/usr/bin/env bash
# Pone un fondo en la pantalla de inicio de sesión (cosmic-greeter).
# Uso: login_wallpaper.sh [ruta]   (sin ruta usa el fondo actual de illogical-impulse)
# El greeter corre con su propio usuario y no puede leer /home/alexis (permisos 700),
# así que la imagen se copia a /usr/share/backgrounds con pkexec.
set -euo pipefail

CONFIG="$HOME/.config/illogical-impulse/config.json"
DEST="/usr/share/backgrounds/login-screen.jpg"
TMP="$(mktemp --suffix=.jpg)"
trap 'rm -f "$TMP"' EXIT

src="${1:-}"
if [[ -z "$src" ]]; then
    src="$(jq -r '.background.wallpaperPath // empty' "$CONFIG")"
fi
if [[ -z "$src" || ! -f "$src" ]]; then
    echo "ERROR no encuentro el fondo: ${src:-vacío}"
    exit 1
fi

mime="$(file -b --mime-type "$src")"
case "$mime" in
    video/*|image/gif)
        echo "Sacando un fotograma del fondo animado…"
        ffmpeg -loglevel error -y -ss 1 -i "$src" -frames:v 1 -q:v 2 "$TMP" \
            || ffmpeg -loglevel error -y -i "$src" -frames:v 1 -q:v 2 "$TMP"
        ;;
    image/*)
        ffmpeg -loglevel error -y -i "$src" -frames:v 1 -q:v 2 "$TMP"
        ;;
    *)
        echo "ERROR tipo de archivo no soportado: $mime"
        exit 1
        ;;
esac

echo "Pidiendo permiso para copiar la imagen…"
if ! pkexec install -D -m 644 "$TMP" "$DEST"; then
    echo "ERROR no se dio el permiso"
    exit 1
fi

dir="$HOME/.config/cosmic/com.system76.CosmicBackground/v1"
mkdir -p "$dir"
echo "true" > "$dir/same-on-all"
cat > "$dir/all" <<EOF
(
    output: "all",
    source: Path("$DEST"),
    filter_by_theme: false,
    rotation_frequency: 300,
    filter_method: Lanczos,
    scaling_mode: Zoom,
    sampling_method: Alphanumeric,
)
EOF

echo "OK"
