#!/usr/bin/env bash
# m1lab — UN solo comando. Pégalo en la terminal y listo.
#   curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/bootstrap.sh | bash
#
# - En macOS: prepara e inicia Asahi (habrá un reboot).
# - Tras el reboot (ya en Linux): corre el MISMO comando otra vez → instala TODO el lab.
# - En Linux (si ya tienes Asahi): instala TODO de una vez.
set -euo pipefail

export YES=1
export FORCE="${FORCE:-0}"
export CI=true
export DEBIAN_FRONTEND=noninteractive
export NONINTERACTIVE=1

REPO_URL="${M1LAB_REPO_URL:-https://github.com/uriel123-coder/m1-remote-lab.git}"
INSTALL_DIR="${M1LAB_DIR:-$HOME/m1-remote-lab}"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo " m1lab — instalación automática"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# --- obtener el repo ---
if [[ -f "$INSTALL_DIR/install.sh" ]]; then
  echo "→ Repo ya en $INSTALL_DIR (actualizando)…"
  git -C "$INSTALL_DIR" pull --ff-only 2>/dev/null || true
else
  echo "→ Clonando $REPO_URL …"
  rm -rf "$INSTALL_DIR"
  git clone --depth 1 "$REPO_URL" "$INSTALL_DIR"
fi
cd "$INSTALL_DIR"
chmod +x install.sh bootstrap.sh cliente.sh tools/* scripts/**/*.sh 2>/dev/null || \
  find . -name '*.sh' -exec chmod +x {} \;
chmod +x tools/m1lab tools/m1lab-insomnia tools/m1lab-autoanswer 2>/dev/null || true

# --- llave SSH pública (para el lab) ---
pick_pubkey() {
  local f
  for f in "$HOME/.ssh/id_ed25519.pub" "$HOME/.ssh/id_rsa.pub" "$HOME/.ssh/id_ecdsa.pub"; do
    if [[ -f "$f" ]]; then
      cat "$f"
      return 0
    fi
  done
  echo "→ No hay llave SSH; generando ed25519…" >&2
  mkdir -p "$HOME/.ssh"
  chmod 700 "$HOME/.ssh"
  ssh-keygen -t ed25519 -f "$HOME/.ssh/id_ed25519" -N "" -C "m1lab@$(hostname)"
  cat "$HOME/.ssh/id_ed25519.pub"
}
export SSH_PUBLIC_KEY="${SSH_PUBLIC_KEY:-$(pick_pubkey)}"

OS="$(uname -s)"
case "$OS" in
  Darwin)
    echo "→ Detectado macOS (Apple Silicon lab)"
    echo "→ Se lanzará el instalador de Asahi (elige Fedora Minimal/Server)."
    echo "→ Después del REINICIO, pega OTRA VEZ el mismo curl|bash para terminar."
    echo ""
    ./install.sh --phase asahi
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo " Reinicia, entra a Fedora Asahi, y ejecuta DE NUEVO:"
    echo ""
    echo " curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/bootstrap.sh | bash"
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    ;;
  Linux)
    echo "→ Detectado Linux — instalando TODO el lab (linux-agent)…"
    echo "   SSH + Docker + Tailscale + insomnia + Cockpit + Portainer"
    echo "   + Claude/Codex/MCP + m1lab + VPS shell"
    echo ""
    if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
      sudo --preserve-env=YES,FORCE,SSH_PUBLIC_KEY,TS_AUTHKEY,M1LAB_HOSTNAME,M1LAB_USER,CI,DEBIAN_FRONTEND \
        ./install.sh --phase linux-agent
    else
      ./install.sh --phase linux-agent
    fi
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo " LISTO. La Mac ya es el servidor."
    echo " En TU OTRA Mac pega ESTO una vez:"
    echo ""
    echo " curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/cliente-bootstrap.sh | bash"
    echo ""
    if command -v m1lab >/dev/null 2>&1; then
      m1lab connect || true
    else
      ./scripts/client/print-connection-info.sh || true
    fi
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    ;;
  *)
    echo "OS no soportado: $OS" >&2
    exit 1
    ;;
esac
