#!/usr/bin/env bash
# Anti-caché: siempre clona git y corre install-app.sh local (3.2 sin Swift/tkinter).
set -euo pipefail
export M1LAB_ROLE="${M1LAB_ROLE:-lab}"
export M1LAB_HOST="${M1LAB_HOST:-192.168.0.230}"
export M1LAB_USER="${M1LAB_USER:-${USER:-urielnakach}}"
TMP="$(mktemp -d)"
git clone --depth 1 https://github.com/uriel123-coder/m1-remote-lab.git "$TMP/m1"
bash "$TMP/m1/apps/M1Lab/install-app.sh"
rm -rf "$TMP"
