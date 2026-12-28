#!/usr/bin/env bash
# Mac LAB: no dormir + sin pantalla de login al encender.
# Ejecutar EN LA MAC LAB. Pide la contraseña de ESA Mac (sudo + login).
set -euo pipefail

USER_NAME="$(whoami)"

echo ""
echo "╔════════════════════════════════════════════╗"
echo "║  Lab siempre listo · sin login al arrancar ║"
echo "╚════════════════════════════════════════════╝"
echo ""
echo "Usuario de esta Mac: $USER_NAME"
echo "Deja la Mac ENCHUFADA al cargador."
echo ""

# Pedir sudo una vez
sudo -v

echo "→ 1) Energía: nunca dormir…"
sudo pmset -a sleep 0 disksleep 0 displaysleep 2 hibernatemode 0 standby 0
sudo pmset -c sleep 0 disksleep 0 displaysleep 2 womp 1
sudo pmset -a tcpkeepalive 1 powernap 0 autorestart 1
sudo pmset -a disablesleep 1 2>/dev/null || true
echo "✓  Energía OK"

echo ""
echo "→ 2) FileVault…"
FV="$(fdesetup status 2>/dev/null || true)"
echo "   $FV"
if echo "$FV" | grep -qi 'FileVault is On'; then
  echo ""
  echo "FileVault está ON. Sin apagarlo, al encender pide clave ANTES de la red"
  echo "y el login automático no se puede activar."
  echo ""
  read -r -p "¿Apagar FileVault ahora? (s/n): " ANS
  if [[ "${ANS:-}" =~ ^[sSyY]$ ]]; then
    echo "Descifrando disco (puede tardar horas). No apagues la Mac."
    sudo fdesetup disable
    echo "✓  FileVault en proceso de apagado / apagado"
  else
    echo "!  Sin apagar FileVault no se puede quitar el login del arranque."
    open "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension" 2>/dev/null || true
  fi
else
  echo "✓  FileVault no bloquea el arranque"
fi

echo ""
echo "→ 3) Login automático (no pedir contraseña al encender)…"
FV2="$(fdesetup status 2>/dev/null || true)"
if echo "$FV2" | grep -qi 'FileVault is On'; then
  echo "!  FileVault sigue ON → no puedo activar login automático todavía."
  echo "   Cuando termine de descifrar, vuelve a correr este mismo comando."
else
  echo "Escribe la contraseña de inicio de sesión de $USER_NAME"
  echo "(la misma que usas al prender la Mac; no se muestra al teclear)"
  read -r -s -p "Contraseña: " LOGIN_PASS
  echo ""
  if [[ -z "${LOGIN_PASS}" ]]; then
    echo "!  Contraseña vacía; no activé login automático."
  else
    set +e
    sudo sysadminctl -autologin set -userName "$USER_NAME" -password "$LOGIN_PASS" 2>/tmp/m1lab-autologin.err
    RC=$?
    set -e
    LOGIN_PASS=""
    if [[ $RC -eq 0 ]]; then
      echo "✓  Login automático activado para $USER_NAME"
    else
      echo "!  sysadminctl falló. Intento método alterno…"
      cat /tmp/m1lab-autologin.err 2>/dev/null || true
      # Fallback: autoLoginUser (sin kcpassword a veces no basta; abrimos Ajustes)
      sudo defaults write /Library/Preferences/com.apple.loginwindow autoLoginUser "$USER_NAME" 2>/dev/null || true
      open "x-apple.systempreferences:com.apple.Users-Groups-Settings.extension" 2>/dev/null || true
      echo "   Si no quedó: Ajustes → Usuarios y grupos → Iniciar sesión automáticamente"
    fi
  fi
fi

echo ""
echo "→ 4) No pedir contraseña al apagar la pantalla…"
defaults -currentHost write com.apple.screensaver idleTime -int 0 2>/dev/null || true
defaults write com.apple.screensaver askForPassword -int 0 2>/dev/null || true
defaults write com.apple.screensaver askForPasswordDelay -int 0 2>/dev/null || true
# macOS reciente
defaults write com.apple.loginwindow DisableScreenLock -bool true 2>/dev/null || true
echo "✓  Candado de pantalla suavizado (si macOS lo permite)"

echo ""
echo "→ 5) Estado batería…"
pmset -g batt 2>/dev/null || true

AL="$(defaults read /Library/Preferences/com.apple.loginwindow autoLoginUser 2>/dev/null || true)"
echo ""
echo "Comprobación:"
echo "  FileVault: $(fdesetup status 2>/dev/null | tr '\n' ' ')"
echo "  Login automático: ${AL:-"(aún no) — vuelve a correr si FileVault estaba ON"}"
echo ""
echo "Listo. Reinicia una vez para probar: al encender debe entrar solo,"
echo "sin pantalla de contraseña. Deja la Mac enchufada."
echo ""
