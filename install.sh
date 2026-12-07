#!/usr/bin/env bash
# Instala pac-install y aur-install (TUIs con fzf + gum) + lanzadores .desktop
# + regla de Hyprland para que floten centradas.
#
#   ./install.sh              instalar / actualizar
#   ./install.sh --uninstall  quitar todo
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="$HOME/.local/bin"
APP_DIR="$HOME/.local/share/applications"
HYPR_DIR="$HOME/.config/hypr"
CLASS="app-tui"
SIZE_W=1400
SIZE_H=900
MARK_BEGIN="# >>> pkg-tui >>>"
MARK_END="# <<< pkg-tui <<<"

info() { printf '\033[1;34m::\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m✓\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!\033[0m %s\n' "$*"; }

# ---------- detectar archivo de config de Hyprland ----------
hypr_target() {
  if   [[ -f $HYPR_DIR/rules.lua ]];      then echo "$HYPR_DIR/rules.lua lua"
  elif [[ -f $HYPR_DIR/hyprland.lua ]];   then echo "$HYPR_DIR/hyprland.lua lua"
  elif [[ -f $HYPR_DIR/hyprland.conf ]];  then echo "$HYPR_DIR/hyprland.conf conf"
  fi
}

# Los marcadores usan '#', así que en Lua se escriben como comentario '--'
markers() { # $1 = lua|conf
  if [[ $1 == lua ]]; then echo "-- ${MARK_BEGIN#\# }|-- ${MARK_END#\# }"
  else echo "$MARK_BEGIN|$MARK_END"; fi
}

remove_hypr_rule() {
  local target=$1 kind=$2 b e
  IFS='|' read -r b e < <(markers "$kind")
  if grep -qF -- "$b" "$target"; then
    sed -i "\|^$b\$|,\|^$e\$|d" "$target"
    ok "Regla de Hyprland quitada de $target"
  fi
}

add_hypr_rule() {
  local target=$1 kind=$2 b e
  IFS='|' read -r b e < <(markers "$kind")
  remove_hypr_rule "$target" "$kind" >/dev/null   # idempotente
  cp "$target" "$target.bak"
  if [[ $kind == lua ]]; then
    cat >> "$target" <<EOF

$b
-- TUI apps (pac-install, aur-install, etc.) flotando y centradas
hl.window_rule({
    name   = "float-$CLASS",
    match  = { class = "^$CLASS\$" },

    float  = true,
    size   = "$SIZE_W $SIZE_H",
    center = true,
})
$e
EOF
  else
    cat >> "$target" <<EOF

$b
windowrule = match:class ^($CLASS)\$, float on, size $SIZE_W $SIZE_H, center on
$e
EOF
  fi
  ok "Regla de Hyprland añadida a $target (respaldo: $target.bak)"
}

write_desktop() { # $1 = id, $2 = Name, $3 = Comment, $4 = keywords
  cat > "$APP_DIR/$1.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=$2
GenericName=Instalador de paquetes
Comment=$3
Exec=kitty --class $CLASS --title "$2" -e $BIN_DIR/$1
Icon=system-software-install
Terminal=false
Categories=System;Settings;PackageManager;
Keywords=$4
EOF
}

# ---------- desinstalar ----------
if [[ ${1:-} == --uninstall ]]; then
  rm -f "$BIN_DIR"/{pac-install,aur-install} "$APP_DIR"/{pac-install,aur-install}.desktop
  ok "Scripts y lanzadores eliminados"
  if read -r target kind < <(hypr_target); then remove_hypr_rule "$target" "$kind"; fi
  command -v hyprctl >/dev/null && hyprctl reload >/dev/null 2>&1 || true
  exit 0
fi

# ---------- dependencias ----------
command -v pacman >/dev/null || { echo "Esto es para Arch Linux (pacman no encontrado)."; exit 1; }

missing=()
for dep in fzf gum kitty git; do command -v "$dep" >/dev/null || missing+=("$dep"); done
if ((${#missing[@]})); then
  info "Instalando dependencias: ${missing[*]}"
  sudo pacman -S --needed "${missing[@]}"
fi
ok "fzf, gum y kitty presentes"

if ! command -v yay >/dev/null; then
  info "yay no está instalado (lo necesita aur-install)."
  read -rp "¿Instalar yay-bin desde el AUR ahora? [S/n] " ans
  if [[ ${ans,,} != n* ]]; then
    sudo pacman -S --needed base-devel
    tmp=$(mktemp -d)
    git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin"
    (cd "$tmp/yay-bin" && makepkg -si)
    rm -rf "$tmp"
    ok "yay instalado"
  else
    warn "Sin yay, aur-install no funcionará."
  fi
fi

# ---------- scripts ----------
mkdir -p "$BIN_DIR" "$APP_DIR"
install -Dm755 "$REPO_DIR/bin/pac-install" "$BIN_DIR/pac-install"
install -Dm755 "$REPO_DIR/bin/aur-install" "$BIN_DIR/aur-install"
ok "Scripts copiados a $BIN_DIR"
[[ :$PATH: == *":$BIN_DIR:"* ]] || warn "$BIN_DIR no está en tu PATH (los .desktop igual funcionan)."

# ---------- lanzadores ----------
write_desktop pac-install "Pacman Installer" \
  "Instala paquetes de core y extra con fzf + gum" "pacman;arch;install;paquetes;"
write_desktop aur-install "AUR Installer" \
  "Instala paquetes del AUR con yay, fzf + gum" "aur;yay;arch;install;paquetes;"
command -v update-desktop-database >/dev/null && update-desktop-database "$APP_DIR" 2>/dev/null || true
ok "Lanzadores .desktop creados en $APP_DIR"

# ---------- Hyprland ----------
if read -r target kind < <(hypr_target); then
  add_hypr_rule "$target" "$kind"
  if command -v hyprctl >/dev/null && [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
    hyprctl reload >/dev/null
    errs=$(hyprctl configerrors 2>/dev/null || true)
    [[ -z ${errs//[[:space:]]/} ]] && ok "Hyprland recargado sin errores" \
      || warn "Hyprland reporta errores de config:\n$errs"
  fi
else
  warn "No encontré config de Hyprland en $HYPR_DIR; me salto la regla de ventana."
fi

echo
ok "Listo. Busca \"Pacman Installer\" o \"AUR Installer\" en tu launcher."
