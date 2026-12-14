#!/usr/bin/env bash
# Herramientas para agentes remotos: Node, Python, Git, ripgrep, fd, etc.
# Pensado para Cursor Remote SSH, Claude Code, Codex CLI, etc.
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

header "Linux: herramientas de desarrollo (ligeras)"

[[ "$(detect_os)" == "linux" ]] || die "Solo en Linux."
need_root

ensure_state_dir
skip_if_done "linux-devtools" && exit 0

PKG="$(detect_pkg_manager)"
TARGET_USER="${SUDO_USER:-${M1LAB_USER:-lab}}"

case "$PKG" in
  dnf)
    dnf -y install \
      git make gcc gcc-c++ \
      ripgrep fd-find jq unzip zip tar \
      nodejs npm \
      python3 python3-pip python3-venv \
      which rsync tree \
      || dnf -y install git make gcc ripgrep jq unzip nodejs python3 python3-pip
    ;;
  apt)
    export DEBIAN_FRONTEND=noninteractive
    apt-get install -y \
      git make build-essential \
      ripgrep fd-find jq unzip zip tar \
      nodejs npm \
      python3 python3-pip python3-venv \
      rsync tree
    # fd-find se llama fdfind en Debian
    if command -v fdfind >/dev/null 2>&1 && ! command -v fd >/dev/null 2>&1; then
      ln -sf "$(command -v fdfind)" /usr/local/bin/fd
    fi
    ;;
  pacman)
    pacman -S --noconfirm \
      git base-devel ripgrep fd jq unzip zip \
      nodejs npm python python-pip rsync tree
    ;;
esac

# uv (Python package manager, liviano) para el usuario
if id "$TARGET_USER" >/dev/null 2>&1; then
  sudo -u "$TARGET_USER" bash -lc 'curl -fsSL https://astral.sh/uv/install.sh | sh' || \
    warn "No se pudo instalar uv (opcional)"
fi

# Mensaje para agentes
mkdir -p /etc/m1-remote-lab
cat >/etc/m1-remote-lab/AGENT_READY.txt <<'EOF'
Este host está preparado para:
  - Cursor Remote SSH
  - Claude Code (claude) vía SSH
  - OpenAI Codex CLI vía SSH
  - GitHub Copilot CLI / cualquier herramienta over SSH

Requisitos típicos ya cubiertos: git, node/npm, python3, docker (si corriste 12-docker).
EOF

ok "Devtools instalados"
mark_done "linux-devtools"
