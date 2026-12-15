#!/usr/bin/env bash
# Mini lanzador en TU Mac de trabajo: terminal SSH + pantalla VNC + cheques.
# Uso:
#   M1LAB_HOST=100.x.x.x M1LAB_USER=urielnakach ./m1lab-rapido.sh
# o después de cliente-bootstrap (lee ~/.m1lab/config si existe).
set -euo pipefail

CONFIG="${M1LAB_CONFIG:-$HOME/.m1lab/config}"
if [[ -f "$CONFIG" ]]; then
  # shellcheck disable=SC1090
  source "$CONFIG"
fi

HOST="${M1LAB_HOST:-${host:-}}"
USER_NAME="${M1LAB_USER:-${user:-urielnakach}}"

if [[ -z "$HOST" ]]; then
  read -r -p "IP del lab (100.x o 192.168.x): " HOST
fi

mkdir -p "$HOME/.m1lab"
cat >"$HOME/.m1lab/config" <<EOF
host=$HOST
user=$USER_NAME
M1LAB_HOST=$HOST
M1LAB_USER=$USER_NAME
EOF

# También exportables
export M1LAB_HOST="$HOST"
export M1LAB_USER="$USER_NAME"

ts_ok() {
  if ! command -v tailscale >/dev/null 2>&1 && [[ ! -d /Applications/Tailscale.app ]]; then
    return 1
  fi
  local ip
  ip="$(/Applications/Tailscale.app/Contents/MacOS/Tailscale ip -4 2>/dev/null || tailscale ip -4 2>/dev/null || true)"
  [[ -n "$ip" ]]
}

ensure_tailscale() {
  if [[ -d /Applications/Tailscale.app ]]; then
    open -a Tailscale 2>/dev/null || true
  fi
  if ! ts_ok; then
    echo ""
    echo "⚠  Tailscale no tiene IP. Abre Tailscale → Log in (misma cuenta que el lab)."
    open -a Tailscale 2>/dev/null || open "https://tailscale.com/download/mac" 2>/dev/null || true
    echo "Cuando esté conectado, vuelve a este menú."
    echo ""
  else
    echo "✓  Tailscale OK"
  fi
}

ssh_term() {
  ensure_tailscale
  echo "→ SSH: $USER_NAME@$HOST"
  # Preferir Terminal.app con perfil claro
  osascript <<EOF 2>/dev/null || ssh -t "$USER_NAME@$HOST"
tell application "Terminal"
  activate
  do script "ssh -t ${USER_NAME}@${HOST}"
end tell
EOF
}

open_screen() {
  ensure_tailscale
  echo "→ Pantalla VNC: vnc://$HOST"
  open "vnc://${USER_NAME}@${HOST}"
}

both() {
  open_screen
  sleep 1
  ssh_term
}

status() {
  echo "Host:   $HOST"
  echo "User:   $USER_NAME"
  echo -n "Ping:   "
  ping -c 1 -W 2000 "$HOST" >/dev/null 2>&1 && echo OK || echo FALLA
  echo -n "SSH:    "
  nc -z -G 3 "$HOST" 22 >/dev/null 2>&1 && echo "puerto 22 abierto" || echo "22 cerrado / sin red"
  echo -n "VNC:    "
  nc -z -G 3 "$HOST" 5900 >/dev/null 2>&1 && echo "puerto 5900 abierto" || echo "5900 cerrado (¿Compartir pantalla OFF?)"
  ensure_tailscale
}

install_dock_alias() {
  local dest="$HOME/Applications/M1Lab Rapido.command"
  mkdir -p "$HOME/Applications"
  cat >"$dest" <<EOF
#!/bin/bash
export M1LAB_HOST="$HOST"
export M1LAB_USER="$USER_NAME"
exec bash "$HOME/.m1lab/m1lab-rapido.sh"
EOF
  cp "$(cd "$(dirname "$0")" && pwd)/m1lab-rapido.sh" "$HOME/.m1lab/m1lab-rapido.sh"
  chmod +x "$dest" "$HOME/.m1lab/m1lab-rapido.sh"
  echo "✓  Atajo: $dest  (doble clic o arrástralo al Dock)"
  open "$HOME/Applications"
}

while true; do
  echo ""
  echo "╔══════════════════════════════════════╗"
  echo "║  M1Lab rápido  →  $USER_NAME@$HOST"
  echo "╚══════════════════════════════════════╝"
  echo "  1) Terminal SSH"
  echo "  2) Ver pantalla (macOS)"
  echo "  3) Las DOS (pantalla + terminal)"
  echo "  4) Estado / comprobar"
  echo "  5) Abrir / revisar Tailscale"
  echo "  6) Crear atajo en Aplicaciones (doble clic)"
  echo "  0) Salir"
  echo ""
  read -r -p "Elige: " c || exit 0
  case "$c" in
    1) ssh_term ;;
    2) open_screen ;;
    3) both ;;
    4) status ;;
    5) ensure_tailscale; open -a Tailscale 2>/dev/null || true ;;
    6) install_dock_alias ;;
    0) exit 0 ;;
    *) echo "Opción inválida" ;;
  esac
done
