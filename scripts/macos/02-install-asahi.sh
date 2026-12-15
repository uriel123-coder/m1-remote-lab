#!/usr/bin/env bash
# Lanza el instalador oficial de Asahi Linux desde macOS.
# IMPORTANTE: esto particiona el disco. Necesitas estar frente a la Mac.
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

header "Paso macOS: instalador Asahi Linux"

[[ "$(detect_os)" == "macos" ]] || die "Este script solo corre en macOS."
apple_chip_report
if ! is_apple_silicon; then
  cat <<'EOF' >&2

No se detectó chip Apple Silicon (M1/M2/M3/M4) en ESTA Mac.

Asahi solo corre en Apple Silicon. Comprueba:
  • Estás en la Mac M1 abandonada (el VPS), no en otra Mac Intel
  • En «Acerca de este Mac» debe decir chip Apple M1 (o M2/…)

Si sí es M1 y ves este error, pega la salida de:
  sysctl -n machdep.cpu.brand_string
  sysctl -n hw.optional.arm64
  uname -m

EOF
  die "Asahi Linux requiere Apple Silicon (M1/M2/…)."
fi

ensure_state_dir

cat <<'EOF'
Este paso descarga y ejecuta el instalador OFICIAL de Asahi:

  curl https://alx.sh | sh

Qué vas a elegir en el instalador (recomendado para 8 GB RAM):

  • Fedora Asahi Remix — Minimal o Server (sin escritorio pesado)
  • Tamaño de partición: 60–100 GB si quieres conservar macOS;
    o casi todo el disco si esta Mac ya no la usas para macOS
  • NO instales KDE/GNOME completo si quieres ahorrar RAM

Después del instalador la Mac reiniciará. En el primer boot de Asahi:

  1. Enciende manteniendo el botón de power hasta ver opciones de arranque
  2. Elige el volumen de Asahi / Fedora
  3. Entra a la sesión (consola o escritorio mínimo)
  4. Clona este repo otra vez (o cópialo por USB)
  5. Ejecuta:  ./install.sh --phase linux

EOF

confirm "¿Abrir el instalador oficial de Asahi ahora?" || die "Abortado. Cuando quieras: curl https://alx.sh | sh"

need_cmd curl

info "Lanzando instalador Asahi (interactivo)…"
# El instalador es interactivo a propósito; no lo automatizamos a ciegas.
curl -fsSL https://alx.sh | sh

mark_done "macos-asahi-installer-launched"
ok "Instalador terminado o cerrado. Sigue las instrucciones en pantalla y reinicia a Linux."
