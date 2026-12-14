#!/usr/bin/env bash
# MCP kit + workspace ~/projects
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"
# shellcheck source=../../catalog/packages.sh
source "$REPO_ROOT/catalog/packages.sh"

header "Linux: MCP kit + workspace"

[[ "$(detect_os)" == "linux" ]] || die "Solo en Linux."

ensure_state_dir
skip_if_done "linux-mcp" && exit 0

TARGET_USER="${SUDO_USER:-${M1LAB_USER:-$(logname 2>/dev/null || whoami)}}"
export SUDO_USER="$TARGET_USER"

install_mcp-kit

USER_HOME="$(eval echo "~$TARGET_USER")"
# Alias útiles
sudo -u "$TARGET_USER" -H bash -lc "
  grep -q 'alias m1=' '$USER_HOME/.bashrc' 2>/dev/null || cat >> '$USER_HOME/.bashrc' <<'ALIASES'

# m1-remote-lab
alias m1='m1lab'
alias projects='cd ~/projects'
ALIASES
"

ok "MCP + ~/projects listos"
info "m1lab mcp show   ·   m1lab workspace mi-proyecto"
mark_done "linux-mcp"
