#!/usr/bin/env bash
# Convierte el lab en “VPS shell”: sin prompts, sudo libre, acepta términos solo
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

header "Linux: VPS shell (auto-aceptar + sudo + no interactivo)"

[[ "$(detect_os)" == "linux" ]] || die "Solo en Linux."
need_root

ensure_state_dir
skip_if_done "linux-vps-shell" && exit 0

TARGET_USER="${SUDO_USER:-${M1LAB_USER:-lab}}"
id "$TARGET_USER" >/dev/null 2>&1 || die "Usuario $TARGET_USER no existe"

PKG="$(detect_pkg_manager)"

# Herramientas para automatizar diálogos
case "$PKG" in
  dnf)
    dnf -y install expect yes coreutils util-linux \
      python3-dnf wget curl 2>/dev/null || dnf -y install expect
    ;;
  apt)
    export DEBIAN_FRONTEND=noninteractive
    apt-get install -y expect bsdmainutils debconf-utils
    ;;
  pacman)
    pacman -S --noconfirm expect || true
    ;;
esac

# --- apt/dnf noninteractive ---
if [[ "$PKG" == "apt" ]]; then
  cp "$CONFIGS_DIR/apt-auto.conf" /etc/apt/apt.conf.d/99-m1lab-auto
  # Preseed típicos (timezone, keyboard, licencias genéricas)
  debconf-set-selections <<'EOF' || true
tzdata tzdata/Areas select Etc
tzdata tzdata/Zones/Etc select UTC
keyboard-configuration keyboard-configuration/layoutcode string us
keyboard-configuration keyboard-configuration/variant select 
console-setup console-setup/charmap47 select UTF-8
EOF
  # needrestart: reiniciar servicios sin preguntar
  if [[ -d /etc/needrestart ]]; then
    mkdir -p /etc/needrestart/conf.d
    cat >/etc/needrestart/conf.d/99-m1lab.conf <<'EOF'
$nrconf{restart} = 'a';
$nrconf{kernelhints} = 0;
EOF
  fi
fi

if [[ "$PKG" == "dnf" ]]; then
  # confirmar siempre
  if [[ -f /etc/dnf/dnf.conf ]] && ! grep -q '^assumeyes=' /etc/dnf/dnf.conf; then
    echo 'assumeyes=True' >>/etc/dnf/dnf.conf
  fi
fi

# --- entorno global para todos los logins ---
cp "$CONFIGS_DIR/noninteractive.env" /etc/profile.d/m1lab-noninteractive.sh
chmod 644 /etc/profile.d/m1lab-noninteractive.sh
# También para shells no-login
mkdir -p /etc/m1-remote-lab
cp "$CONFIGS_DIR/noninteractive.env" /etc/m1-remote-lab/noninteractive.env

# bashrc del usuario
USER_HOME="$(eval echo "~$TARGET_USER")"
append_once "$USER_HOME/.bashrc" '# m1-remote-lab noninteractive'
append_once "$USER_HOME/.bashrc" '[[ -f /etc/m1-remote-lab/noninteractive.env ]] && set -a && source /etc/m1-remote-lab/noninteractive.env && set +a'
chown "$TARGET_USER":"$TARGET_USER" "$USER_HOME/.bashrc"

# --- sudo NOPASSWD (lab personal = VPS) ---
SUDOERS_OUT="/etc/sudoers.d/m1lab-${TARGET_USER}"
sed "s/__USER__/${TARGET_USER}/g" "$CONFIGS_DIR/sudoers-lab.in" >"$SUDOERS_OUT"
chmod 440 "$SUDOERS_OUT"
if visudo -cf "$SUDOERS_OUT"; then
  ok "sudo NOPASSWD para $TARGET_USER (modo VPS)"
else
  rm -f "$SUDOERS_OUT"
  die "sudoers inválido — abortado"
fi

# --- autoanswer + m1lab en PATH ---
install -m 0755 "$REPO_ROOT/tools/m1lab-autoanswer" /usr/local/bin/m1lab-autoanswer
# Sync lib si existe el paso agent-clis
mkdir -p /usr/local/lib/m1-remote-lab
cp -a "$REPO_ROOT/catalog" "$REPO_ROOT/tools" "$REPO_ROOT/scripts" "$REPO_ROOT/configs" \
  /usr/local/lib/m1-remote-lab/ 2>/dev/null || true
[[ -f /usr/local/lib/m1-remote-lab/tools/m1lab ]] && \
  install -m 0755 /usr/local/lib/m1-remote-lab/tools/m1lab /usr/local/bin/m1lab
[[ -f /usr/local/lib/m1-remote-lab/tools/m1lab-insomnia ]] && \
  install -m 0755 /usr/local/lib/m1-remote-lab/tools/m1lab-insomnia /usr/local/bin/m1lab-insomnia
install -m 0755 /usr/local/lib/m1-remote-lab/tools/m1lab-autoanswer /usr/local/bin/m1lab-autoanswer 2>/dev/null || true

# Política: agentes pueden mover archivos del sistema vía sudo sin pedir
cat >/etc/m1-remote-lab/VPS-SHELL.txt <<EOF
m1-remote-lab VPS shell activo
Usuario: $TARGET_USER
- sudo sin password
- apt/dnf asume yes
- DEBIAN_FRONTEND=noninteractive
- m1lab run <cmd>  → auto-responde y/yes/aceptar
- m1lab yes <cmd>  → yes | cmd
EOF

ok "VPS shell listo: sin prompts, acepta términos, sudo libre para $TARGET_USER"
warn "Esto es para un lab personal abandonado. No lo uses en una máquina compartida."
mark_done "linux-vps-shell"
