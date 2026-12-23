hl.bind("CTRL+SUPER+ALT+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/hypr/custom/keybinds.lua"), {description = "Personal: Editar mis atajos"} )

--##! Personal: apilar ventanas
hl.bind("SUPER + ALT + J", hl.dsp.layout("togglesplit"), { description = "Ventana: Apilar arriba/abajo o lado a lado" })
hl.bind("SUPER + ALT + Down", hl.dsp.layout("preselect d"), { description = "Ventana: Abrir la siguiente abajo" })
hl.bind("SUPER + ALT + Up", hl.dsp.layout("preselect u"), { description = "Ventana: Abrir la siguiente arriba" })
hl.bind("SUPER + ALT + Left", hl.dsp.layout("preselect l"), { description = "Ventana: Abrir la siguiente a la izquierda" })
hl.bind("SUPER + ALT + Right", hl.dsp.layout("preselect r"), { description = "Ventana: Abrir la siguiente a la derecha" })

--##! Personal: lanzador de pentest / hacking ético
hl.bind("SUPER + ALT + P", hl.dsp.exec_cmd("~/.config/hypr/custom/scripts/pentest-menu.sh"), { description = "Pentest: Lanzador de herramientas" })

--##! Personal: restaurar sesión (reabrir apps guardadas)
hl.bind("SUPER + ALT + O", hl.dsp.exec_cmd("~/.config/hypr/custom/scripts/session-restore.sh"), { description = "Sesión: Elegir apps de la última sesión para reabrir" })
hl.bind("SUPER + ALT + K", hl.dsp.exec_cmd("~/.config/hypr/custom/scripts/session-keep.sh"), { description = "Sesión: Elegir apps que se abren en el próximo inicio" })
