#!/usr/bin/env bash
# Mac LAB: enchufada, sin sueño, arranque tras corte, login automático.
# Ejecutar EN LA MAC LAB (Terminal), con la Mac enchufada al cargador.
set -euo pipefail

USER_NAME="$(whoami)"

echo ""
echo "╔════════════════════════════════════════════╗"
echo "║  Lab siempre listo (batería + login)       ║"
echo "╚════════════════════════════════════════════╝"
echo ""

echo "→ 1) Energía: nunca dormir (déjala ENCHUFADA)…"
sudo pmset -a sleep 0 disksleep 0 displaysleep 2 hibernatemode 0 standby 0
sudo pmset -c sleep 0 disksleep 0 displaysleep 2 womp 1
sudo pmset -a tcpkeepalive 1 powernap 0 autorestart 1
sudo pmset -a disablesleep 1 2>/dev/null || true
echo "✓  No se duerme; pantalla sí se apaga (ahorra batería y calor)."

echo ""
echo "→ 2) Estado de FileVault (cifrado de disco)…"
FV="$(fdesetup status 2>/dev/null || true)"
echo "   $FV"
if echo "$FV" | grep -qi 'On'; then
  echo ""
  echo "   FileVault está ON."
  echo "   Con FileVault, al apagarse la Mac pide contraseña ANTES de tener red."
  echo "   Desde la otra Mac NO se puede desbloquear ese paso."
  echo ""
  echo "   Para login automático y acceso siempre:"
  echo "     Ajustes → Privacidad y seguridad → FileVault → Desactivar"
  echo "   (El disco tarda un rato en descifrarse; luego sigue con el paso 3.)"
  open "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension" 2>/dev/null || true
else
  echo "✓  FileVault no bloquea el arranque."
fi

echo ""
echo "→ 3) Login automático (para que no pida contraseña al encender)…"
echo "   Ajustes → Usuarios y grupos → Iniciar sesión automáticamente como:"
echo "     $USER_NAME"
echo "   Si está gris: primero apaga FileVault (paso 2)."
open "x-apple.systempreferences:com.apple.Users-Groups-Settings.extension" 2>/dev/null || true

echo ""
echo "→ 4) Pantalla de bloqueo: no pedir contraseña al despertar el display…"
# Esto evita el candado local. SSH ya funciona aunque la pantalla esté bloqueada.
defaults -currentHost write com.apple.screensaver idleTime -int 0 2>/dev/null || true
defaults write com.apple.screensaver askForPassword -int 0 2>/dev/null || true
echo "   Revisa: Ajustes → Pantalla de bloqueo →"
echo "   «Pedir contraseña después de que se apague la pantalla» = Nunca"
open "x-apple.systempreferences:com.apple.Lock-Screen-Settings.extension" 2>/dev/null || true

echo ""
echo "→ 5) Batería (diagnóstico)…"
pmset -g batt 2>/dev/null || true
system_profiler SPPowerDataType 2>/dev/null | grep -E 'Cycle Count|Condition|Maximum Capacity|Charging|Connected' || true

cat <<EOF

Listo en energía. Faltan 2 clics tuyos (Apple no deja automatizarlos):

  1. FileVault OFF   (si estaba ON)
  2. Login automático de $USER_NAME

Y lo más importante para la batería vieja:
  DEJA ESTA MAC SIEMPRE ENCHUFADA AL CARGADOR.
  Si se queda sin luz, se apaga y hay que prenderla.

Comprobar:
  pmset -g
  fdesetup status

EOF
