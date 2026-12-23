#!/usr/bin/env bash
# Guarda las ventanas abiertas (escritorio, clase, comando) para restaurarlas luego.
# Lo llama hypr-session-save.timer cada 90 s.
# Uso: session-save.sh            -> guarda en ~/.local/state/hypr-session.txt
#      session-save.sh --print    -> solo imprime la lista actual
STATE="${XDG_STATE_HOME:-$HOME/.local/state}"
OUT="$STATE/hypr-session.txt"
EXCLUDE="$HOME/.config/hypr/custom/session-exclude.txt"
command -v jq >/dev/null || exit 0

# systemd puede no tener la variable de Hyprland: tomar la instancia más reciente
if [ -z "$HYPRLAND_INSTANCE_SIGNATURE" ]; then
    HYPRLAND_INSTANCE_SIGNATURE=$(ls -t "$XDG_RUNTIME_DIR/hypr" 2>/dev/null | head -1)
    export HYPRLAND_INSTANCE_SIGNATURE
fi
[ -n "$HYPRLAND_INSTANCE_SIGNATURE" ] || exit 0

json=$(hyprctl clients -j 2>/dev/null) || exit 0
jq -e 'type=="array"' >/dev/null 2>&1 <<<"$json" || exit 0

# Reglas de exclusión (sin comentarios ni líneas vacías)
mapfile -t rules < <(sed -e 's/#.*//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' "$EXCLUDE" 2>/dev/null | grep -v '^$')

excluded() {   # $1 = clase, $2 = comando
    shopt -s nocasematch
    local r
    for r in "${rules[@]}"; do
        # shellcheck disable=SC2053
        [[ $1 == $r || $2 == $r ]] && return 0
    done
    return 1
}

list() {
    jq -r '.[] | select(.workspace.id > 0) | "\(.workspace.id)\t\(.pid)\t\(.class)"' <<<"$json" \
    | while IFS=$'\t' read -r ws pid class; do
        case "$class" in ""|sesiontest) continue;; esac
        [ -r "/proc/$pid/cmdline" ] || continue
        cmd=$(tr '\0' ' ' < "/proc/$pid/cmdline" | sed 's/[[:space:]]*$//')
        case "$cmd" in
            ""|*quickshell*|qs\ -c*|*hyprctl*|*xdg-desktop-portal*|*pipewire*|*zenity*|*/fish|*/bash|*/zsh) continue;;
        esac
        excluded "$class" "$cmd" && continue
        printf '%s\t%s\t%s\n' "$ws" "$class" "$cmd"
    done | awk -F'\t' '!seen[$3]++'     # una sola vez cada app (p. ej. varias ventanas de Firefox)
}

if [ "$1" = "--print" ]; then list; exit 0; fi

# No guardar hasta que session-start.sh haya respaldado la sesión anterior,
# para no pisarla con la sesión nueva (aún vacía) al encender el PC.
[ -f "$XDG_RUNTIME_DIR/hypr-session-ready-$HYPRLAND_INSTANCE_SIGNATURE" ] || exit 0

tmp="$(mktemp "$STATE/.hypr-session.XXXXXX")"
list > "$tmp"
[ -s "$tmp" ] && mv "$tmp" "$OUT" || rm -f "$tmp"
