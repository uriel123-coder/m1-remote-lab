#!/usr/bin/env bash
# Lab remoto en macOS Intel (sin Asahi): SSH + Tailscale + Colima/Docker.
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

header "Lab remoto en macOS (Intel / sin Asahi)"

[[ "$(detect_os)" == "macos" ]] || die "Este script solo corre en macOS."
apple_chip_report

if is_apple_silicon; then
  warn "Esta Mac SÍ es Apple Silicon. Lo ideal es Asahi (./install.sh --phase asahi)."
  info "Siguiendo igual con ruta macOS por si quieres SSH ya sin reparticionar."
else
  ok "Mac Intel detectada: Asahi no aplica. Configurando esta Mac como VPS en macOS."
fi

ensure_state_dir
# Si stdin no es TTY (curl|bash), sudo necesita /dev/tty
if [[ ! -t 0 ]] && [[ -r /dev/tty ]]; then
  exec </dev/tty
fi

if is_done "macos-intel-lab" && [[ "${FORCE:-0}" != "1" ]]; then
  info "Lab Intel ya marcado como hecho. Re-ejecutando piezas útiles (FORCE=1 para todo)."
fi

echo "→ Paso 1/5: activar SSH (Remote Login)…"
# 1) SSH base (FORCE para no saltar si un intento a medias lo marcó)
FORCE=1 bash "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/03-macos-minimal-ssh.sh"
ok "SSH listo"

USER_NAME="$(whoami)"

# 2) Homebrew
echo "→ Paso 2/5: Homebrew (puede tardar varios minutos; no cierres)…"
if ! command -v brew >/dev/null 2>&1; then
  info "Instalando Homebrew…"
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  # Intel Macs: /usr/local ; Apple Silicon: /opt/homebrew
  if [[ -x /usr/local/bin/brew ]]; then
    eval "$(/usr/local/bin/brew shellenv)"
  elif [[ -x /opt/homebrew/bin/brew ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  fi
else
  ok "Homebrew ya está"
  eval "$(brew shellenv 2>/dev/null || true)"
fi

# Persistir brew en zsh/bash profile
BREW_ENV='eval "$(/usr/local/bin/brew shellenv)" 2>/dev/null || eval "$(/opt/homebrew/bin/brew shellenv)" 2>/dev/null || true'
for rc in "$HOME/.zprofile" "$HOME/.bash_profile"; do
  touch "$rc"
  grep -q 'brew shellenv' "$rc" 2>/dev/null || echo "$BREW_ENV" >>"$rc"
done

# 3) Tailscale
echo "→ Paso 3/5: Tailscale…"
info "Instalando Tailscale…"
brew install --cask tailscale 2>/dev/null || brew install tailscale || warn "No se pudo instalar Tailscale por brew; instálalo desde https://tailscale.com/download"
ok "Tailscale instalado (abre la app Tailscale y entra con tu cuenta si te lo pide)."

# Arrancar GUI helper si existe
open -a Tailscale 2>/dev/null || true

# 4) Docker vía Colima (más liviano que Docker Desktop en 8 GB)
echo "→ Paso 4/5: Docker + Colima…"
info "Instalando Docker CLI + Colima…"
brew install docker docker-compose colima jq git 2>/dev/null || brew install docker colima git || true

if command -v colima >/dev/null 2>&1; then
  if ! colima status 2>/dev/null | grep -qi 'Running'; then
    info "Arrancando Colima (2 CPU / 2 GB RAM — ajustable)…"
    colima start --cpu 2 --memory 2 --disk 40 || warn "Colima no arrancó ahora; luego: colima start"
  else
    ok "Colima ya estaba corriendo"
  fi
  docker info >/dev/null 2>&1 && ok "Docker responde" || warn "Docker aún no responde; prueba: colima start && docker ps"
else
  warn "Colima no quedó instalado. Puedes instalar Docker Desktop manualmente."
fi

# 5) Herramientas CLI útiles para agentes
echo "→ Paso 5/5: herramientas (git, node, CLIs)…"
brew install gh curl wget tmux 2>/dev/null || true

# 6) Node (para Claude Code / Codex vía npm cuando quieras)
if ! command -v node >/dev/null 2>&1; then
  info "Instalando Node LTS…"
  brew install node || true
fi

# CLIs de agentes (opcionales; requieren API keys del usuario después)
if command -v npm >/dev/null 2>&1; then
  info "Instalando Claude Code y Codex CLI (globales)…"
  npm install -g @anthropic-ai/claude-code @openai/codex 2>/dev/null || warn "npm global falló; luego: npm i -g @anthropic-ai/claude-code @openai/codex"
fi

IP_LIST="$(ifconfig 2>/dev/null | awk '/inet / && $2 != "127.0.0.1" {print $2}' | head -8 || true)"
TS_IP=""
if command -v tailscale >/dev/null 2>&1; then
  TS_IP="$(tailscale ip -4 2>/dev/null || true)"
fi

header "Listo — esta Mac Intel es tu lab SSH"
ok "Usuario SSH: $USER_NAME"
info "IPs locales:"
printf '%s\n' "$IP_LIST"
if [[ -n "$TS_IP" ]]; then
  ok "Tailscale IP: $TS_IP"
else
  warn "Aún no hay IP Tailscale. Abre la app Tailscale, inicia sesión, y corre: tailscale ip -4"
fi

cat <<EOF

Desde tu OTRA Mac / PC (cliente):

  ssh ${USER_NAME}@${TS_IP:-<IP-de-esta-Mac>}

O configura el alias:

  curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/cliente-bootstrap.sh | \\
    M1LAB_HOST=${TS_IP:-<IP>} M1LAB_USER=${USER_NAME} bash

En Cursor: Remote-SSH → host m1-lab (o la IP).

Notas:
  • Esta Mac usa más RAM que Linux Asahi (es macOS). Déjala enchufada.
  • Contenedores: docker ps   (vía Colima)
  • Docs: docs/ESTA-MAC-ES-INTEL.md

EOF

mark_done "macos-intel-lab"
ok "Lab macOS Intel configurado."
