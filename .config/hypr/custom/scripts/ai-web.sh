#!/usr/bin/env bash
# Opens an AI website as a docked Chrome window, or brings back the one already open.
case "$1" in
    chatgpt) host=chatgpt.com;       url=https://chatgpt.com/ ;;
    manus)   host=manus.im;          url=https://manus.im/app ;;
    gemini)  host=gemini.google.com; url=https://gemini.google.com/app ;;
    *) echo "Uso: $0 chatgpt|manus|gemini" >&2; exit 1 ;;
esac

addr=$(hyprctl clients -j | jq -r --arg c "chrome-${host}__" 'first(.[] | select(.class | startswith($c)) | .address) // empty')
if [ -n "$addr" ]; then
    ws=$(hyprctl activeworkspace -j | jq -r .id)
    hyprctl dispatch "hl.dsp.window.move({ workspace = $ws, follow = false, window = \"address:$addr\" })"
    hyprctl dispatch "hl.dsp.focus({ window = \"address:$addr\" })"
    hyprctl dispatch "hl.dsp.window.alter_zorder({ mode = \"top\", window = \"address:$addr\" })"
else
    exec google-chrome-stable --app="$url"
fi
