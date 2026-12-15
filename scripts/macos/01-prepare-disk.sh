#!/usr/bin/env bash
# Prepara la Mac M1 (macOS) antes de instalar Asahi Linux:
# - Verifica espacio libre
# - Desactiva sleep agresivo (opcional)
# - Checklist de backup
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

header "Paso macOS: preparar disco y checklist"

[[ "$(detect_os)" == "macos" ]] || die "Este script solo corre en macOS."
apple_chip_report
if is_apple_silicon; then
  ok "Apple Silicon detectado (válido para Asahi)."
else
  warn "No se detectó Apple Silicon; Asahi requiere M1/M2/M3/M4."
fi

ensure_state_dir
skip_if_done "macos-prepare" && exit 0

info "Espacio en disco:"
df -h / | tail -1

FREE_GB="$(df -g / | awk 'NR==2 {print $4}')"
info "Espacio libre aproximado: ${FREE_GB} GB"

if [[ "${FREE_GB:-0}" -lt 60 ]]; then
  warn "Asahi recomienda ~60+ GB libres (sistema + swap + room)."
  warn "Libera espacio o reduce el tamaño que elijas en el instalador."
  confirm "¿Seguir de todos modos?" || die "Abortado: libera espacio y vuelve a intentar."
else
  ok "Hay espacio razonable para Asahi."
fi

cat <<'EOF'

Checklist ANTES de instalar Asahi (hazlo en la Mac, físicamente):

  1. Time Machine / backup de lo que quieras conservar
  2. Anota tu Apple ID (por si necesitas Recovery)
  3. Conecta la Mac a corriente (no solo batería)
  4. Conéctala a Wi‑Fi o Ethernet (el instalador descarga ~)
  5. Desactiva FileVault SOLO si el instalador lo pide
     (Preferencias → Privacidad y seguridad → FileVault)
  6. Ten teclado/ratón listos; el primer boot de Asahi es en la misma máquina

EOF

confirm "¿Confirmas que hiciste backup y tienes la Mac enchufada?" || die "Abortado."

# Mantener despierto un rato mientras preparas (no cambia firmware)
caffeinate -dims &
CAFFEINE_PID=$!
trap 'kill $CAFFEINE_PID 2>/dev/null || true' EXIT

ok "Preparación básica lista."
mark_done "macos-prepare"
info "Siguiente: scripts/macos/02-install-asahi.sh"
