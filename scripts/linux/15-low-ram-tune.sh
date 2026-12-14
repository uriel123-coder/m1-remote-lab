#!/usr/bin/env bash
# Ajustes agresivos de memoria para Mac M1 con 8 GB
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

header "Linux: tuneo low-RAM (8 GB)"

[[ "$(detect_os)" == "linux" ]] || die "Solo en Linux."
need_root

ensure_state_dir
skip_if_done "linux-lowram" && exit 0

# sysctl
mkdir -p /etc/sysctl.d
cp "$CONFIGS_DIR/sysctl-lowram.conf" /etc/sysctl.d/99-m1-remote-lab-lowram.conf
sysctl --system >/dev/null 2>&1 || sysctl -p /etc/sysctl.d/99-m1-remote-lab-lowram.conf || true
ok "sysctl low-RAM aplicado"

# zram (swap comprimido en RAM — ideal en 8 GB)
PKG="$(detect_pkg_manager)"
case "$PKG" in
  dnf)
    dnf -y install zram-generator 2>/dev/null || true
    mkdir -p /etc/systemd
    cat >/etc/systemd/zram-generator.conf <<'EOF'
[zram0]
# ~50% de la RAM como zram; en 8 GB ≈ 4 GB comprimidos
zram-size = ram / 2
compression-algorithm = zstd
swap-priority = 100
EOF
    systemctl daemon-reload
    systemctl start /dev/zram0 2>/dev/null || \
      systemctl start systemd-zram-setup@zram0 2>/dev/null || \
      warn "zram: reinicia para activarlo del todo"
    ;;
  apt)
    apt-get install -y zram-tools 2>/dev/null || true
    if [[ -f /etc/default/zramswap ]]; then
      backup_file /etc/default/zramswap
      sed -i 's/^#\?PERCENT=.*/PERCENT=50/' /etc/default/zramswap || true
      sed -i 's/^#\?ALGO=.*/ALGO=zstd/' /etc/default/zramswap || true
      systemctl enable --now zramswap 2>/dev/null || true
    fi
    ;;
esac

# Desactivar servicios pesados comunes si existen
for svc in \
  bluetooth cups cups-browsed ModemManager \
  packagekit packagekit-offline-update \
  gdm sddm lightdm \
  ; do
  if systemctl list-unit-files "${svc}.service" 2>/dev/null | grep -q "${svc}"; then
    systemctl disable --now "${svc}.service" 2>/dev/null && \
      info "Desactivado: $svc" || true
  fi
done

# journald limitado
mkdir -p /etc/systemd/journald.conf.d
cat >/etc/systemd/journald.conf.d/99-m1-remote-lab.conf <<'EOF'
[Journal]
SystemMaxUse=100M
RuntimeMaxUse=50M
MaxRetentionSec=7day
EOF
systemctl restart systemd-journald 2>/dev/null || true

# Motd tip
cat >/etc/motd <<'EOF'
m1-remote-lab — host low-RAM
  free -h          # ver memoria
  docker stats     # contenedores
  journalctl -p err -b
EOF

ok "Tuneo low-RAM listo"
mark_done "linux-lowram"
