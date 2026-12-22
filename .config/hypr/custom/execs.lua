hl.on("hyprland.start", function ()
    -- Reabre Quickshell si se cierra
    hl.exec_cmd("$HOME/.config/hypr/custom/scripts/quickshell-watchdog.sh")
end)
