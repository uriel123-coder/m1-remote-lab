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
# Lab m1-remote-lab (modo VPS shell)

Este host es un lab remoto tipo VPS: SSH, sudo sin password, sin prompts interactivos.

## Nunca te quedes esperando al humano

Si un instalador pide `[Y/n]`, términos o Enter:

```bash
m1lab run <comando>
m1lab yes ./script.sh
```

Si falta una herramienta:

```bash
m1lab get "necesito ffmpeg y jq"
m1lab install apt:postgresql
m1lab install npm:typescript
m1lab mcp init
```

Si hay que mover archivos del sistema:

```bash
m1lab move ./build /opt/mi-app
sudo systemctl restart mi-servicio
```

## Workspaces

```bash
m1lab workspace nombre-del-proyecto
cd ~/projects/nombre-del-proyecto
```

## Reglas low-RAM

- Preferir CLI/headless a desktop pesado
- Un agente pesado a la vez si hay 8 GB
- `docker system prune` cuando haga falta
- Red remota vía Tailscale (no abras el 22 a Internet)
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
