#!/usr/bin/env bash
# Instala Ollama (IA local open source) + modelos livianos para 8 GB
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

header "Linux: Ollama (IA open source local)"

[[ "$(detect_os)" == "linux" ]] || die "Solo en Linux."
need_root

ensure_state_dir
skip_if_done "linux-ollama" && exit 0

need_cmd curl

if ! command -v ollama >/dev/null 2>&1; then
  info "Instalando Ollama (detecta arm64/amd64 solo)…"
  curl -fsSL https://ollama.com/install.sh | sh
else
  ok "Ollama ya instalado: $(ollama -v 2>/dev/null || true)"
fi

systemctl enable --now ollama 2>/dev/null || true

# Esperar API
for i in 1 2 3 4 5 6 7 8 9 10; do
  if curl -fsS http://127.0.0.1:11434/api/tags >/dev/null 2>&1; then
    break
  fi
  sleep 1
done

TARGET_USER="${SUDO_USER:-${M1LAB_USER:-lab}}"
# Modelos default livianos (override con M1LAB_OLLAMA_MODELS="a b")
MODELS="${M1LAB_OLLAMA_MODELS:-llama3.2:1b qwen2.5:1.5b}"

if [[ "${M1LAB_OLLAMA_PULL:-1}" == "1" ]]; then
  for m in $MODELS; do
    info "Pull modelo: $m"
    # pull como usuario normal si existe
    if id "$TARGET_USER" >/dev/null 2>&1; then
      sudo -u "$TARGET_USER" -H ollama pull "$m" || ollama pull "$m" || warn "Falló pull $m"
    else
      ollama pull "$m" || warn "Falló pull $m"
    fi
  done
fi

cat >/etc/m1-remote-lab/OLLAMA.txt <<EOF
Ollama listo en http://127.0.0.1:11434
Modelos: $MODELS
Uso: ollama run llama3.2:1b
Desde otra Mac: ssh -L 11434:127.0.0.1:11434 m1-lab
Docs: docs/IA-OPENSOURCE.md
EOF

ok "Ollama listo"
info "Prueba: ollama run llama3.2:1b"
info "Docs: docs/IA-OPENSOURCE.md"
mark_done "linux-ollama"
