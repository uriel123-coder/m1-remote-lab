#!/usr/bin/env bash
# Instala m1lab-insomnia (keep-awake tapa cerrada) + opcionalmente lid-awake refs
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

header "Linux: insomnia (tapa cerrada, sin suspender)"

[[ "$(detect_os)" == "linux" ]] || die "Solo en Linux."

ensure_state_dir
skip_if_done "linux-insomnia" && exit 0

TARGET_USER="${SUDO_USER:-${M1LAB_USER:-$(logname 2>/dev/null || echo lab)}}"
need_cmd install

# Dependencias ligeras
if [[ "${EUID:-$(id -u)}" -eq 0 ]]; then
  PKG="$(detect_pkg_manager)"
  case "$PKG" in
    dnf)  dnf -y install iw wireless-tools 2>/dev/null || dnf -y install iw || true ;;
    apt)  export DEBIAN_FRONTEND=noninteractive; apt-get install -y iw wireless-tools 2>/dev/null || apt-get install -y iw || true ;;
    pacman) pacman -S --noconfirm iw || true ;;
  esac
  install -m 0755 "$REPO_ROOT/tools/m1lab-insomnia" /usr/local/bin/m1lab-insomnia
  ok "Instalado: /usr/local/bin/m1lab-insomnia"
else
  mkdir -p "$HOME/.local/bin"
  install -m 0755 "$REPO_ROOT/tools/m1lab-insomnia" "$HOME/.local/bin/m1lab-insomnia"
  append_once "$HOME/.bashrc" 'export PATH="$HOME/.local/bin:$PATH"'
  ok "Instalado: ~/.local/bin/m1lab-insomnia"
fi

# Política sudoers mínima para backlight + wifi powersave sin password (lab)
if [[ "${EUID:-$(id -u)}" -eq 0 ]] && id "$TARGET_USER" >/dev/null 2>&1; then
  cat >"/etc/sudoers.d/m1lab-insomnia" <<EOF
# m1-remote-lab — insomnia helpers (backlight + wifi powersave)
Defaults:$TARGET_USER !requiretty
$TARGET_USER ALL=(root) NOPASSWD: /usr/sbin/iw, /usr/bin/iw, /usr/bin/tee
EOF
  chmod 440 /etc/sudoers.d/m1lab-insomnia
  ok "sudoers insomnia para $TARGET_USER"
fi

# Activar por defecto en labs always-on
if [[ "${M1LAB_INSOMNIA_ON:-1}" == "1" ]]; then
  if [[ "${EUID:-$(id -u)}" -eq 0 ]] && id "$TARGET_USER" >/dev/null 2>&1; then
    sudo -u "$TARGET_USER" XDG_RUNTIME_DIR="/run/user/$(id -u "$TARGET_USER")" \
      m1lab-insomnia on forever 2>/dev/null || \
      warn "Activa manualmente: m1lab-insomnia on"
    loginctl enable-linger "$TARGET_USER" 2>/dev/null || true
  else
    m1lab-insomnia on forever 2>/dev/null || \
      "$HOME/.local/bin/m1lab-insomnia" on forever 2>/dev/null || \
      warn "Corre: m1lab-insomnia on"
  fi
fi

cat <<'EOF'

Comandos:
  m1lab-insomnia on          # forever
  m1lab-insomnia on 8h       # temporal
  m1lab-insomnia off
  m1lab-insomnia status

Alternativas externas (catálogo docs/CATALOGO.md):
  • ChaseC-130/amphetamine — UI + apaga panel (Hyprland/wlopm)
  • austinginder/lid-awake — on/off simple macOS+Linux
  • keep-awake-gnome — extensión GNOME con inhibitor

En Asahi M1: NO uses TLP ni auto-cpufreq (el driver apple-cpufreq ya gestiona CPU).

EOF

mark_done "linux-insomnia"
