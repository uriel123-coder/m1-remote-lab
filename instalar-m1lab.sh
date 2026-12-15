#!/usr/bin/env bash
# Instalador único anti-caché: clona el repo y compila M1Lab AppKit (Swift).
# Uso en el LAB:
#   curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/instalar-m1lab.sh | bash
set -euo pipefail

export M1LAB_ROLE="${M1LAB_ROLE:-lab}"
export M1LAB_HOST="${M1LAB_HOST:-192.168.0.230}"
export M1LAB_USER="${M1LAB_USER:-${USER:-urielnakach}}"

REPO="https://github.com/uriel123-coder/m1-remote-lab.git"
TMP="$(mktemp -d)"
echo "→ Clonando m1-remote-lab (fuente real, no raw cache)…"
git clone --depth 1 --branch main "$REPO" "$TMP/m1-remote-lab"
cd "$TMP/m1-remote-lab"
echo "→ Commit: $(git rev-parse --short HEAD)"
echo "→ Archivo local install-app.sh:"
head -n 8 apps/M1Lab/install-app.sh
bash apps/M1Lab/install-app.sh
rm -rf "$TMP"
