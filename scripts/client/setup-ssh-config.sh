#!/usr/bin/env bash
# Corre ESTO EN TU PC (no en la Mac M1) para dejar listo ~/.ssh/config
set -euo pipefail
# shellcheck source=../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/common.sh"

header "Cliente: configurar SSH para el lab M1"

HOST_ALIAS="${M1LAB_ALIAS:-m1-lab}"
HOST_NAME="${M1LAB_HOST:-}"
REMOTE_USER="${M1LAB_USER:-}"
IDENTITY="${M1LAB_IDENTITY:-$HOME/.ssh/id_ed25519}"

if [[ -z "$HOST_NAME" ]]; then
  read -r -p "IP o hostname del lab (Tailscale 100.x o LAN): " HOST_NAME
fi
if [[ -z "$REMOTE_USER" ]]; then
  read -r -p "Usuario remoto en la Mac/Linux: " REMOTE_USER
fi

[[ -n "$HOST_NAME" && -n "$REMOTE_USER" ]] || die "Faltan host o usuario"

mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"
touch "$HOME/.ssh/config"
chmod 600 "$HOME/.ssh/config"

# Quitar bloque viejo del mismo Host
if grep -q "^Host ${HOST_ALIAS}\$" "$HOME/.ssh/config" 2>/dev/null; then
  backup_file "$HOME/.ssh/config"
  # Filtra el bloque Host alias ... hasta el próximo Host o EOF
  awk -v h="$HOST_ALIAS" '
    BEGIN{skip=0}
    /^Host / {
      if ($2 == h) { skip=1; next }
      else { skip=0 }
    }
    skip==0 { print }
  ' "$HOME/.ssh/config" >"$HOME/.ssh/config.tmp"
  mv "$HOME/.ssh/config.tmp" "$HOME/.ssh/config"
fi

cat >>"$HOME/.ssh/config" <<EOF

Host ${HOST_ALIAS}
  HostName ${HOST_NAME}
  User ${REMOTE_USER}
  IdentityFile ${IDENTITY}
  IdentitiesOnly yes
  ServerAliveInterval 30
  ServerAliveCountMax 6
  # Útil para Cursor / VS Code Remote SSH
  ForwardAgent yes
EOF

ok "Bloque agregado a ~/.ssh/config (Host ${HOST_ALIAS})"

if [[ ! -f "$IDENTITY" && ! -f "${IDENTITY}.pub" ]]; then
  warn "No existe $IDENTITY — generando ed25519…"
  ssh-keygen -t ed25519 -f "$IDENTITY" -N "" -C "m1-remote-lab@$(hostname)"
fi

info "Copia tu llave pública al lab (si aún no):"
echo "  ssh-copy-id -i ${IDENTITY}.pub ${REMOTE_USER}@${HOST_NAME}"
echo "  # o: SSH_PUBLIC_KEY=\"\$(cat ${IDENTITY}.pub)\" en el script del servidor"
echo
info "Prueba:  ssh ${HOST_ALIAS}"
info "Cursor: Remote-SSH → Connect to Host → ${HOST_ALIAS}"
