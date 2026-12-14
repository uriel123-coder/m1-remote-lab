#!/usr/bin/env bash
# Instala CLIs de agentes + GitHub CLI + npm prefix user-local
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"
# shellcheck source=../../catalog/packages.sh
source "$REPO_ROOT/catalog/packages.sh"

header "Linux: CLIs de agentes (Claude, Codex, gh)"

[[ "$(detect_os)" == "linux" ]] || die "Solo en Linux."

ensure_state_dir
skip_if_done "linux-agent-clis" && exit 0

TARGET_USER="${SUDO_USER:-${M1LAB_USER:-$(logname 2>/dev/null || whoami)}}"
USER_HOME="$(eval echo "~$TARGET_USER")"

# Asegurar node/npm
if ! command -v node >/dev/null 2>&1; then
  if [[ "${EUID:-$(id -u)}" -eq 0 ]]; then
    install_nodejs-lts || true
  fi
fi

# npm prefix en ~/.local del usuario (sin sudo npm -g)
if id "$TARGET_USER" >/dev/null 2>&1; then
  sudo -u "$TARGET_USER" -H bash -lc "
    mkdir -p '$USER_HOME/.local'
    npm config set prefix '$USER_HOME/.local' 2>/dev/null || true
    grep -q '.local/bin' '$USER_HOME/.bashrc' 2>/dev/null || \
      echo 'export PATH=\"\$HOME/.local/bin:\$PATH\"' >> '$USER_HOME/.bashrc'
  "
fi

# Instalar m1lab + insomnia en PATH
if [[ "${EUID:-$(id -u)}" -eq 0 ]]; then
  install -m 0755 "$REPO_ROOT/tools/m1lab" /usr/local/bin/m1lab
  install -m 0755 "$REPO_ROOT/tools/m1lab-insomnia" /usr/local/bin/m1lab-insomnia
  # packages.sh accesible: symlink repo o copiar catalog
  mkdir -p /usr/local/lib/m1-remote-lab
  rm -rf /usr/local/lib/m1-remote-lab/{catalog,tools,scripts,configs}
  cp -a "$REPO_ROOT/catalog" "$REPO_ROOT/tools" "$REPO_ROOT/scripts" "$REPO_ROOT/configs" \
    /usr/local/lib/m1-remote-lab/
  install -m 0755 /usr/local/lib/m1-remote-lab/tools/m1lab /usr/local/bin/m1lab
  install -m 0755 /usr/local/lib/m1-remote-lab/tools/m1lab-insomnia /usr/local/bin/m1lab-insomnia
fi

# Claude + Codex + gh como el usuario (no root npm)
export SUDO_USER="$TARGET_USER"
install_gh || warn "gh falló"
install_claude || warn "claude falló — luego: m1lab install claude"
install_codex || warn "codex falló — luego: m1lab install codex"
install_uv || true

ok "CLIs de agentes instalados (o listos para reintentar con m1lab)"
info "Prueba: sudo -u $TARGET_USER -H bash -lc 'claude --version; codex --version; gh --version; m1lab doctor'"
mark_done "linux-agent-clis"
