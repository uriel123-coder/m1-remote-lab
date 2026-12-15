#!/usr/bin/env bash
# Al terminar el install en la Mac M1 (VPS), imprime UN bloque listo para
# copiar y pegar en TU OTRA Mac.
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

USER_GUESS="${SUDO_USER:-$(whoami)}"
if [[ "$USER_GUESS" == "root" && -f "${M1LAB_STATE_DIR:-$HOME/.m1-remote-lab}/ssh_user" ]]; then
  USER_GUESS="$(cat "${M1LAB_STATE_DIR:-$HOME/.m1-remote-lab}/ssh_user")"
fi
if [[ "$USER_GUESS" == "root" && -f /root/.m1-remote-lab/ssh_user ]]; then
  USER_GUESS="$(cat /root/.m1-remote-lab/ssh_user)"
fi

LAN_IP="$(hostname -I 2>/dev/null | awk '{print $1}' || true)"
if [[ -z "$LAN_IP" ]]; then
  # macOS no tiene hostname -I
  LAN_IP="$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || true)"
fi
if [[ -z "$LAN_IP" ]]; then
  LAN_IP="$(ifconfig 2>/dev/null | awk '/inet / && $2 != "127.0.0.1" {print $2; exit}' || true)"
fi
TS_IP="$(tailscale ip -4 2>/dev/null || true)"
HOST="$(hostname 2>/dev/null || echo m1lab)"
BEST="${TS_IP:-${LAN_IP:-IP_AQUI}}"

# Guardar para m1lab connect
ensure_state_dir
{
  echo "hostname=$HOST"
  echo "user=$USER_GUESS"
  echo "tailscale=${TS_IP:-}"
  echo "lan=${LAN_IP:-}"
  echo "best=$BEST"
} >"${M1LAB_STATE_DIR:-$HOME/.m1-remote-lab}/connection.env" 2>/dev/null || true
if [[ "${EUID:-$(id -u)}" -eq 0 ]]; then
  mkdir -p /etc/m1-remote-lab
  {
    echo "hostname=$HOST"
    echo "user=$USER_GUESS"
    echo "tailscale=${TS_IP:-}"
    echo "lan=${LAN_IP:-}"
    echo "best=$BEST"
  } >/etc/m1-remote-lab/connection.env
fi

cat <<EOF

╔══════════════════════════════════════════════════════════╗
║  ESTA Mac YA ES EL VPS / lab remoto (servidor)           ║
║  Hostname: ${HOST}
║  Usuario:  ${USER_GUESS}
║  IP LAN:   ${LAN_IP:-?}
║  Tailscale:${TS_IP:- (abre Tailscale / sudo tailscale up --ssh)}
╚══════════════════════════════════════════════════════════╝

NO instales nada más aquí cada día. Déjala enchufada.

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
COPIA TODO EL BLOQUE DE ABAJO → pégalo en TU OTRA Mac
(la que usas tú, NO esta M1)
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

# 1) Tailscale en esta Mac de trabajo (misma cuenta que el lab):
#    https://tailscale.com/download/mac
#
# 2) Pega esto en Terminal:

curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/cliente-bootstrap.sh | M1LAB_HOST=${BEST} M1LAB_USER=${USER_GUESS} bash

ssh m1-lab

# 3) Cursor → Remote-SSH → Connect to Host → m1-lab

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Datos para cualquier app SSH (Termius, Warp, etc.):
  Host = ${BEST}
  User = ${USER_GUESS}
  Port = 22
  Auth = llave ~/.ssh/id_ed25519
  Cockpit = https://${BEST}:9090
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

EOF

# En macOS no existe Cockpit ni `tailscale up --ssh` igual que en Linux
if [[ "$(detect_os)" == "macos" ]]; then
  warn "macOS: abre la app Tailscale → Log in. Activa Compartir → Inicio de sesión remoto."
fi

if [[ -z "$TS_IP" ]]; then
  warn "Aún no hay IP Tailscale. En ESTA Mac M1 corre: sudo tailscale up --ssh"
  warn "Luego: m1lab connect   (para regenerar el bloque con la IP 100.x)"
fi
