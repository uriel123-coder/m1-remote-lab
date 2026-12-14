#!/usr/bin/env bash
# Opcional: Coolify — PaaS self-hosted (despliega apps como un VPS moderno)
# OJO: Coolify pide ~2–4 GB RAM libres. En M1 8 GB úsalo solo si el lab es el "controller"
# o si no corres muchos agentes a la vez.
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

header "Linux: Coolify (opcional — PaaS self-hosted)"

[[ "$(detect_os)" == "linux" ]] || die "Solo en Linux."
need_root

ensure_state_dir
skip_if_done "linux-coolify" && exit 0

cat <<'EOF'
Coolify (https://github.com/coollabsio/coolify) te deja:

  • Deploy por Git push
  • DB one-click, preview PRs
  • Multi-server (esta Mac como controller, otras como nodes)

RAM: reserva ~2 GB mínimo. En 8 GB M1 es justo si también corres Cursor/Docker pesado.

Alternativas mantenidas (ver docs/CATALOGO.md):
  • CapRover — PaaS más liviano
  • Portainer — solo UI de Docker (muy liviano)
  • Dokploy / Harbour — variantes

EOF

confirm "¿Instalar Coolify ahora?" || { info "Saltado. Luego: ./install.sh --step coolify"; exit 0; }

need_cmd curl
command -v docker >/dev/null 2>&1 || die "Docker requerido. Corre antes: ./install.sh --step docker"

curl -fsSL https://cdn.coollabs.io/coolify/install.sh | bash

mark_done "linux-coolify"
ok "Coolify instalado — revisa la URL que imprimió el instalador (suele ser :8000)"
