#!/usr/bin/env bash
# Lab remoto en macOS Intel: SSH + Tailscale + Colima/Docker.
# No usa exec</dev/tty (rompe curl|bash). sudo ya lee la contraseña del TTY.
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

header "Lab remoto en macOS (Intel / sin Asahi)"

[[ "$(detect_os)" == "macos" ]] || die "Este script solo corre en macOS."
apple_chip_report

if is_apple_silicon; then
  warn "Esta Mac es Apple Silicon; igual configuramos lab en macOS."
else
  ok "Mac Intel: lab VPS en macOS."
fi

ensure_state_dir
# Siempre rehacer (el usuario reportó “termina y no hizo nada” por skips / set -e)
export FORCE=1
rm -f "${M1LAB_STATE_DIR:-$HOME/.m1-remote-lab}/done.macos-intel-lab" \
  "${M1LAB_STATE_DIR:-$HOME/.m1-remote-lab}/done.macos-minimal-ssh" 2>/dev/null || true

echo ""
echo "→ Paso 1/5: activar SSH (Remote Login)…"
# No propagar fallo de SSH al resto: queremos seguir con brew/tailscale
set +e
FORCE=1 bash "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/03-macos-minimal-ssh.sh"
SSH_RC=$?
set -e
if [[ $SSH_RC -ne 0 ]]; then
  warn "El paso SSH devolvió código $SSH_RC — sigue el resto; activa Compartir → Inicio de sesión remoto a mano si hace falta."
else
  ok "SSH listo"
fi

USER_NAME="$(whoami)"

echo ""
echo "→ Paso 2/5: Homebrew (puede tardar varios minutos; verás texto)…"
if ! command -v brew >/dev/null 2>&1; then
  info "Instalando Homebrew por primera vez…"
  set +e
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  BREW_RC=$?
  set -e
  if [[ $BREW_RC -ne 0 ]]; then
    warn "Instalador Homebrew código $BREW_RC. Si brew no existe, instálalo de https://brew.sh"
  fi
fi
if [[ -x /usr/local/bin/brew ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
elif [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi
if command -v brew >/dev/null 2>&1; then
  ok "brew: $(command -v brew)"
else
  die "No hay brew en el PATH. Abre una terminal nueva o instala desde https://brew.sh y vuelve a correr el bootstrap."
fi

BREW_ENV='eval "$(/usr/local/bin/brew shellenv)" 2>/dev/null || eval "$(/opt/homebrew/bin/brew shellenv)" 2>/dev/null || true'
for rc in "$HOME/.zprofile" "$HOME/.bash_profile"; do
  touch "$rc"
  grep -q 'brew shellenv' "$rc" 2>/dev/null || echo "$BREW_ENV" >>"$rc"
done

echo ""
echo "→ Paso 3/5: Tailscale…"
set +e
brew install --cask tailscale
TS_RC=$?
if [[ $TS_RC -ne 0 ]]; then
  brew install tailscale
  TS_RC=$?
fi
set -e
if [[ $TS_RC -ne 0 ]]; then
  warn "brew no instaló Tailscale. Baja la app: https://tailscale.com/download/mac"
  open "https://tailscale.com/download/mac" 2>/dev/null || true
else
  ok "Tailscale instalado"
fi
open -a Tailscale 2>/dev/null || true

echo ""
echo "→ Paso 4/5: Docker + Colima…"
set +e
brew install docker colima git jq
set -e
if command -v colima >/dev/null 2>&1; then
  if ! colima status 2>/dev/null | grep -qi 'Running'; then
    info "Arrancando Colima (2 CPU / 2 GB)…"
    set +e
    colima start --cpu 2 --memory 2 --disk 40
    set -e
  else
    ok "Colima ya corría"
  fi
else
  warn "Colima no quedó instalado"
fi

echo ""
echo "→ Paso 5/5: node y CLIs de agentes…"
set +e
brew install node gh tmux wget
if command -v npm >/dev/null 2>&1; then
  npm install -g @anthropic-ai/claude-code @openai/codex
fi
set -e

# ——— Verificación final (esto SÍ debe verse siempre) ———
LAN_IP="$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || true)"
if [[ -z "$LAN_IP" ]]; then
  LAN_IP="$(ifconfig 2>/dev/null | awk '/inet / && $2 != "127.0.0.1" {print $2; exit}' || true)"
fi
TS_IP="$(tailscale ip -4 2>/dev/null || true)"
BREW_OK=no; command -v brew >/dev/null && BREW_OK=si
DOCKER_OK=no; docker info >/dev/null 2>&1 && DOCKER_OK=si
SSH_OK=no
RL_CHECK="$(systemsetup -getremotelogin 2>/dev/null || sudo systemsetup -getremotelogin 2>/dev/null || true)"
echo "$RL_CHECK" | grep -qi On && SSH_OK=si

header "RESULTADO (léelo)"
echo "  Usuario:     $USER_NAME"
echo "  IP local:    ${LAN_IP:-no detectada}"
echo "  Tailscale:   ${TS_IP:-abre la app Tailscale e inicia sesión}"
echo "  brew:        $BREW_OK"
echo "  Remote Login:$SSH_OK  (si es no → Ajustes → Compartir → Inicio de sesión remoto)"
echo "  Docker:      $DOCKER_OK  (si es no → colima start)"
echo ""

if [[ "$SSH_OK" != "si" ]]; then
  warn "ACTIVA a mano: Ajustes del Sistema → General → Compartir → Inicio de sesión remoto"
fi
if [[ -z "$TS_IP" ]]; then
  warn "Abre Tailscale (menú superior), inicia sesión, espera la IP 100.x"
fi

BEST="${TS_IP:-${LAN_IP:-IP_AQUI}}"
cat <<EOF

╔══════════════════════════════════════════════════════════╗
║  COPIA ESTO EN TU OTRA MAC                               ║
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

mark_done "macos-intel-lab"
ok "Lab macOS terminó. Si la tabla de arriba tiene 'no', corrige eso y listo."
