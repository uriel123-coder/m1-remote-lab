#!/usr/bin/env bash
# m1lab — lab/VPS en la Mac abandonada (macOS en Intel; Asahi solo en Apple Silicon)
#
# USA ESTE COMANDO (recomendado):
#   curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/bootstrap.sh -o /tmp/m1lab.sh && bash /tmp/m1lab.sh
#
set -euo pipefail

# Si alguien usa curl|bash: el script llega por stdin. NO hacer exec</dev/tty
# (corta el script). Re-descargar a archivo y re-ejecutar.
if [[ "${1:-}" != "--from-file" ]]; then
  SRC="${BASH_SOURCE[0]:-}"
  if [[ ! -f "$SRC" ]] || [[ "$SRC" == /dev/fd/* ]] || [[ "$SRC" == - ]]; then
    SELF="/tmp/m1lab-bootstrap.sh"
    echo "→ Descargando instalador a $SELF (para que sudo y el script no fallen)…"
    curl -fsSL "https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/bootstrap.sh" -o "$SELF"
    chmod +x "$SELF"
    exec bash "$SELF" --from-file
  fi
fi

export YES=1
export FORCE=1
export CI=true
export DEBIAN_FRONTEND=noninteractive
export NONINTERACTIVE=1

REPO_URL="${M1LAB_REPO_URL:-https://github.com/uriel123-coder/m1-remote-lab.git}"
INSTALL_DIR="${M1LAB_DIR:-$HOME/m1-remote-lab}"

echo ""
echo "╔══════════════════════════════════════════════════════════╗"
echo "║  m1lab — esta Mac = servidor / lab remoto                ║"
echo "╚══════════════════════════════════════════════════════════╝"
echo ""

if [[ "$(uname -s)" == "Darwin" ]]; then
  echo "→ Contraseña de macOS (sudo). No se ve al escribir. Enter al terminar."
  sudo -v
  ( while true; do sudo -n true; sleep 50; kill -0 "$$" || exit; done ) 2>/dev/null &
  SUDO_KEEPALIVE_PID=$!
  trap 'kill $SUDO_KEEPALIVE_PID 2>/dev/null || true' EXIT
  echo "✓  sudo OK"
  # Limpiar marcas de “ya hecho” de intentos anteriores a medias
  rm -f "$HOME/.m1-remote-lab"/done.macos-* 2>/dev/null || true
  echo ""
fi

if [[ -f "$INSTALL_DIR/install.sh" && -d "$INSTALL_DIR/.git" ]]; then
  echo "→ Actualizando $INSTALL_DIR …"
  git -C "$INSTALL_DIR" fetch --depth 1 origin main \
    && git -C "$INSTALL_DIR" reset --hard origin/main \
    || { echo "→ Reclonando…"; rm -rf "$INSTALL_DIR"; git clone --depth 1 "$REPO_URL" "$INSTALL_DIR"; }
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
export M1LAB_HOSTNAME="${M1LAB_HOSTNAME:-m1lab}"

OS="$(uname -s)"
case "$OS" in
  Darwin)
    # shellcheck source=scripts/lib/detect.sh
    source "$INSTALL_DIR/scripts/lib/detect.sh"
    apple_chip_report
    if is_apple_silicon; then
      echo "→ Apple Silicon: puedes usar Asahi más adelante. Ahora lab en macOS."
    else
      echo "→ Intel: lab VPS en macOS SIN Homebrew (SSH + Tailscale + Node)."
    fi
    echo ""
    # En esta decisión del usuario: siempre macOS lab (también en M1 si quisieran)
    # Intel → macos-intel; Apple Silicon sin Asahi → mismo lab macOS
    if is_apple_silicon && [[ "${M1LAB_WANT_ASAHI:-0}" == "1" ]]; then
      ./install.sh --phase asahi
    else
      ./install.sh --phase macos-intel
      bash ./scripts/client/print-connection-info.sh 2>/dev/null || true
    fi
    echo ""
    echo "╔══════════════════════════════════════════════════════════╗"
    echo "║  Si viste la tabla RESULTADO arriba, el script SÍ acabó. ║"
    echo "║  Activa Tailscale + Remote Login si salió 'no'.          ║"
    echo "╚══════════════════════════════════════════════════════════╝"
    ;;
  Linux)
    echo "→ Linux: instalando lab completo…"
    if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
      sudo --preserve-env=YES,FORCE,SSH_PUBLIC_KEY,TS_AUTHKEY,M1LAB_HOSTNAME,M1LAB_USER,CI,DEBIAN_FRONTEND \
        ./install.sh --phase linux-agent
    else
      ./install.sh --phase linux-agent
    fi
    bash ./scripts/client/print-connection-info.sh || true
    ;;
  *)
    echo "OS no soportado: $OS" >&2
    exit 1
    ;;
esac
