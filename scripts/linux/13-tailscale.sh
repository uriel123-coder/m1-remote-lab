#!/usr/bin/env bash
# Instala Tailscale para acceso remoto sin abrir puertos en el router
# (ideal: conectar desde cualquier red como si estuvieras en LAN)
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

header "Linux: Tailscale (VPN mesh / IP estable)"

[[ "$(detect_os)" == "linux" ]] || die "Solo en Linux."
need_root

ensure_state_dir
skip_if_done "linux-tailscale" && exit 0

if command -v tailscale >/dev/null 2>&1; then
  ok "Tailscale ya instalado"
else
  need_cmd curl
  curl -fsSL https://tailscale.com/install.sh | sh
fi

systemctl enable --now tailscaled

cat <<'EOF'

Tailscale te da una IP tipo 100.x.x.x que funciona desde cualquier red.
En tu PC también instala Tailscale y entra con la misma cuenta.

Para autenticar este nodo AHORA (abre el URL que imprima):

EOF

if [[ -n "${TS_AUTHKEY:-}" ]]; then
  tailscale up --auth-key="$TS_AUTHKEY" --ssh --accept-dns=false
  ok "Tailscale autenticado con TS_AUTHKEY"
else
  warn "Sin TS_AUTHKEY: se abrirá login interactivo."
  confirm "¿Ejecutar 'tailscale up --ssh' ahora?" && \
    tailscale up --ssh --accept-dns=false || \
    info "Más tarde: sudo tailscale up --ssh"
fi

if command -v tailscale >/dev/null 2>&1; then
  TS_IP="$(tailscale ip -4 2>/dev/null || true)"
  if [[ -n "$TS_IP" ]]; then
    ok "IP Tailscale: $TS_IP"
    echo "$TS_IP" >"$STATE_DIR/tailscale_ip"
  fi
fi

mark_done "linux-tailscale"
