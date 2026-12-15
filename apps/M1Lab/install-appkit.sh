#!/usr/bin/env bash
# Nombre NUEVO para evitar caché de raw.githubusercontent.com del install-app.sh viejo.
# Redirige al instalador AppKit del repo clonado.
set -euo pipefail
export M1LAB_ROLE="${M1LAB_ROLE:-lab}"
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/instalar-m1lab.sh | bash
