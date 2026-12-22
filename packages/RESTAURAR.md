# Restaurar paquetes en una instalación limpia de Arch

```bash
# 1) Oficiales (incluye BlackArch si ya añadiste su repo con strap.sh)
sudo pacman -S --needed - < pkglist-oficiales.txt

# 2) AUR (con yay o paru)
yay -S --needed - < pkglist-aur.txt
```
`servicios-activos.txt` es solo referencia de qué servicios tenías habilitados.
