#!/usr/bin/env bash
# m1-remote-lab — script principal
# Orquesta la conversión de una Mac M1 abandonada en lab remoto por SSH.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib/detect.sh
source "$ROOT/scripts/lib/detect.sh"

usage() {
  cat <<'EOF'
m1-remote-lab — convierte tu Mac M1 en un servidor remoto (SSH) low-RAM

Uso:
  ./install.sh                     # detecta OS y guía el flujo
  ./install.sh --phase asahi       # macOS: preparar + lanzar Asahi
  ./install.sh --phase macos-ssh   # macOS: solo SSH mínimo (sin Linux)
  ./install.sh --phase linux       # Linux/Asahi: instalar TODO el stack
  ./install.sh --phase verify      # verificar servicios
  ./install.sh --step <nombre>     # un solo paso
  ./install.sh --list              # listar pasos
  ./install.sh --help

Variables útiles:
  YES=1                 no preguntar confirmaciones
  FORCE=1               re-ejecutar pasos ya hechos
  SSH_PUBLIC_KEY='...'  llave pública a instalar en el servidor
  TS_AUTHKEY='...'      auth key de Tailscale (headless)
  M1LAB_HOSTNAME=m1lab  hostname en Linux
  M1LAB_USER=lab        usuario a crear/usar
  M1LAB_HOST=100.x.x.x  (solo cliente) IP del lab
  M1LAB_ALIAS=m1-lab    (solo cliente) alias en ~/.ssh/config

Pasos Linux (en orden):
  base, ssh, docker, tailscale, devtools, lowram, always-on, verify

Ejemplos:
  # En la Mac, aún con macOS — instalar Asahi:
  ./install.sh --phase asahi

  # Después del reboot a Fedora Asahi (como root/sudo):
  sudo SSH_PUBLIC_KEY="$(cat ~/mi.pub)" ./install.sh --phase linux

  # En TU PC:
  M1LAB_HOST=100.64.0.2 M1LAB_USER=lab ./scripts/client/setup-ssh-config.sh
EOF
}

run_step() {
  local script="$1"
  if [[ ! -f "$script" ]]; then
    die "No existe: $script"
  fi
  chmod +x "$script"
  # shellcheck disable=SC2086
  bash "$script"
}

list_steps() {
  cat <<'EOF'
macOS:
  prepare      scripts/macos/01-prepare-disk.sh
  asahi        scripts/macos/02-install-asahi.sh
  macos-ssh    scripts/macos/03-macos-minimal-ssh.sh

Linux:
  base         scripts/linux/10-base-system.sh
  ssh          scripts/linux/11-ssh-server.sh
  docker       scripts/linux/12-docker.sh
  tailscale    scripts/linux/13-tailscale.sh
  devtools     scripts/linux/14-devtools.sh
  lowram       scripts/linux/15-low-ram-tune.sh
  always-on    scripts/linux/16-always-on.sh
  verify       scripts/linux/17-verify.sh

Cliente (tu PC):
  client-ssh   scripts/client/setup-ssh-config.sh
EOF
}

phase_asahi() {
  header "Fase Asahi (desde macOS)"
  run_step "$ROOT/scripts/macos/01-prepare-disk.sh"
  run_step "$ROOT/scripts/macos/02-install-asahi.sh"
}

phase_macos_ssh() {
  header "Fase macOS SSH mínimo"
  run_step "$ROOT/scripts/macos/03-macos-minimal-ssh.sh"
}

phase_linux() {
  header "Fase Linux completa (lab remoto)"
  [[ "$(detect_os)" == "linux" ]] || die "Esta fase debe correrse YA dentro de Linux/Asahi."
  # Los scripts de sistema necesitan root; re-ejecutar con sudo si hace falta
  if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
    info "Re-lanzando con sudo…"
    exec sudo --preserve-env=YES,FORCE,SSH_PUBLIC_KEY,TS_AUTHKEY,M1LAB_HOSTNAME,M1LAB_USER,M1LAB_STATE_DIR \
      "$ROOT/install.sh" --phase linux
  fi

  run_step "$ROOT/scripts/linux/10-base-system.sh"
  run_step "$ROOT/scripts/linux/11-ssh-server.sh"
  run_step "$ROOT/scripts/linux/12-docker.sh"
  run_step "$ROOT/scripts/linux/13-tailscale.sh"
  run_step "$ROOT/scripts/linux/14-devtools.sh"
  run_step "$ROOT/scripts/linux/15-low-ram-tune.sh"
  run_step "$ROOT/scripts/linux/16-always-on.sh"
  run_step "$ROOT/scripts/linux/17-verify.sh"

  header "Listo"
  ok "Tu Mac M1 ya es un lab remoto low-RAM."
  info "En tu PC: M1LAB_HOST=<ip> M1LAB_USER=<user> ./scripts/client/setup-ssh-config.sh"
  info "Docs: docs/CURSOR-CLAUDE-CODEX.md"
}

phase_verify() {
  if [[ "$(detect_os)" == "linux" ]]; then
    if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
      exec sudo --preserve-env=YES,FORCE,M1LAB_STATE_DIR "$ROOT/install.sh" --phase verify
    fi
    run_step "$ROOT/scripts/linux/17-verify.sh"
  else
    print_platform_report
    warn "verify completo solo aplica en Linux; en macOS revisa Remote Login."
  fi
}

run_named_step() {
  local name="$1"
  case "$name" in
    prepare)   run_step "$ROOT/scripts/macos/01-prepare-disk.sh" ;;
    asahi)     run_step "$ROOT/scripts/macos/02-install-asahi.sh" ;;
    macos-ssh) run_step "$ROOT/scripts/macos/03-macos-minimal-ssh.sh" ;;
    base)      run_step "$ROOT/scripts/linux/10-base-system.sh" ;;
    ssh)       run_step "$ROOT/scripts/linux/11-ssh-server.sh" ;;
    docker)    run_step "$ROOT/scripts/linux/12-docker.sh" ;;
    tailscale) run_step "$ROOT/scripts/linux/13-tailscale.sh" ;;
    devtools)  run_step "$ROOT/scripts/linux/14-devtools.sh" ;;
    lowram)    run_step "$ROOT/scripts/linux/15-low-ram-tune.sh" ;;
    always-on) run_step "$ROOT/scripts/linux/16-always-on.sh" ;;
    verify)    run_step "$ROOT/scripts/linux/17-verify.sh" ;;
    client-ssh) run_step "$ROOT/scripts/client/setup-ssh-config.sh" ;;
    *) die "Paso desconocido: $name (usa --list)" ;;
  esac
}

auto_guide() {
  print_platform_report
  local os
  os="$(detect_os)"
  case "$os" in
    macos)
      cat <<'EOF'

Estás en macOS. Elige camino:

  A) Linux Asahi (recomendado, menos RAM):
       ./install.sh --phase asahi

  B) Quedarte en macOS solo con SSH:
       ./install.sh --phase macos-ssh

EOF
      if confirm "¿Ir por Asahi Linux (A)?"; then
        phase_asahi
      else
        phase_macos_ssh
      fi
      ;;
    linux)
      cat <<'EOF'

Estás en Linux. Se instalará el stack completo del lab remoto:
  base → ssh → docker → tailscale → devtools → lowram → always-on → verify

EOF
      confirm "¿Instalar todo ahora?" || die "Abortado."
      phase_linux
      ;;
    *)
      die "OS no soportado: $(uname -s)"
      ;;
  esac
}

# --- main ---
PHASE=""
STEP=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --phase) PHASE="${2:-}"; shift 2 ;;
    --step)  STEP="${2:-}"; shift 2 ;;
    --list)  list_steps; exit 0 ;;
    -h|--help) usage; exit 0 ;;
    *) die "Argumento desconocido: $1 (usa --help)" ;;
  esac
done

ensure_state_dir

if [[ -n "$STEP" ]]; then
  run_named_step "$STEP"
elif [[ -n "$PHASE" ]]; then
  case "$PHASE" in
    asahi)     phase_asahi ;;
    macos-ssh) phase_macos_ssh ;;
    linux)     phase_linux ;;
    verify)    phase_verify ;;
    *) die "Fase desconocida: $PHASE" ;;
  esac
else
  auto_guide
fi
