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
echo "→ Paso 2/5: Homebrew (puede tardar; a veces pide instalar ‘Command Line Tools’)…"

ensure_brew() {
  # PATH típico Intel + Apple Silicon
  export PATH="/usr/local/bin:/opt/homebrew/bin:$PATH"
  if [[ -x /usr/local/bin/brew ]]; then
    eval "$(/usr/local/bin/brew shellenv)"
    return 0
  fi
  if [[ -x /opt/homebrew/bin/brew ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
    return 0
  fi
  command -v brew >/dev/null 2>&1
}

# Command Line Tools (sin esto brew casi siempre falla en Macs “limpias”)
if ! xcode-select -p >/dev/null 2>&1; then
  warn "No hay Xcode Command Line Tools. Abriendo el instalador de Apple…"
  warn "Cuando termine esa ventana, VUELVE a correr el mismo bootstrap."
  xcode-select --install 2>/dev/null || true
  open "https://developer.apple.com/download/all/" 2>/dev/null || true
  cat <<'EOF'

╔══════════════════════════════════════════════════════════╗
║  1) Instala “Command Line Tools” (ventana de Apple)      ║
║  2) Cuando acabe, pega OTRA VEZ:                         ║
║     bash /tmp/m1lab.sh                                   ║
║     (o vuelve a descargar el bootstrap)                  ║
╚══════════════════════════════════════════════════════════╝

EOF
  exit 0
fi

if ! ensure_brew; then
  info "Instalando Homebrew (oficial)…"
  set +e
  # Mostrar salida: el usuario debe ver progreso / errores reales
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  BREW_RC=$?
  set -e
  info "Instalador Homebrew terminó con código $BREW_RC"
fi

# Reintentar localizar brew tras la instalación
export PATH="/usr/local/bin:/opt/homebrew/bin:$PATH"
if [[ -x /usr/local/Homebrew/bin/brew ]]; then
  # Algunas instalaciones Intel dejan el binario aquí
  export PATH="/usr/local/Homebrew/bin:$PATH"
fi
if [[ -x /usr/local/bin/brew ]]; then
  eval "$(/usr/local/bin/brew shellenv)" || true
elif [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)" || true
fi

if ! ensure_brew; then
  echo ""
  err "Homebrew no quedó instalado (no aparece /usr/local/bin/brew)."
  echo ""
  echo "Haz ESTO en Terminal (copia bloque completo) y luego re-ejecuta el bootstrap:"
  cat <<'EOF'

# 1) Tools de Apple (si una ventana pide instalar, acepta y espera)
xcode-select --install

# 2) Instalar Homebrew a mano
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# 3) Ponerlo en el PATH (Intel MacBook Air)
echo 'eval "$(/usr/local/bin/brew shellenv)"' >> ~/.zprofile
eval "$(/usr/local/bin/brew shellenv)"
brew --version

# 4) Seguir el lab
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/bootstrap.sh -o /tmp/m1lab.sh && bash /tmp/m1lab.sh

EOF
  exit 1
fi

ok "brew: $(command -v brew)  ($(brew --version 2>/dev/null | head -1))"

BREW_ENV='eval "$(/usr/local/bin/brew shellenv)" 2>/dev/null || eval "$(/opt/homebrew/bin/brew shellenv)" 2>/dev/null || true'
for rcfile in "$HOME/.zprofile" "$HOME/.bash_profile"; do
  touch "$rcfile"
  grep -q 'brew shellenv' "$rcfile" 2>/dev/null || echo "$BREW_ENV" >>"$rcfile"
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
