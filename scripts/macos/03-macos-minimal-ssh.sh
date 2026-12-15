#!/usr/bin/env bash
# Alternativa SIN Asahi: deja macOS, pero lo deja usable por SSH
# con el mínimo de servicios. Útil si no quieres reparticionar.
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

header "Alternativa: macOS mínimo + SSH (sin Linux)"

[[ "$(detect_os)" == "macos" ]] || die "Este script solo corre en macOS."

ensure_state_dir
skip_if_done "macos-minimal-ssh" && exit 0

cat <<'EOF'
Esto NO instala Linux. Solo:

  • Activa Remote Login (sshd)
  • Configura llaves SSH si las tienes
  • Reduce sleep / power nap para que quede “siempre prendida”
  • Opcional: Homebrew + Docker Desktop / Colima

EOF

confirm "¿Configurar SSH en macOS ahora?" || die "Abortado."

info "Activando Remote Login (sshd)…"
# Preferir launchctl / systemsetup con TTY; en macOS recientes a veces pide GUI
if systemsetup -getremotelogin 2>/dev/null | grep -qi "On"; then
  ok "Remote Login ya estaba On"
else
  info "sudo: activando Remote Login (escribe contraseña si la pide)…"
  if ! sudo systemsetup -setremotelogin on </dev/tty 2>/dev/null; then
    sudo systemsetup -setremotelogin on || {
      warn "systemsetup falló. Actívalo a mano:"
      warn "  Ajustes → General → Compartir → Inicio de sesión remoto = ON"
      open "x-apple.systempreferences:com.apple.preferences.sharing" 2>/dev/null || true
    }
  fi
fi
ok "Remote Login activo (o actívalo en Compartir si falló)"

# Usuario actual
USER_NAME="$(whoami)"
info "Usuario SSH: $USER_NAME"

# Autorizar llave pública si se pasa por env
if [[ -n "${SSH_PUBLIC_KEY:-}" ]]; then
  mkdir -p "$HOME/.ssh"
  chmod 700 "$HOME/.ssh"
  append_once "$HOME/.ssh/authorized_keys" "$SSH_PUBLIC_KEY"
  chmod 600 "$HOME/.ssh/authorized_keys"
  ok "Llave pública agregada a authorized_keys"
else
  warn "No hay SSH_PUBLIC_KEY en el entorno."
  info "Desde tu otra PC genera: ssh-keygen -t ed25519"
  info "Luego: SSH_PUBLIC_KEY=\"\$(cat ~/.ssh/id_ed25519.pub)\" $0"
fi

info "Ajustando energía para que no se duerma en AC…"
# En Mac Apple Silicon / Intel modernos
sudo pmset -a sleep 0 displaysleep 10 disksleep 0 2>/dev/null || true
sudo pmset -c sleep 0 displaysleep 10 disksleep 0 2>/dev/null || true
sudo pmset -a tcpkeepalive 1 2>/dev/null || true
sudo pmset -a powernap 0 2>/dev/null || true
ok "pmset ajustado (conectada a corriente)"

# Firewall: permitir sshd
if command -v /usr/libexec/ApplicationFirewall/socketfilterfw >/dev/null 2>&1; then
  sudo /usr/libexec/ApplicationFirewall/socketfilterfw --add /usr/sbin/sshd 2>/dev/null || true
  sudo /usr/libexec/ApplicationFirewall/socketfilterfw --unblockapp /usr/sbin/sshd 2>/dev/null || true
fi

IP_LIST="$(ifconfig 2>/dev/null | awk '/inet / && $2 != "127.0.0.1" {print $2}' | head -5 || true)"
header "Conexión"
info "Usuario: $USER_NAME"
info "IPs locales:"
printf '%s\n' "$IP_LIST"
info "Prueba desde tu PC:  ssh ${USER_NAME}@<IP>"

mark_done "macos-minimal-ssh"
ok "macOS listo para SSH. Para Linux (más RAM libre): ./install.sh --phase asahi"
