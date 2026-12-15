#!/usr/bin/env bash
# macOS: Remote Login (SSH) + energía always-on. Sin Linux.
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

header "macOS: SSH (Remote Login) + no dormir"

[[ "$(detect_os)" == "macos" ]] || die "Este script solo corre en macOS."

ensure_state_dir
if is_done "macos-minimal-ssh" && [[ "${FORCE:-0}" != "1" ]]; then
  info "Saltando macos-minimal-ssh (ya ejecutado). Usa FORCE=1 para forzar."
  exit 0
fi

confirm "¿Configurar SSH en macOS ahora?" || die "Abortado."

info "Activando Remote Login (sshd)…"
# Nunca dejar que un fallo de systemsetup mate el script (set -e + pipefail)
RL_OUT="$(systemsetup -getremotelogin 2>/dev/null || sudo systemsetup -getremotelogin 2>/dev/null || true)"
if echo "$RL_OUT" | grep -qi "On"; then
  ok "Remote Login ya estaba On"
else
  info "Activando Inicio de sesión remoto (puede pedir contraseña)…"
  if sudo systemsetup -setremotelogin on 2>/dev/null; then
    ok "Remote Login activado con systemsetup"
  else
    warn "systemsetup no pudo (normal en macOS recientes)."
    warn "Ábrelo a mano: Ajustes → General → Compartir → Inicio de sesión remoto = ON"
    open "x-apple.systempreferences:com.apple.Sharing-Settings.extension" 2>/dev/null \
      || open "x-apple.systempreferences:com.apple.preferences.sharing" 2>/dev/null \
      || true
  fi
fi

USER_NAME="$(whoami)"
info "Usuario SSH: $USER_NAME"

if [[ -n "${SSH_PUBLIC_KEY:-}" ]]; then
  mkdir -p "$HOME/.ssh"
  chmod 700 "$HOME/.ssh"
  touch "$HOME/.ssh/authorized_keys"
  chmod 600 "$HOME/.ssh/authorized_keys"
  if ! grep -qxF "$SSH_PUBLIC_KEY" "$HOME/.ssh/authorized_keys" 2>/dev/null; then
    echo "$SSH_PUBLIC_KEY" >>"$HOME/.ssh/authorized_keys"
  fi
  ok "Llave pública en authorized_keys"
else
  warn "No hay SSH_PUBLIC_KEY; podrás entrar con contraseña de macOS si Remote Login lo permite."
fi

info "Ajustando energía (no dormir en corriente)…"
sudo pmset -a sleep 0 displaysleep 10 disksleep 0 2>/dev/null || true
sudo pmset -c sleep 0 displaysleep 10 disksleep 0 2>/dev/null || true
sudo pmset -a tcpkeepalive 1 2>/dev/null || true
sudo pmset -a powernap 0 2>/dev/null || true
ok "pmset ajustado"

if command -v /usr/libexec/ApplicationFirewall/socketfilterfw >/dev/null 2>&1; then
  sudo /usr/libexec/ApplicationFirewall/socketfilterfw --add /usr/sbin/sshd 2>/dev/null || true
  sudo /usr/libexec/ApplicationFirewall/socketfilterfw --unblockapp /usr/sbin/sshd 2>/dev/null || true
fi

IP_LIST="$(ifconfig 2>/dev/null | awk '/inet / && $2 != "127.0.0.1" {print $2}' | head -5 || true)"
header "SSH"
info "Usuario: $USER_NAME"
info "IPs: $IP_LIST"
info "Prueba: ssh ${USER_NAME}@<IP>"

mark_done "macos-minimal-ssh"
ok "Paso SSH terminado."
