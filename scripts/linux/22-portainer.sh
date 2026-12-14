#!/usr/bin/env bash
# Portainer CE — UI liviana para Docker (ideal en 8 GB)
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

header "Linux: Portainer CE (Docker UI liviana)"

[[ "$(detect_os)" == "linux" ]] || die "Solo en Linux."
need_root
command -v docker >/dev/null 2>&1 || die "Necesitas Docker primero (--step docker)"

ensure_state_dir
skip_if_done "linux-portainer" && exit 0

docker volume create portainer_data >/dev/null
docker rm -f portainer 2>/dev/null || true
docker run -d \
  --name portainer \
  --restart=always \
  -p 127.0.0.1:9443:9443 \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v portainer_data:/data \
  portainer/portainer-ce:lts

ok "Portainer en https://127.0.0.1:9443 (túnelalo por SSH o Tailscale Serve)"
info "Desde tu PC: ssh -L 9443:127.0.0.1:9443 m1-lab"
mark_done "linux-portainer"
