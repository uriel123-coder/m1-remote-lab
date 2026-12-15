#!/usr/bin/env bash
# Cómo dejar que OTRAS personas entren al lab (SSH + pantalla) con Tailscale.
set -euo pipefail

USER_NAME="${USER:-$(whoami)}"
LAN="$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || echo '')"
TS="$(/Applications/Tailscale.app/Contents/MacOS/Tailscale ip -4 2>/dev/null || tailscale ip -4 2>/dev/null || echo '')"
BEST="${TS:-${LAN:-IP_AQUI}}"

cat <<EOF

╔══════════════════════════════════════════════════════════╗
║  Invitar a más personas a tu lab M1Lab                   ║
╚══════════════════════════════════════════════════════════╝

Hay 2 capas de acceso:

1) RED — Tailscale (recomendado)
   • En https://login.tailscale.com/admin/machines
   • Invita usuarios a TU cola / organización (Invite user)
   • Cada persona instala Tailscale y entra con la invitación
   • Verán la Mac lab como un equipo en su lista

2) MAC LAB — permisos locales
   Ajustes → General → Compartir:
   • Inicio de sesión remoto (SSH) = ON
     → Agrega cada usuario macOS que pueda entrar
   • Compartir pantalla = ON
     → Agrega los mismos usuarios (o “solo estos usuarios”)
   • Administración remota = OFF (si choca con pantalla)

3) Cuenta en la Mac lab
   Si alguien no es tu mismo usuario, crea uno:
     Ajustes → Usuarios y grupos → Agregar usuario
   O comparten el usuario: ${USER_NAME}
   (menos seguro si son muchas personas)

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
TARJETA PARA COPIAR / MANDARLES
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Host SSH / pantalla: ${BEST}
Usuario: ${USER_NAME}
Contraseña: (la que acordaron / la de esa cuenta macOS)

Instalar Tailscale: https://tailscale.com/download
Luego:
  ssh ${USER_NAME}@${BEST}
  open vnc://${USER_NAME}@${BEST}

App cliente M1Lab:
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/apps/M1Lab/install-app.sh | M1LAB_ROLE=client M1LAB_HOST=${BEST} M1LAB_USER=${USER_NAME} bash

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Tip seguridad: mejor llaves SSH que contraseña compartida.
En la Mac de cada persona:
  ssh-keygen -t ed25519
  ssh-copy-id ${USER_NAME}@${BEST}

EOF

# Copiar tarjeta al portapapeles si se puede
CARD="Host: ${BEST}
Usuario: ${USER_NAME}
ssh ${USER_NAME}@${BEST}
open vnc://${USER_NAME}@${BEST}
Tailscale: https://tailscale.com/download
App: curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/apps/M1Lab/install-app.sh | M1LAB_ROLE=client M1LAB_HOST=${BEST} M1LAB_USER=${USER_NAME} bash"

printf '%s' "$CARD" | pbcopy 2>/dev/null && echo "✓  Tarjeta copiada al portapapeles." || true
open "x-apple.systempreferences:com.apple.Sharing-Settings.extension" 2>/dev/null || true
open "https://login.tailscale.com/admin/settings/user-management" 2>/dev/null || \
  open "https://login.tailscale.com/admin/machines" 2>/dev/null || true
