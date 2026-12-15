#!/usr/bin/env bash
# Instala M1 Server (lab) o M1 Control (client) según M1LAB_ROLE.
set -euo pipefail
if [[ -z "${M1LAB_ROLE:-}" ]]; then
  echo "Define el rol antes:"
  echo "  export M1LAB_ROLE=lab      # Mac servidor"
  echo "  export M1LAB_ROLE=client   # Mac de trabajo"
  exit 1
fi
export M1LAB_HOST="${M1LAB_HOST:-192.168.0.230}"
export M1LAB_USER="${M1LAB_USER:-${USER:-urielnakach}}"
TMP="$(mktemp -d)"
git clone --depth 1 https://github.com/uriel123-coder/m1-remote-lab.git "$TMP/m1"
bash "$TMP/m1/apps/M1Lab/install-app.sh"
rm -rf "$TMP"
