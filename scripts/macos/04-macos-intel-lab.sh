#!/usr/bin/env bash
# Lab remoto en macOS INTEL — SIN Homebrew.
# Homebrew hoy prioriza Apple Silicon y en muchas Mac Intel dice que no se puede instalar.
# Este script usa solo: SSH del sistema + paquetes .pkg/.dmg oficiales.
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

header "Lab macOS Intel (sin Homebrew)"

[[ "$(detect_os)" == "macos" ]] || die "Solo macOS."
apple_chip_report
ok "Ruta Intel: no usamos Homebrew."

ensure_state_dir
export FORCE=1
rm -f "${M1LAB_STATE_DIR:-$HOME/.m1-remote-lab}/done.macos-intel-lab" \
  "${M1LAB_STATE_DIR:-$HOME/.m1-remote-lab}/done.macos-minimal-ssh" 2>/dev/null || true

DOWNLOADS="${M1LAB_STATE_DIR:-$HOME/.m1-remote-lab}/downloads"
mkdir -p "$DOWNLOADS"

echo ""
echo "→ 1/4  SSH (Remote Login)…"
set +e
FORCE=1 bash "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/03-macos-minimal-ssh.sh"
set -e
ok "Paso SSH pasado (si Remote Login sigue Off, actívalo en Compartir)."

USER_NAME="$(whoami)"

echo ""
echo "→ 2/4  Tailscale (.pkg oficial, sin brew)…"
TS_PKG="$DOWNLOADS/Tailscale.pkg"
# URL estable de Tailscale para macOS
TS_URL="https://pkgs.tailscale.com/stable/Tailscale-latest-macos.pkg"
set +e
curl -fL --retry 3 -o "$TS_PKG" "$TS_URL"
CURL_RC=$?
set -e
if [[ $CURL_RC -ne 0 ]] || [[ ! -s "$TS_PKG" ]]; then
  warn "No se pudo bajar el pkg. Abriendo descarga en el navegador…"
  open "https://tailscale.com/download/mac" 2>/dev/null || true
else
  info "Instalando Tailscale (sudo)…"
  set +e
  sudo installer -pkg "$TS_PKG" -target /
  set -e
  ok "Tailscale instalado (o ya estaba)."
fi
open -a Tailscale 2>/dev/null || true

echo ""
echo "→ 3/4  Node.js LTS (.pkg oficial x64 Intel)…"
# Detectar última LTS x64 de forma simple (v22 suele ser LTS en 2025/26; fallback a página)
NODE_VER="22.14.0"
NODE_PKG="$DOWNLOADS/node-v${NODE_VER}.pkg"
NODE_URL="https://nodejs.org/dist/v${NODE_VER}/node-v${NODE_VER}.pkg"
if ! command -v node >/dev/null 2>&1; then
  set +e
  curl -fL --retry 3 -o "$NODE_PKG" "$NODE_URL"
  if [[ $? -eq 0 && -s "$NODE_PKG" ]]; then
    sudo installer -pkg "$NODE_PKG" -target /
    ok "Node instalado"
  else
    warn "No bajó Node automático. Abriendo https://nodejs.org — elige macOS Installer (.pkg)"
    open "https://nodejs.org/en/download/" 2>/dev/null || true
  fi
  set -e
else
  ok "Node ya existe: $(node -v 2>/dev/null || true)"
fi
# PATH de node en sesión actual
export PATH="/usr/local/bin:$PATH"

echo ""
echo "→ 4/4  CLIs opcionales (Claude / Codex) si hay npm…"
if command -v npm >/dev/null 2>&1; then
  set +e
  # El .pkg de Node instala en /usr/local → hace falta sudo para -g
  sudo npm install -g @anthropic-ai/claude-code @openai/codex
  set -e
else
  warn "Sin npm aún — luego: sudo npm install -g @anthropic-ai/claude-code @openai/codex"
fi

# Docker Desktop es pesado en 8 GB: lo dejamos opcional, sin brew
echo ""
info "Docker Desktop es opcional (pesa en 8 GB). Si lo quieres:"
info "  https://www.docker.com/products/docker-desktop/  → Mac con chip Intel"
# no bloqueamos el lab por Docker

LAN_IP="$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || true)"
[[ -z "$LAN_IP" ]] && LAN_IP="$(ifconfig 2>/dev/null | awk '/inet / && $2 != "127.0.0.1" {print $2; exit}' || true)"
TS_IP="$(/Applications/Tailscale.app/Contents/MacOS/Tailscale ip -4 2>/dev/null || tailscale ip -4 2>/dev/null || true)"

SSH_OK=no
RL_CHECK="$(systemsetup -getremotelogin 2>/dev/null || sudo systemsetup -getremotelogin 2>/dev/null || true)"
echo "$RL_CHECK" | grep -qi On && SSH_OK=si
NODE_OK=no; command -v node >/dev/null 2>&1 && NODE_OK=si
TS_APP=no; [[ -d /Applications/Tailscale.app ]] && TS_APP=si

header "RESULTADO (sin Homebrew)"
echo "  Usuario:      $USER_NAME"
echo "  IP local:     ${LAN_IP:-?}"
echo "  Tailscale IP: ${TS_IP:-abre la app Tailscale e inicia sesión}"
echo "  App Tailscale:$TS_APP"
echo "  Remote Login: $SSH_OK   ← si es no: Ajustes → General → Compartir → ON"
echo "  Node:         $NODE_OK"
echo ""
echo "  Nota: Homebrew NO se usa. En Mac Intel a menudo ya no deja instalarse."
echo ""

if [[ "$SSH_OK" != "si" ]]; then
  warn "Activa Inicio de sesión remoto a mano."
  open "x-apple.systempreferences:com.apple.Sharing-Settings.extension" 2>/dev/null || true
fi
if [[ -z "$TS_IP" ]]; then
  warn "Abre Tailscale en la barra de menú → Log in."
fi

BEST="${TS_IP:-${LAN_IP:-IP_AQUI}}"
cat <<EOF

╔══════════════════════════════════════════════════════════╗
║  EN TU OTRA MAC PEGA:                                    ║
╚══════════════════════════════════════════════════════════╝

curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/cliente-bootstrap.sh | M1LAB_HOST=${BEST} M1LAB_USER=${USER_NAME} bash

ssh m1-lab

EOF

mkdir -p "${M1LAB_STATE_DIR:-$HOME/.m1-remote-lab}"
{
  echo "hostname=$(hostname)"
  echo "user=$USER_NAME"
  echo "tailscale=${TS_IP:-}"
  echo "lan=${LAN_IP:-}"
  echo "best=$BEST"
} >"${M1LAB_STATE_DIR:-$HOME/.m1-remote-lab}/connection.env"

# Always-on + Tailscale al login
set +e
bash "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/07-always-on-tailscale.sh"
set -e

mark_done "macos-intel-lab"
ok "Lab macOS Intel listo (sin Homebrew)."
info "En tu OTRA Mac (lanzador terminal+pantalla):"
info "  curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/cliente/instalar-lanzador.sh | M1LAB_HOST=${BEST} M1LAB_USER=${USER_NAME} bash"
