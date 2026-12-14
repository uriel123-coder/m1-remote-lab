#!/usr/bin/env bash
# Corre ESTO EN TU OTRA MAC (o PC) — no en el lab.
# Configura ~/.ssh/config para entrar al m1lab por Tailscale/SSH.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

echo ""
echo "=== m1lab — setup del CLIENTE (tu Mac de trabajo) ==="
echo ""
echo "1) Instala Tailscale si no lo tienes: https://tailscale.com/download/mac"
echo "2) Misma cuenta que en la Mac lab."
echo "3) En Tailscale admin copia la IP 100.x.x.x del lab."
echo ""

if [[ -z "${M1LAB_HOST:-}" ]]; then
  read -r -p "IP Tailscale del lab (100.x.x.x): " M1LAB_HOST
fi
if [[ -z "${M1LAB_USER:-}" ]]; then
  read -r -p "Usuario en el lab [lab]: " M1LAB_USER
  M1LAB_USER="${M1LAB_USER:-lab}"
fi

export M1LAB_HOST M1LAB_USER
export M1LAB_ALIAS="${M1LAB_ALIAS:-m1-lab}"
export M1LAB_IDENTITY="${M1LAB_IDENTITY:-$HOME/.ssh/id_ed25519}"

chmod +x scripts/client/setup-ssh-config.sh
./scripts/client/setup-ssh-config.sh

echo ""
echo "Listo. Prueba:"
echo "  ssh m1-lab"
echo ""
echo "Cursor: Remote-SSH → Connect to Host → m1-lab"
echo "Termius: Host=$M1LAB_HOST User=$M1LAB_USER llave=$M1LAB_IDENTITY"
echo ""

if ssh -o BatchMode=yes -o ConnectTimeout=5 m1-lab 'echo OK-desde-lab; hostname; m1lab connect 2>/dev/null | head -20 || true'; then
  echo ""
  echo "✓ Conexión SSH funcionando."
else
  echo ""
  echo "! Aún no conecta. Revisa:"
  echo "  - Tailscale encendido en ambas Macs"
  echo "  - Que tu llave pública esté en el lab (authorized_keys)"
  echo "  - ssh -v m1-lab"
fi
