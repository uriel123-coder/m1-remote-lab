#!/usr/bin/env bash
# Cliente — UN solo pegado en TU OTRA Mac / PC
#   curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/cliente-bootstrap.sh | bash
set -euo pipefail

REPO_URL="${M1LAB_REPO_URL:-https://github.com/uriel123-coder/m1-remote-lab.git}"
INSTALL_DIR="${M1LAB_DIR:-$HOME/m1-remote-lab}"

echo ""
echo "=== m1lab cliente (tu Mac de trabajo) ==="
echo "Necesitas Tailscale instalado y logueado (misma cuenta que el lab)."
echo "  https://tailscale.com/download"
echo ""

if [[ -z "${M1LAB_HOST:-}" ]]; then
  if [[ -t 0 ]]; then
    read -r -p "IP Tailscale del lab (100.x.x.x): " M1LAB_HOST
  else
    echo "Pasa la IP así:"
    echo "  curl -fsSL …/cliente-bootstrap.sh | M1LAB_HOST=100.x.x.x M1LAB_USER=lab bash"
    exit 1
  fi
fi
export M1LAB_HOST
export M1LAB_USER="${M1LAB_USER:-lab}"
export M1LAB_ALIAS="${M1LAB_ALIAS:-m1-lab}"

if [[ ! -f "$HOME/.ssh/id_ed25519" && ! -f "$HOME/.ssh/id_rsa" ]]; then
  mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"
  ssh-keygen -t ed25519 -f "$HOME/.ssh/id_ed25519" -N "" -C "m1lab-cliente@$(hostname)"
  echo "Llave creada. Si el lab aún no la tiene, en el lab corre:"
  echo "  echo '$(cat "$HOME/.ssh/id_ed25519.pub")' >> ~/.ssh/authorized_keys"
fi

if [[ -f "$INSTALL_DIR/cliente.sh" ]]; then
  git -C "$INSTALL_DIR" pull --ff-only 2>/dev/null || true
else
  rm -rf "$INSTALL_DIR"
  git clone --depth 1 "$REPO_URL" "$INSTALL_DIR"
fi
cd "$INSTALL_DIR"
chmod +x cliente.sh scripts/client/*.sh
./cliente.sh
