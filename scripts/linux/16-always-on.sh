#!/usr/bin/env bash
# Evita sleep/suspend/hibernate para que el lab quede siempre prendido
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

header "Linux: always-on (sin sleep)"

[[ "$(detect_os)" == "linux" ]] || die "Solo en Linux."
need_root

ensure_state_dir
skip_if_done "linux-always-on" && exit 0

# systemd logind: no suspender por idle / lid
mkdir -p /etc/systemd/logind.conf.d
cat >/etc/systemd/logind.conf.d/99-m1-remote-lab-nosleep.conf <<'EOF'
[Login]
HandleLidSwitch=ignore
HandleLidSwitchExternalPower=ignore
HandleLidSwitchDocked=ignore
HandleSuspendKey=ignore
HandleHibernateKey=ignore
IdleAction=ignore
EOF

systemctl restart systemd-logind 2>/dev/null || true

# Enmascarar targets de sleep
for t in sleep.target suspend.target hibernate.target hybrid-sleep.target; do
  systemctl mask "$t" 2>/dev/null || true
done
ok "Sleep/suspend enmascarados"

# Si hay backlight / panel: apagar pantalla pero no dormir CPU
if command -v setterm >/dev/null 2>&1; then
  setterm -blank 5 -powerdown 10 2>/dev/null || true
fi

# Recordatorio físico
cat <<'EOF'

IMPORTANTE (hardware):
  • Deja la Mac M1 siempre enchufada a corriente
  • Cierra la tapa solo si ignoras lid-switch (ya configurado) —
    o déjala abierta con brillo bajo
  • En routers: reserva IP DHCP o usa Tailscale (recomendado)
  • Si se va la luz: considera un UPS barato

EOF

# Servicio simple que registra uptime cada hora (útil para ver si se apagó)
cat >/etc/systemd/system/m1lab-heartbeat.service <<'EOF'
[Unit]
Description=m1-remote-lab heartbeat
After=network-online.target

[Service]
Type=oneshot
ExecStart=/bin/bash -c 'echo "$(date -Is) up=$(uptime -p) mem=$(free -m | awk "/Mem:/ {print \$3\"/\"\$2\"MiB\"}")" >> /var/log/m1lab-heartbeat.log'
EOF

cat >/etc/systemd/system/m1lab-heartbeat.timer <<'EOF'
[Unit]
Description=m1-remote-lab heartbeat every hour

[Timer]
OnBootSec=2min
OnUnitActiveSec=1h
Persistent=true

[Install]
WantedBy=timers.target
EOF

systemctl daemon-reload
systemctl enable --now m1lab-heartbeat.timer
ok "Heartbeat horario en /var/log/m1lab-heartbeat.log"

mark_done "linux-always-on"
