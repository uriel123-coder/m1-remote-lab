#!/usr/bin/env bash
# Verifica que el lab remoto esté listo para Cursor / Claude / Codex
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

header "Verificación del lab"

print_platform_report

PASS=0
FAIL=0
check() {
  local name="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    ok "$name"
    PASS=$((PASS + 1))
    return 0
  else
    err "$name"
    FAIL=$((FAIL + 1))
    return 1
  fi
}

echo
header "Checks"

if systemctl is-active sshd >/dev/null 2>&1; then
  check "sshd activo" true
elif systemctl is-active ssh >/dev/null 2>&1; then
  check "ssh activo" true
else
  check "sshd/ssh activo" false
fi

if systemctl is-enabled sshd >/dev/null 2>&1; then
  check "sshd enabled" true
elif systemctl is-enabled ssh >/dev/null 2>&1; then
  check "ssh enabled" true
else
  check "sshd/ssh enabled" false
fi

check "puerto 22 escuchando" bash -c 'ss -ltn 2>/dev/null | grep -q ":22 "'
check "git instalado" command -v git
check "python3 instalado" command -v python3

if command -v docker >/dev/null 2>&1; then
  check "docker instalado" true
  check "docker daemon" docker info
else
  warn "Docker no instalado (opcional si no lo pediste)"
fi

if command -v tailscale >/dev/null 2>&1; then
  check "tailscale instalado" true
  if tailscale status >/dev/null 2>&1; then
    ok "tailscale conectado — IP: $(tailscale ip -4 2>/dev/null || echo '?')"
    PASS=$((PASS + 1))
  else
    warn "tailscale instalado pero no autenticado (sudo tailscale up --ssh)"
  fi
else
  warn "Tailscale no instalado — solo tendrás IP LAN"
fi

if systemctl is-enabled sleep.target 2>&1 | grep -qi masked; then
  ok "sleep.target masked"
  PASS=$((PASS + 1))
else
  warn "sleep.target no masked (puede dormir) — corre: ./install.sh --step always-on"
fi

echo
header "Cómo conectarte"

USER_GUESS="${SUDO_USER:-$(whoami)}"
LAN_IP="$(hostname -I 2>/dev/null | awk '{print $1}' || true)"
TS_IP="$(tailscale ip -4 2>/dev/null || true)"

info "Usuario: $USER_GUESS"
[[ -n "$LAN_IP" ]] && info "IP LAN:  $LAN_IP  →  ssh ${USER_GUESS}@${LAN_IP}"
[[ -n "$TS_IP" ]]  && info "IP Tail: $TS_IP  →  ssh ${USER_GUESS}@${TS_IP}"

cat <<EOF

Cursor:
  Settings → Remote SSH → Add New Host
  Host m1-lab
    HostName ${TS_IP:-${LAN_IP:-IP}}
    User ${USER_GUESS}
    IdentityFile ~/.ssh/id_ed25519

Claude Code / Codex / cualquier CLI:
  ssh ${USER_GUESS}@${TS_IP:-${LAN_IP:-IP}}
  # o trabaja ya dentro de la sesión remota de Cursor

EOF

echo
info "Resultado: $PASS OK, $FAIL fallos"
[[ "$FAIL" -eq 0 ]] || exit 1
