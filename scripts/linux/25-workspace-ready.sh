#!/usr/bin/env bash
# Toques finales: dirs, plantillas, políticas npm/pip, mensaje “pide e instala”
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

header "Linux: workspace ready (listo para crear cualquier cosa)"

[[ "$(detect_os)" == "linux" ]] || die "Solo en Linux."

ensure_state_dir
skip_if_done "linux-workspace-ready" && exit 0

TARGET_USER="${SUDO_USER:-${M1LAB_USER:-$(logname 2>/dev/null || whoami)}}"
USER_HOME="$(eval echo "~$TARGET_USER")"

mkdir -p \
  "$USER_HOME/projects" \
  "$USER_HOME/.config/m1lab" \
  "$USER_HOME/.local/bin" \
  "$USER_HOME/.cache/m1lab"

# Plantilla AGENTS.md para que Cursor/Claude/Codex sepan el entorno
cat >"$USER_HOME/projects/AGENTS.md" <<'EOF'
# Lab m1-remote-lab

Este host es un lab remoto low-RAM (Apple Silicon / laptop → servidor).

## Cómo pedir herramientas

Si falta un CLI, runtime o MCP, pide instalarlo así:

```bash
m1lab get "necesito ffmpeg y jq"
m1lab install claude codex
m1lab install apt:postgresql
m1lab install npm:typescript
m1lab mcp init
```

## Workspaces

```bash
m1lab workspace nombre-del-proyecto
cd ~/projects/nombre-del-proyecto
```

## Reglas low-RAM

- Preferir CLI/headless a desktop pesado
- Un agente pesado a la vez si hay 8 GB
- Docker: limpia con `docker system prune` cuando haga falta
- No abrir puerto 22 a Internet; usa Tailscale
EOF

# Política pip user
sudo -u "$TARGET_USER" -H bash -lc "
  mkdir -p '$USER_HOME/.config/pip'
  echo -e '[install]\nuser = true' > '$USER_HOME/.config/pip/pip.conf'
" 2>/dev/null || true

chown -R "$TARGET_USER":"$TARGET_USER" \
  "$USER_HOME/projects" \
  "$USER_HOME/.config/m1lab" \
  "$USER_HOME/.local" \
  "$USER_HOME/.cache/m1lab" 2>/dev/null || true

# Motd
cat >/etc/motd <<'EOF'
m1-remote-lab — estación lista para crear
  m1lab doctor          # diagnóstico
  m1lab get "…"         # instala lo que pidas
  m1lab workspace app   # nuevo proyecto en ~/projects
  m1lab mcp init        # MCP para Cursor/Claude
EOF

ok "Workspace ready"
info "Documentación: docs/LISTO-PARA-TODO.md"
mark_done "linux-workspace-ready"
