# Dotfiles — Hyprland + Quickshell (Arch Linux)

Mi configuración de escritorio sobre **Arch Linux** con **Hyprland** y una shell hecha en
**Quickshell**. Basado en los excelentes [dots-hyprland de end-4](https://github.com/end-4/dots-hyprland),
con personalizaciones propias.

![Hyprland](https://img.shields.io/badge/WM-Hyprland-blue) ![Shell](https://img.shields.io/badge/Shell-Quickshell-green) ![Distro](https://img.shields.io/badge/Distro-Arch-1793D1)

## ✨ Qué incluye / personalizaciones

- **Pantalla de bloqueo propia** (nativa de Quickshell): página de ajustes con
  presets de diseño + botón aleatorio, fondo de Konachan solo para el bloqueo,
  y **notificaciones reales en el lock** (descartables).
- **Página de ajustes de inicio de sesión** (COSMIC Greeter): fondo personalizable.
- Teclas y menús en **español**.
- Watchdog que reabre Quickshell si se cae.
- Fondos animados con `mpvpaper` y temas "Live" desde Konachan.

## 📦 Dependencias principales

- `hyprland`, `quickshell`, `matugen`, `fuzzel`, `mpvpaper`
- `cliphist`, `wl-clipboard`, `hypridle`, `hyprlock` (fallback)
- Fuentes: *Google Sans Flex*, *Material Symbols Rounded*

> La base de end-4 trae un instalador completo que resuelve dependencias.
> Si partes de cero, instala primero [dots-hyprland](https://github.com/end-4/dots-hyprland)
> y luego sobrepón estos archivos.

## 🚀 Instalación

```bash
git clone https://github.com/<TU_USUARIO>/Dotfiles.git
cd Dotfiles
./install.sh      # copia .config/* a ~/.config (hace copia de seguridad antes)
```

El instalador respalda tu `~/.config` actual en `~/.config-backup-<fecha>` antes de copiar nada.

## 🔄 Para el dueño: guardar cambios

Tras tocar la config en vivo (`~/.config`), sincroniza y versiona:

```bash
cd ~/Dotfiles && ./sync.sh && git add -A && git commit -m "..." && git push
```

## 📝 Licencia y créditos

Código base de **[end-4/dots-hyprland](https://github.com/end-4/dots-hyprland)** bajo **GPL-3.0**.
Este repositorio mantiene la misma licencia (ver `LICENSE`). Gracias a end-4 y a la comunidad.
