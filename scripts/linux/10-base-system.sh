#!/usr/bin/env bash
# Actualiza el sistema base y paquetes mínimos en Asahi / Fedora / Debian ARM
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

header "Linux: sistema base mínimo"

[[ "$(detect_os)" == "linux" ]] || die "Este script solo corre en Linux (Asahi/Fedora/etc.)."
need_root

ensure_state_dir
skip_if_done "linux-base" && exit 0

PKG="$(detect_pkg_manager)"
info "Gestor de paquetes: $PKG"

case "$PKG" in
  dnf)
    dnf -y upgrade
    dnf -y install \
      curl wget git ca-certificates sudo openssh-server \
      NetworkManager hostname firewalld \
      htop tmux vim-minimal nano \
      python3 python3-pip \
      zram-generator \
      || dnf -y install curl wget git ca-certificates sudo openssh-server htop tmux nano python3
    ;;
  apt)
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -y
    apt-get upgrade -y
    apt-get install -y \
      curl wget git ca-certificates sudo openssh-server \
      network-manager ufw htop tmux vim-tiny nano \
      python3 python3-pip zram-tools
    ;;
  pacman)
    pacman -Syu --noconfirm
    pacman -S --noconfirm \
      curl wget git ca-certificates sudo openssh \
      networkmanager htop tmux vim nano python python-pip
    ;;
  *)
    die "Gestor de paquetes no soportado: $PKG"
    ;;
esac

# Hostname amigable
if [[ -n "${M1LAB_HOSTNAME:-}" ]]; then
  hostnamectl set-hostname "$M1LAB_HOSTNAME" 2>/dev/null \
    || echo "$M1LAB_HOSTNAME" >/etc/hostname
  ok "Hostname: $M1LAB_HOSTNAME"
fi

ok "Sistema base actualizado"
mark_done "linux-base"
