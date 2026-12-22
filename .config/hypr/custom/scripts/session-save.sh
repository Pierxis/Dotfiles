#!/usr/bin/env bash
# Guarda las ventanas abiertas (escritorio + comando) para restaurarlas luego.
OUT="${XDG_STATE_HOME:-$HOME/.local/state}/hypr-session.txt"
command -v jq >/dev/null || exit 0
tmp="$(mktemp)"
hyprctl clients -j 2>/dev/null | jq -r '.[] | select(.workspace.id > 0) | "\(.workspace.id)\t\(.pid)\t\(.class)"' \
| while IFS=$'\t' read -r ws pid class; do
    case "$class" in steam_app_*|"") continue;; esac      # no relanzar juegos
    [ -r "/proc/$pid/cmdline" ] || continue
    cmd=$(tr '\0' ' ' < "/proc/$pid/cmdline" | sed 's/[[:space:]]*$//')
    case "$cmd" in
        ""|*quickshell*|qs\ -c*|*hyprctl*|*xdg-desktop-portal*|*pipewire*|*/fish|*/bash|*/zsh) continue;;
    esac
    printf '%s\t%s\n' "$ws" "$cmd" >> "$tmp"
done
[ -s "$tmp" ] && mv "$tmp" "$OUT" || rm -f "$tmp"
