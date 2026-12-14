#!/usr/bin/env bash
# Instala y endurece OpenSSH para Cursor / Claude Code / Codex / cualquier cliente SSH
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

header "Linux: servidor SSH endurecido"

[[ "$(detect_os)" == "linux" ]] || die "Solo en Linux."
need_root

ensure_state_dir
skip_if_done "linux-ssh" && exit 0

PKG="$(detect_pkg_manager)"
case "$PKG" in
  dnf)    dnf -y install openssh-server openssh-clients ;;
  apt)    export DEBIAN_FRONTEND=noninteractive; apt-get install -y openssh-server openssh-client ;;
  pacman) pacman -S --noconfirm openssh ;;
esac

systemctl enable --now sshd 2>/dev/null || systemctl enable --now ssh

SSHD_DIR="/etc/ssh/sshd_config.d"
mkdir -p "$SSHD_DIR"
backup_file /etc/ssh/sshd_config

SNIPPET="$SSHD_DIR/99-m1-remote-lab.conf"
cp "$CONFIGS_DIR/sshd_config.snippet" "$SNIPPET"
ok "Config SSH aplicada: $SNIPPET"

# Usuario de trabajo (no root)
TARGET_USER="${SUDO_USER:-${M1LAB_USER:-}}"
if [[ -z "$TARGET_USER" || "$TARGET_USER" == "root" ]]; then
  # Crear usuario lab si no hay SUDO_USER
  TARGET_USER="${M1LAB_USER:-lab}"
  if ! id "$TARGET_USER" >/dev/null 2>&1; then
    useradd -m -s /bin/bash "$TARGET_USER"
    usermod -aG wheel "$TARGET_USER" 2>/dev/null || usermod -aG sudo "$TARGET_USER" 2>/dev/null || true
    ok "Usuario creado: $TARGET_USER (agrégalo a sudoers/wheel)"
    warn "Define contraseña: passwd $TARGET_USER"
  fi
fi

USER_HOME="$(eval echo "~$TARGET_USER")"
mkdir -p "$USER_HOME/.ssh"
chmod 700 "$USER_HOME/.ssh"
touch "$USER_HOME/.ssh/authorized_keys"
chmod 600 "$USER_HOME/.ssh/authorized_keys"
chown -R "$TARGET_USER:$TARGET_USER" "$USER_HOME/.ssh"

if [[ -n "${SSH_PUBLIC_KEY:-}" ]]; then
  if ! grep -Fqx "$SSH_PUBLIC_KEY" "$USER_HOME/.ssh/authorized_keys"; then
    echo "$SSH_PUBLIC_KEY" >>"$USER_HOME/.ssh/authorized_keys"
  fi
  ok "Llave pública instalada para $TARGET_USER"
else
  warn "SSH_PUBLIC_KEY no definida. Sin llave, solo podrás entrar con contraseña (si PasswordAuthentication está on)."
  info "Ejemplo: sudo SSH_PUBLIC_KEY=\"\$(cat /ruta/a/tu.pub)\" $0"
fi

# Validar config
if sshd -t; then
  ok "sshd_config válida"
else
  die "sshd_config inválida — revisa $SNIPPET"
fi

systemctl reload sshd 2>/dev/null || systemctl reload ssh 2>/dev/null || systemctl restart sshd || systemctl restart ssh

# Firewall
if command -v firewall-cmd >/dev/null 2>&1; then
  firewall-cmd --permanent --add-service=ssh || true
  firewall-cmd --reload || true
elif command -v ufw >/dev/null 2>&1; then
  ufw allow OpenSSH || ufw allow 22/tcp || true
  ufw --force enable || true
fi

ok "SSH escuchando. Usuario: $TARGET_USER"
mark_done "linux-ssh"
echo "$TARGET_USER" >"$STATE_DIR/ssh_user"
