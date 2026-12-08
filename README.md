# pkg-tui

Instaladores de paquetes para Arch en terminal, hechos con **fzf** + **gum**:

- **pac-install**: repos oficiales (core + extra): instalar, desinstalar, actualizar y limpiar huérfanos.
- **aur-install**: AUR vía `yay`: instalar (con preview de info y PKGBUILD), desinstalar y actualizar.

Se abren en kitty con la clase `app-tui`, flotando y centradas (1400×900) en Hyprland.

## Instalar

```bash
git clone https://github.com/Zen-Tony/pkg-tui.git ~/pkg-tui
cd ~/pkg-tui
./install.sh
```

Instala lo que falte (fzf, gum, kitty y opcionalmente yay), copia los scripts a `~/.local/bin`,
crea los `.desktop` y agrega la regla de ventana a `~/.config/hypr/rules.lua`, `hyprland.lua`
o `hyprland.conf`, según cuál exista. Lo puedes correr varias veces sin que se dupliquen cosas.

## Desinstalar

```bash
./install.sh --uninstall
```

## Ajustes

Para cambiar el tamaño de la ventana, edita `SIZE_W` / `SIZE_H` al inicio de `install.sh` y vuelve a correrlo.
