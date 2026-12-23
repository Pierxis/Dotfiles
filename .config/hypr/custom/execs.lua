hl.on("hyprland.start", function ()
    -- Reabre Quickshell si se cierra
    hl.exec_cmd("$HOME/.config/hypr/custom/scripts/quickshell-watchdog.sh")
    -- Respalda la sesión anterior y pregunta qué apps reabrir
    hl.exec_cmd("$HOME/.config/hypr/custom/scripts/session-start.sh")
end)
