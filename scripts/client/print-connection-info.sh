#!/usr/bin/env bash
# Imprime un resumen de conexión. Corre en el LAB (Linux) o donde haya Tailscale.
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

header "Info de conexión — m1-remote-lab"

USER_GUESS="${SUDO_USER:-$(whoami)}"
if [[ "$USER_GUESS" == "root" && -f "${M1LAB_STATE_DIR:-$HOME/.m1-remote-lab}/ssh_user" ]]; then
  USER_GUESS="$(cat "${M1LAB_STATE_DIR:-$HOME/.m1-remote-lab}/ssh_user")"
fi

LAN_IP="$(hostname -I 2>/dev/null | awk '{print $1}' || true)"
TS_IP="$(tailscale ip -4 2>/dev/null || true)"
HOST="$(hostname 2>/dev/null || echo m1-lab)"

info "Hostname: $HOST"
info "Usuario:  $USER_GUESS"
[[ -n "$LAN_IP" ]] && ok "LAN:       ssh ${USER_GUESS}@${LAN_IP}"
[[ -n "$TS_IP" ]]  && ok "Tailscale: ssh ${USER_GUESS}@${TS_IP}"

if [[ -z "$LAN_IP" && -z "$TS_IP" ]]; then
  warn "No se detectó IP. ¿Hay red?"
fi

cat <<EOF

Cursor Remote-SSH — pega en ~/.ssh/config:

Host m1-lab
  HostName ${TS_IP:-${LAN_IP:-IP_AQUI}}
  User ${USER_GUESS}
  IdentityFile ~/.ssh/id_ed25519
  IdentitiesOnly yes
  ServerAliveInterval 30
  ForwardAgent yes

EOF
