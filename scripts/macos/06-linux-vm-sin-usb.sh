#!/usr/bin/env bash
# Linux con escritorio SIN USB físico: UTM + ISO Ubuntu (virtual).
set -euo pipefail

echo ""
echo "╔══════════════════════════════════════════════════════════╗"
echo "║  Linux + pantalla SIN USB (VM en macOS con UTM)          ║"
echo "╚══════════════════════════════════════════════════════════╝"
echo ""

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "Esto se corre en macOS."
  exit 1
fi

WORK="$HOME/m1lab-linux-vm"
mkdir -p "$WORK"
cd "$WORK"

echo "Hay miles de distros. Sin USB físico, lo práctico es una VM."
echo "Recomendado en tu Mac Intel (poca RAM): Xubuntu o Ubuntu Desktop."
echo ""

# Homebrew
if ! command -v brew >/dev/null 2>&1; then
  echo "→ Instalando Homebrew…"
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  [[ -x /usr/local/bin/brew ]] && eval "$(/usr/local/bin/brew shellenv)"
  [[ -x /opt/homebrew/bin/brew ]] && eval "$(/opt/homebrew/bin/brew shellenv)"
else
  eval "$(brew shellenv 2>/dev/null || true)"
fi

echo "→ Instalando UTM (máquina virtual con ventana)…"
brew install --cask utm || {
  echo "Abre https://mac.getutm.app/ e instala UTM a mano."
  open "https://mac.getutm.app/" 2>/dev/null || true
}

echo ""
echo "→ Descargando ISO liviana (Xubuntu 24.04) — tiene escritorio, gasta menos RAM…"
ISO_NAME="xubuntu-24.04.2-desktop-amd64.iso"
ISO_URL="https://cdimage.ubuntu.com/xubuntu/releases/24.04/release/${ISO_NAME}"
# Fallback mirror list / nombre puede cambiar de punto; si falla, abrimos la página.
if [[ ! -f "$WORK/$ISO_NAME" ]]; then
  if curl -fL --retry 3 -o "$WORK/$ISO_NAME.partial" "$ISO_URL"; then
    mv "$WORK/$ISO_NAME.partial" "$WORK/$ISO_NAME"
    echo "✓  ISO en $WORK/$ISO_NAME"
  else
    rm -f "$WORK/$ISO_NAME.partial"
    echo "!  No se pudo bajar esa URL (el nombre del ISO cambia a veces)."
    echo "   Abriendo la página de Xubuntu — descarga el Desktop amd64:"
    open "https://xubuntu.org/download/" 2>/dev/null || true
    open "https://cdimage.ubuntu.com/xubuntu/releases/24.04/release/" 2>/dev/null || true
  fi
else
  echo "✓  Ya tienes $WORK/$ISO_NAME"
fi

open -a UTM 2>/dev/null || true

cat <<EOF

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Qué hacer en UTM (2 minutos de clics)
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

1. UTM → Create a New Virtual Machine → Virtualize → Linux
2. Browse → elige el ISO:
     $WORK/$ISO_NAME
   (o el .iso que bajaste de Xubuntu/Ubuntu)
3. RAM: 2048–3072 MB (en Mac de 8 GB no pongas más de 3 GB)
4. Disco: 40 GB+
5. Start → instala Xubuntu DENTRO de la ventana (como un PC normal)
6. Cuando termine, quita el ISO del lector de la VM y reinicia la VM

SSH desde tu otra Mac hacia el Linux de la VM:
  • En la VM:  sudo apt update && sudo apt install -y openssh-server
  • Anota la IP (ip a) o instala Tailscale también dentro de la VM
  • Desde tu PC: ssh usuario@IP

Si más adelante quieres Linux EN EL DISCO (sin VM), ahí sí USB:
  https://github.com/uriel123-coder/m1-remote-lab/blob/main/docs/LINUX-EN-INTEL.md

Guía: https://github.com/uriel123-coder/m1-remote-lab/blob/main/docs/LINUX-CON-PANTALLA-SIN-USB.md

EOF
