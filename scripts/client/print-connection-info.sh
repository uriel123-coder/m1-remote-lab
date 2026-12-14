#!/usr/bin/env bash
# Imprime la “tarjeta de conexión” para TODAS las apps.
# Corre en el LAB (después del install). Los scripts ya terminaron;
# esto solo te dice cómo ENTRAR desde tu PC.
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

header "Después del install — la Mac YA es el servidor"

info "Los scripts de instalación ya no hacen falta cada día."
info "La Mac queda prendida (sshd + Tailscale + insomnia) esperando que ENTRES."

USER_GUESS="${SUDO_USER:-$(whoami)}"
if [[ "$USER_GUESS" == "root" && -f "${M1LAB_STATE_DIR:-$HOME/.m1-remote-lab}/ssh_user" ]]; then
  USER_GUESS="$(cat "${M1LAB_STATE_DIR:-$HOME/.m1-remote-lab}/ssh_user")"
fi
# También /root state when install ran as root
if [[ "$USER_GUESS" == "root" && -f /root/.m1-remote-lab/ssh_user ]]; then
  USER_GUESS="$(cat /root/.m1-remote-lab/ssh_user)"
fi

LAN_IP="$(hostname -I 2>/dev/null | awk '{print $1}' || true)"
TS_IP="$(tailscale ip -4 2>/dev/null || true)"
HOST="$(hostname 2>/dev/null || echo m1-lab)"
BEST="${TS_IP:-${LAN_IP:-IP_AQUI}}"

echo
ok "Hostname: $HOST"
ok "Usuario:  $USER_GUESS"
[[ -n "$LAN_IP" ]] && ok "IP LAN:      $LAN_IP"
[[ -n "$TS_IP" ]]  && ok "IP Tailscale: $TS_IP  ← usa esta en las apps"
[[ -z "$TS_IP" ]]  && warn "Sin Tailscale aún: en la Mac corre 'sudo tailscale up --ssh'"

cat <<EOF

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
1) En TU PC — instala Tailscale (misma cuenta) y SSH config
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  # App: https://tailscale.com/download
  M1LAB_HOST=${BEST} M1LAB_USER=${USER_GUESS} ./scripts/client/setup-ssh-config.sh
  ssh m1-lab

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
2) Pegar en cualquier app SSH
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  Host / IP : ${BEST}
  Usuario   : ${USER_GUESS}
  Puerto    : 22
  Auth      : llave ~/.ssh/id_ed25519  (o la que usaste)

  Apps típicas:
    • Cursor          → Remote-SSH → m1-lab
    • Termius         → New Host → IP + user + llave
    • Warp / Prompt   → SSH m1-lab
    • VS Code         → Remote-SSH → m1-lab
    • Claude / Codex  → ssh m1-lab  luego claude|codex
    • FileZilla/SFTP  → mismo host/user/llave
    • Cockpit web     → https://${BEST}:9090
    • Portainer       → ssh -L 9443:127.0.0.1:9443 m1-lab
                        luego https://127.0.0.1:9443

~/.ssh/config (si lo quieres a mano):

Host m1-lab
  HostName ${BEST}
  User ${USER_GUESS}
  IdentityFile ~/.ssh/id_ed25519
  IdentitiesOnly yes
  ServerAliveInterval 30
  ForwardAgent yes

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Guía completa: docs/CONECTAR.md
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
EOF
