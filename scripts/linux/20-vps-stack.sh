#!/usr/bin/env bash
# Stack tipo VPS en el lab: Cockpit, fail2ban, updates, monitoring liviano, mosh
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

header "Linux: stack VPS (Cockpit + seguridad + monitor)"

[[ "$(detect_os)" == "linux" ]] || die "Solo en Linux."
need_root

ensure_state_dir
skip_if_done "linux-vps" && exit 0

PKG="$(detect_pkg_manager)"
TARGET_USER="${SUDO_USER:-${M1LAB_USER:-lab}}"

case "$PKG" in
  dnf)
    dnf -y install \
      cockpit cockpit-system cockpit-networkmanager cockpit-podman \
      fail2ban \
      mosh \
      glances htop \
      chrony \
      || dnf -y install cockpit fail2ban mosh htop chrony
    # unattended
    dnf -y install dnf-automatic 2>/dev/null || true
    ;;
  apt)
    export DEBIAN_FRONTEND=noninteractive
    apt-get install -y \
      cockpit cockpit-system cockpit-networkmanager \
      fail2ban mosh glances htop chrony unattended-upgrades
    ;;
  pacman)
    pacman -S --noconfirm cockpit fail2ban mosh htop chrony || true
    ;;
esac

systemctl enable --now cockpit.socket 2>/dev/null || systemctl enable --now cockpit 2>/dev/null || true
systemctl enable --now chronyd 2>/dev/null || systemctl enable --now chrony 2>/dev/null || true

# fail2ban básico para sshd
mkdir -p /etc/fail2ban/jail.d
cat >/etc/fail2ban/jail.d/m1lab-sshd.local <<'EOF'
[sshd]
enabled = true
port = ssh
maxretry = 5
bantime = 1h
findtime = 10m
EOF
systemctl enable --now fail2ban 2>/dev/null || true

# Updates automáticos (seguridad) — sin reinicios sorpresa agresivos
if [[ -f /etc/dnf/automatic.conf ]]; then
  backup_file /etc/dnf/automatic.conf
  sed -i 's/^upgrade_type = .*/upgrade_type = security/' /etc/dnf/automatic.conf || true
  sed -i 's/^apply_updates = .*/apply_updates = yes/' /etc/dnf/automatic.conf || true
  systemctl enable --now dnf-automatic.timer 2>/dev/null || true
elif command -v dpkg-reconfigure >/dev/null 2>&1; then
  echo 'Unattended-Upgrade::Automatic-Reboot "false";' >/etc/apt/apt.conf.d/99m1lab-unattended
  systemctl enable --now unattended-upgrades 2>/dev/null || true
fi

# Firewall: Cockpit 9090 solo si firewalld/ufw
if command -v firewall-cmd >/dev/null 2>&1; then
  firewall-cmd --permanent --add-service=cockpit || firewall-cmd --permanent --add-port=9090/tcp || true
  firewall-cmd --reload || true
elif command -v ufw >/dev/null 2>&1; then
  ufw allow 9090/tcp comment 'cockpit' || true
fi

# Motd tip
append_once /etc/motd "Cockpit UI: https://<ip>:9090  (mejor por Tailscale)"

ok "Cockpit + fail2ban + mosh + chrony listos"
info "Abre Cockpit solo por Tailscale: https://100.x.x.x:9090"
mark_done "linux-vps"
