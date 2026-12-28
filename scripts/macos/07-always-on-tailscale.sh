#!/usr/bin/env bash
# En la Mac LAB: no dormir + Tailscale al iniciar sesión.
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

[[ "$(detect_os)" == "macos" ]] || die "Solo macOS (en la Mac lab)."

header "Always-on + Tailscale al login"

echo "→ Energía: no dormir en corriente…"
sudo pmset -a sleep 0 displaysleep 2 disksleep 0 hibernatemode 0 standby 0 2>/dev/null || true
sudo pmset -c sleep 0 displaysleep 2 disksleep 0 womp 1 2>/dev/null || true
sudo pmset -a tcpkeepalive 1 powernap 0 autorestart 1 2>/dev/null || true
# Evitar que se apague por inactividad agresiva
sudo pmset -a disablesleep 1 2>/dev/null || true
ok "pmset aplicado (déjala enchufada)."

echo "→ LaunchAgent: abrir Tailscale al iniciar sesión…"
LAUNCH_DIR="$HOME/Library/LaunchAgents"
mkdir -p "$LAUNCH_DIR"
PLIST="$LAUNCH_DIR/com.m1lab.tailscale.plist"
cat >"$PLIST" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>com.m1lab.tailscale</string>
  <key>ProgramArguments</key>
  <array>
    <string>/usr/bin/open</string>
    <string>-a</string>
    <string>Tailscale</string>
  </array>
  <key>RunAtLoad</key>
  <true/>
  <key>StartInterval</key>
  <integer>300</integer>
</dict>
</plist>
EOF
launchctl unload "$PLIST" 2>/dev/null || true
launchctl load "$PLIST" 2>/dev/null || launchctl bootstrap "gui/$(id -u)" "$PLIST" 2>/dev/null || true
ok "Tailscale se abrirá al login (y cada ~5 min si hace falta)."

if [[ -d /Applications/Tailscale.app ]]; then
  open -a Tailscale 2>/dev/null || true
fi

cat <<'EOF'

Notas:
  • No se puede impedir al 100% que alguien cierre Tailscale a mano.
  • Sí: al reiniciar / login vuelve a abrirse.
  • Deja la Mac ENCHUFADA; con batería macOS puede limitar.
  • Tapa cerrada: suele seguir si está enchufada y “despertar por red” (womp) está on.

EOF

mark_done "macos-always-on-tailscale"
ok "Listo."
