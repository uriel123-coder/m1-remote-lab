#!/usr/bin/env bash
# Prepara Mac Intel (T2) para instalar Ubuntu vía t2linux — no es Asahi.
set -euo pipefail

echo ""
echo "╔══════════════════════════════════════════════════════════╗"
echo "║  Linux SÍ se puede en esta Mac Intel (Ubuntu + T2)      ║"
echo "║  Asahi no. Usamos t2linux / T2-Ubuntu.                   ║"
echo "╚══════════════════════════════════════════════════════════╝"
echo ""

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "Ejecuta esto en macOS (antes de instalar Linux)."
  exit 1
fi

CHIP="$(sysctl -n machdep.cpu.brand_string 2>/dev/null || echo '?')"
ARM="$(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)"
echo "Chip: $CHIP"
echo "arm64 HW: $ARM"
if [[ "$ARM" == "1" ]]; then
  echo ""
  echo "Esta Mac es Apple Silicon. Para Linux usa Asahi, no este script:"
  echo "  curl -fsSL https://alx.sh | sh"
  exit 0
fi

echo ""
echo "→ Tu Mac es Intel. Camino correcto: Ubuntu T2 (t2linux.org)."
echo ""

WORK="$HOME/m1lab-linux-intel"
mkdir -p "$WORK"
cd "$WORK"

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "1) Espacio en disco (deja 40–80+ GB libres para Linux)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
df -h / | tail -1
echo ""
echo "  Abre Utilidad de Discos y reduce 'Macintosh HD' si hace falta."
open -a "Disk Utility" 2>/dev/null || true

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "2) Descargar script oficial del ISO T2-Ubuntu"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
ISO_SH_URL="https://github.com/t2linux/T2-Ubuntu/releases/latest/download/iso.sh"
echo "Descargando iso.sh …"
curl -fsSL -o "$WORK/iso.sh" "$ISO_SH_URL" || {
  echo "No se pudo bajar iso.sh. Ábrelo a mano:"
  echo "  https://github.com/t2linux/T2-Ubuntu/releases"
  open "https://github.com/t2linux/T2-Ubuntu/releases" 2>/dev/null || true
  exit 1
}
chmod +x "$WORK/iso.sh"
ok_msg() { echo "✓  $*"; }
ok_msg "iso.sh en $WORK/iso.sh"

echo ""
echo "Elige en el menú del script (recomendado para lab/VPS):"
echo "  • Ubuntu 24.04 (o Xubuntu si quieres escritorio liviano)"
echo "  Evita Kubuntu si quieres gastar poca RAM."
echo ""
echo "¿Ejecutar ahora el descargador de ISO? (tarda; ISO grande)"
read -r -p "Escribe s + Enter para bajar el ISO, o n para hacerlo luego: " ans || true
if [[ "${ans:-}" =~ ^[sSyY]$ ]]; then
  bash "$WORK/iso.sh"
else
  echo "Luego corre:  bash $WORK/iso.sh"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "3) Grabar USB"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  1. Inserta un USB de 8 GB+"
echo "  2. Instala Balena Etcher: https://etcher.balena.io/"
echo "  3. Flash el archivo .iso que bajó iso.sh"
echo ""
if ! command -v brew >/dev/null 2>&1; then
  echo "  (Opcional) brew install --cask balenaetcher"
else
  read -r -p "¿Instalar Balena Etcher con Homebrew? [s/N] " e || true
  if [[ "${e:-}" =~ ^[sSyY]$ ]]; then
    brew install --cask balenaetcher || true
    open -a "balenaEtcher" 2>/dev/null || true
  fi
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "4) Recovery — permitir USB / menos Secure Boot"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
cat <<'EOF'
  1. Reinicia manteniendo ⌘ + R (Recovery)
  2. Utilidades → Utilidad de seguridad de arranque
  3. Seguridad: Sin seguridad (o la más baja)
  4. Permitir medios de arranque externos
  5. Reinicia
EOF

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "5) Arrancar el instalador"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
cat <<'EOF'
  1. Apaga la Mac
  2. Enciende manteniendo ⌥ Option (Alt)
  3. Elige el USB (EFI Boot)
  4. Instala Ubuntu (deja macOS si puedes)
  5. Reinicia con ⌥ Option → elige Ubuntu

Wi‑Fi si falla:
  get-apple-firmware get_from_macos
  # o: get-apple-firmware get_from_online

Cuando YA estés en Linux, convierte la Mac en VPS:
  curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/bootstrap.sh | bash

Guía completa:
  https://github.com/uriel123-coder/m1-remote-lab/blob/main/docs/LINUX-EN-INTEL.md
  https://t2linux.org/
EOF

echo ""
echo "✓  Preparación listada. Carpeta de trabajo: $WORK"
echo ""
