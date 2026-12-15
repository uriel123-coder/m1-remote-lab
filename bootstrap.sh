#!/usr/bin/env bash
# m1lab — UN comando en la Mac M1 (la que se convierte en VPS)
#   curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/bootstrap.sh | bash
set -euo pipefail

export YES=1
export FORCE="${FORCE:-0}"
export CI=true
export DEBIAN_FRONTEND=noninteractive
export NONINTERACTIVE=1

REPO_URL="${M1LAB_REPO_URL:-https://github.com/uriel123-coder/m1-remote-lab.git}"
INSTALL_DIR="${M1LAB_DIR:-$HOME/m1-remote-lab}"

echo ""
echo "╔══════════════════════════════════════════════════════════╗"
echo "║  m1lab — esta máquina se convertirá en el VPS (servidor) ║"
echo "║  (Mac M1 abandonada = servidor; tu otra Mac = cliente)   ║"
echo "╚══════════════════════════════════════════════════════════╝"
echo ""

if [[ -f "$INSTALL_DIR/install.sh" && -d "$INSTALL_DIR/.git" ]]; then
  echo "→ Actualizando repo en $INSTALL_DIR …"
  git -C "$INSTALL_DIR" fetch --depth 1 origin main 2>/dev/null \
    && git -C "$INSTALL_DIR" reset --hard origin/main 2>/dev/null \
    || { echo "→ Reclonando (update falló)…"; rm -rf "$INSTALL_DIR"; git clone --depth 1 "$REPO_URL" "$INSTALL_DIR"; }
else
  echo "→ Clonando $REPO_URL …"
  rm -rf "$INSTALL_DIR"
  git clone --depth 1 "$REPO_URL" "$INSTALL_DIR"
fi
cd "$INSTALL_DIR"
chmod +x install.sh bootstrap.sh cliente.sh cliente-bootstrap.sh 2>/dev/null || true
find scripts tools -type f \( -name '*.sh' -o -name 'm1lab*' \) -exec chmod +x {} \; 2>/dev/null || true

pick_pubkey() {
  local f
  for f in "$HOME/.ssh/id_ed25519.pub" "$HOME/.ssh/id_rsa.pub" "$HOME/.ssh/id_ecdsa.pub"; do
    [[ -f "$f" ]] && { cat "$f"; return 0; }
  done
  echo "→ Generando llave SSH ed25519…" >&2
  mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"
  ssh-keygen -t ed25519 -f "$HOME/.ssh/id_ed25519" -N "" -C "m1lab@$(hostname)"
  cat "$HOME/.ssh/id_ed25519.pub"
}
export SSH_PUBLIC_KEY="${SSH_PUBLIC_KEY:-$(pick_pubkey)}"

# Hostname amigable del VPS
export M1LAB_HOSTNAME="${M1LAB_HOSTNAME:-m1lab}"

OS="$(uname -s)"
case "$OS" in
  Darwin)
    # shellcheck source=scripts/lib/detect.sh
    source "$INSTALL_DIR/scripts/lib/detect.sh"
    apple_chip_report
    if is_apple_silicon; then
      echo "→ Chip Apple Silicon detectado. Siguiente: Asahi Linux (Minimal/Server)."
      echo "   Después REINICIA a Fedora y vuelve a pegar el MISMO curl|bash."
      echo ""
      ./install.sh --phase asahi
      echo ""
      echo "╔══════════════════════════════════════════════════════════╗"
      echo "║  REINICIA → Fedora Asahi → mismo curl|bash otra vez      ║"
      echo "╚══════════════════════════════════════════════════════════╝"
    else
      echo ""
      echo "╔══════════════════════════════════════════════════════════╗"
      echo "║  ESTA Mac es INTEL (no M1). Asahi NO sirve.              ║"
      echo "║  1) Ahora: lab VPS en macOS (SSH/Tailscale/Colima)       ║"
      echo "║  2) Luego: Linux real = Ubuntu T2 (docs/LINUX-EN-INTEL)  ║"
      echo "╚══════════════════════════════════════════════════════════╝"
      echo ""
      echo "  Linux en Intel (USB + Option):"
      echo "  curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/scripts/macos/05-preparar-linux-intel.sh | bash"
      echo ""
      ./install.sh --phase macos-intel
      echo ""
      bash ./scripts/client/print-connection-info.sh 2>/dev/null || true
    fi
    ;;
  Linux)
    echo "→ Estás en Linux. Instalando TODO para que ESTA Mac sea el VPS…"
    echo "   (SSH, Docker, Tailscale, Cockpit, agentes, auto-aceptar…)"
    echo ""
    if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
      sudo --preserve-env=YES,FORCE,SSH_PUBLIC_KEY,TS_AUTHKEY,M1LAB_HOSTNAME,M1LAB_USER,CI,DEBIAN_FRONTEND \
        ./install.sh --phase linux-agent
    else
      ./install.sh --phase linux-agent
    fi
    echo ""
    bash ./scripts/client/print-connection-info.sh || true
    ;;
  *)
    echo "OS no soportado: $OS" >&2
    exit 1
    ;;
esac
