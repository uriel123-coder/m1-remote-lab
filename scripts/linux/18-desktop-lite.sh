#!/usr/bin/env bash
# Instala un escritorio CON pantalla pero low-RAM (para admin ocasional / VNC)
# Default: XFCE (clásico, mantenido). Alternativas: lxqt | sway
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

header "Linux: escritorio liviano (con pantalla, poca RAM)"

[[ "$(detect_os)" == "linux" ]] || die "Solo en Linux."
need_root

ensure_state_dir
skip_if_done "linux-desktop" && exit 0

# xfce | lxqt | sway
DE_CHOICE="${M1LAB_DESKTOP:-xfce}"
PKG="$(detect_pkg_manager)"

cat <<EOF
Opciones de escritorio (idle aproximado en Fedora spins modernos):

  xfce   ~600–1400 MiB  ← RECOMENDADO: fácil, mantenido, con panel
  lxqt   ~600–1400 MiB  similar a XFCE, Qt
  sway   ~500–900 MiB   Wayland tiling WM (más ligero, más curva de aprendizaje)

Elección: $DE_CHOICE  (cambia con M1LAB_DESKTOP=xfce|lxqt|sway)

En 8 GB: usa el desktop solo cuando estés frente a la Mac.
Para agentes/SSH el resto del tiempo, cierra sesión gráfica o usa insomnia + headless.
EOF

confirm "¿Instalar escritorio '$DE_CHOICE'?" || die "Abortado."

install_xfce() {
  case "$PKG" in
    dnf)
      dnf -y groupinstall "Xfce Desktop" || dnf -y install \
        @xfce-desktop-environment || dnf -y install \
        xfce4-session xfce4-panel xfce4-terminal thunar \
        xfce4-settings xfce4-appfinder network-manager-applet \
        lightdm lightdm-gtk
      ;;
    apt)
      export DEBIAN_FRONTEND=noninteractive
      apt-get install -y xfce4 xfce4-goodies lightdm lightdm-gtk-greeter
      ;;
    pacman)
      pacman -S --noconfirm xfce4 xfce4-goodies lightdm lightdm-gtk-greeter
      ;;
  esac
  systemctl enable lightdm 2>/dev/null || systemctl enable gdm 2>/dev/null || true
}

install_lxqt() {
  case "$PKG" in
    dnf)  dnf -y groupinstall "LXQt Desktop" || dnf -y install @lxqt-desktop-environment || dnf -y install lxqt sddm ;;
    apt)  export DEBIAN_FRONTEND=noninteractive; apt-get install -y lxqt sddm ;;
    pacman) pacman -S --noconfirm lxqt sddm ;;
  esac
  systemctl enable sddm 2>/dev/null || true
}

install_sway() {
  case "$PKG" in
    dnf)  dnf -y install sway waybar foot wofi grim slurp wl-clipboard ;;
    apt)  export DEBIAN_FRONTEND=noninteractive; apt-get install -y sway waybar foot wofi grim slurp wl-clipboard ;;
    pacman) pacman -S --noconfirm sway waybar foot wofi grim slurp wl-clipboard ;;
  esac
  # Sin display manager pesado: arranque desde TTY con `sway`
  TARGET_USER="${SUDO_USER:-${M1LAB_USER:-lab}}"
  if id "$TARGET_USER" >/dev/null 2>&1; then
    info "Sway: en TTY1 escribe 'sway' o configura greetd si quieres DM liviano"
  fi
}

case "$DE_CHOICE" in
  xfce) install_xfce ;;
  lxqt) install_lxqt ;;
  sway) install_sway ;;
  *) die "Desktop desconocido: $DE_CHOICE" ;;
esac

# Firefox es pesado; opcionalmente instalar browser liviano
if [[ "${M1LAB_LIGHT_BROWSER:-1}" == "1" ]]; then
  case "$PKG" in
    dnf)  dnf -y install firefox 2>/dev/null || dnf -y install chromium 2>/dev/null || true ;;
    apt)  apt-get install -y firefox 2>/dev/null || apt-get install -y chromium-browser 2>/dev/null || true ;;
    pacman) pacman -S --noconfirm firefox 2>/dev/null || true ;;
  esac
fi

echo "$DE_CHOICE" >"$STATE_DIR/desktop"
ok "Escritorio $DE_CHOICE instalado"
info "Tip: para servidor 24/7 prefiere multi-user.target sin GUI idle:"
info "  sudo systemctl set-default multi-user.target   # solo consola"
info "  sudo systemctl set-default graphical.target    # con pantalla"
mark_done "linux-desktop"
