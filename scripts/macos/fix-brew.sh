#!/usr/bin/env bash
# Instala / repara Homebrew en macOS Intel o Apple Silicon.
set -euo pipefail

echo "→ Comprobando Command Line Tools…"
if ! xcode-select -p >/dev/null 2>&1; then
  echo "Faltan. Abriendo instalador — cuando termine, vuelve a correr este script."
  xcode-select --install || true
  exit 0
fi
echo "✓  CLT OK: $(xcode-select -p)"

export PATH="/usr/local/bin:/opt/homebrew/bin:/usr/local/Homebrew/bin:$PATH"

if [[ -x /usr/local/bin/brew ]] || [[ -x /opt/homebrew/bin/brew ]]; then
  [[ -x /usr/local/bin/brew ]] && eval "$(/usr/local/bin/brew shellenv)"
  [[ -x /opt/homebrew/bin/brew ]] && eval "$(/opt/homebrew/bin/brew shellenv)"
  echo "✓  Ya hay brew: $(command -v brew)"
  brew --version
  exit 0
fi

echo "→ Instalando Homebrew…"
NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

export PATH="/usr/local/bin:/opt/homebrew/bin:$PATH"
if [[ -x /usr/local/bin/brew ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
  echo 'eval "$(/usr/local/bin/brew shellenv)"' >>"$HOME/.zprofile"
elif [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
  echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >>"$HOME/.zprofile"
else
  echo "✗  Sigue sin brew. Pega la salida de:"
  echo "   ls -la /usr/local/bin/brew /opt/homebrew/bin/brew 2>&1"
  exit 1
fi

echo "✓  brew listo: $(command -v brew)"
brew --version
echo ""
echo "Siguiente:"
echo "  curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/bootstrap.sh -o /tmp/m1lab.sh && bash /tmp/m1lab.sh"
