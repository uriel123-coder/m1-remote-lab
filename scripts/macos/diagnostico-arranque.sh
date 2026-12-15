#!/usr/bin/env bash
# Diagnóstico de arranque dual (macOS ↔ Asahi) — no necesita iCloud.
set -euo pipefail

echo "=============================================="
echo "  m1-remote-lab — diagnóstico de arranque"
echo "=============================================="
echo ""

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "Esto se ejecuta en macOS (la Mac M1), no en Linux."
  exit 1
fi

echo "==> 1) ¿Hay volúmenes Asahi / Fedora / Linux?"
echo ""
LIST="$(diskutil list 2>/dev/null || true)"
echo "$LIST"
echo ""

FOUND=0
if echo "$LIST" | grep -Eiq 'asahi|fedora|linux|m1n1'; then
  FOUND=1
  echo "OK: parece haber partición/volumen relacionado con Asahi o Fedora."
else
  echo "NO encontrado: no hay nombres Asahi/Fedora/Linux en diskutil."
  echo "    → Asahi probablemente NO terminó de instalarse."
fi

echo ""
echo "==> 2) Volúmenes montados (por si Asahi aparece con otro nombre)"
df -h 2>/dev/null | head -n 40 || true
ls /Volumes 2>/dev/null || true

echo ""
echo "==> 3) iCloud / Apple ID"
echo "    iCloud NO es necesario para el menú de discos ni para Asahi."
echo "    Si Ajustes te pide iCloud y falla, ignóralo por ahora."
if command -v defaults >/dev/null 2>&1; then
  # Solo indica si hay cuenta configurada; no imprime datos sensibles de más.
  ACCOUNT="$(defaults read MobileMeAccounts Accounts 2>/dev/null | head -n 5 || true)"
  if [[ -n "${ACCOUNT}" ]]; then
    echo "    Parece haber alguna cuenta de Apple configurada en este macOS."
  else
    echo "    No se detectó cuenta MobileMe/iCloud en defaults (normal si no iniciaste sesión)."
  fi
fi

echo ""
echo "==> 4) Abriendo Disco de arranque…"
open /System/Library/PreferencePanes/StartupDisk.prefPane 2>/dev/null \
  || open "x-apple.systempreferences:com.apple.Startup-Disk-Settings" 2>/dev/null \
  || open "x-apple.systempreferences:com.apple.settings.Storage" 2>/dev/null \
  || true

echo ""
echo "=============================================="
echo "  Qué hacer ahora"
echo "=============================================="
if [[ "$FOUND" -eq 1 ]]; then
  cat <<'EOF'
1. En "Disco de arranque", elige Fedora / Asahi / Linux.
2. Pulsa Reiniciar.
3. Cuando estés en Linux:
   curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/bootstrap.sh | bash
EOF
else
  cat <<'EOF'
1. Instala Asahi (espera a que TERMINE):
   curl -fsSL https://alx.sh | sh
2. Elige Fedora Asahi Remix Minimal o Server.
3. Reinicia cuando te lo pida.
4. Vuelve a correr este diagnóstico, o usa Disco de arranque → Fedora.
5. En Linux:
   curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/bootstrap.sh | bash

Guía: https://github.com/uriel123-coder/m1-remote-lab/blob/main/docs/NO-APARECE-DISCOS.md
EOF
fi
echo ""
