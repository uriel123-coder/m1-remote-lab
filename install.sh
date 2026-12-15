#!/usr/bin/env bash
# m1-remote-lab — script principal
# Orquesta la conversión de Macs M1 / laptops en labs remotos tipo VPS (SSH).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib/detect.sh
source "$ROOT/scripts/lib/detect.sh"

PRESERVE_ENV=(
  YES FORCE SSH_PUBLIC_KEY TS_AUTHKEY
  M1LAB_HOSTNAME M1LAB_USER M1LAB_STATE_DIR
  M1LAB_DESKTOP M1LAB_INSOMNIA_ON M1LAB_LIGHT_BROWSER
)

sudo_reexec() {
  local phase_or_args=("$@")
  local env_args=()
  local v
  for v in "${PRESERVE_ENV[@]}"; do
    env_args+=("${v}=${!v-}")
  done
  info "Re-lanzando con sudo…"
  exec sudo --preserve-env="$(IFS=,; echo "${PRESERVE_ENV[*]}")" \
    "$ROOT/install.sh" "${phase_or_args[@]}"
}

usage() {
  cat <<'EOF'
m1-remote-lab — Mac M1 / laptops → lab remoto low-RAM (SSH / Cursor / Claude / Codex)

Uso:
  ./install.sh                        # guía interactiva
  ./install.sh --phase asahi          # macOS Apple Silicon → Asahi
  ./install.sh --phase macos-ssh      # macOS solo SSH
  ./install.sh --phase macos-intel    # macOS Intel → SSH + Tailscale + Colima
  ./install.sh --phase linux          # core: ssh docker tailscale lowram…
  ./install.sh --phase linux-full     # core + insomnia + VPS + Portainer
  ./install.sh --phase linux-agent    # FULL + Claude/Codex/MCP/m1lab (recomendado)
  ./install.sh --phase desktop        # escritorio liviano (XFCE/LXQt/Sway)
  ./install.sh --phase verify
  ./install.sh --step <nombre>
  ./install.sh --list
  ./install.sh --help

Después de instalar, en la Mac:
  m1lab doctor
  m1lab get "necesito ffmpeg"
  m1lab install claude codex mcp-kit
  m1lab workspace mi-app

Variables:
  YES=1  FORCE=1
  SSH_PUBLIC_KEY='ssh-ed25519 AAAA…'
  TS_AUTHKEY='tskey-auth-…'
  M1LAB_HOSTNAME=m1lab  M1LAB_USER=lab
  M1LAB_DESKTOP=xfce|lxqt|sway
  M1LAB_INSOMNIA_ON=1

Fases Linux:
  linux        core SSH/Docker/Tailscale
  linux-full   + insomnia + Cockpit + Portainer
  linux-agent  + Claude + Codex + MCP + m1lab (listo para crear lo que sea)
  desktop      XFCE/LXQt/Sway

Docs: docs/LISTO-PARA-TODO.md · docs/CATALOGO.md · fleet/ansible/
EOF
}

run_step() {
  local script="$1"
  [[ -f "$script" ]] || die "No existe: $script"
  chmod +x "$script"
  bash "$script"
}

list_steps() {
  cat <<'EOF'
macOS:
  prepare      scripts/macos/01-prepare-disk.sh
  asahi        scripts/macos/02-install-asahi.sh
  macos-ssh    scripts/macos/03-macos-minimal-ssh.sh
  macos-intel  scripts/macos/04-macos-intel-lab.sh

Linux core:
  base         scripts/linux/10-base-system.sh
  ssh          scripts/linux/11-ssh-server.sh
  docker       scripts/linux/12-docker.sh
  tailscale    scripts/linux/13-tailscale.sh
  devtools     scripts/linux/14-devtools.sh
  lowram       scripts/linux/15-low-ram-tune.sh
  always-on    scripts/linux/16-always-on.sh
  verify       scripts/linux/17-verify.sh

Linux extras:
  desktop      scripts/linux/18-desktop-lite.sh
  insomnia     scripts/linux/19-insomnia.sh
  vps          scripts/linux/20-vps-stack.sh
  coolify      scripts/linux/21-coolify-optional.sh
  portainer    scripts/linux/22-portainer.sh
  agent-clis   scripts/linux/23-agent-clis.sh
  mcp          scripts/linux/24-mcp-kit.sh
  workspace    scripts/linux/25-workspace-ready.sh
  vps-shell    scripts/linux/26-vps-shell.sh
  ollama       scripts/linux/27-ollama.sh

Cliente (tu PC):
  client-ssh   scripts/client/setup-ssh-config.sh
  conn-info    scripts/client/print-connection-info.sh
EOF
}

need_linux_root() {
  [[ "$(detect_os)" == "linux" ]] || die "Esta fase debe correrse YA dentro de Linux/Asahi."
  if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
    sudo_reexec "$@"
  fi
}

run_linux_core() {
  run_step "$ROOT/scripts/linux/10-base-system.sh"
  run_step "$ROOT/scripts/linux/11-ssh-server.sh"
  run_step "$ROOT/scripts/linux/12-docker.sh"
  run_step "$ROOT/scripts/linux/13-tailscale.sh"
  run_step "$ROOT/scripts/linux/14-devtools.sh"
  run_step "$ROOT/scripts/linux/15-low-ram-tune.sh"
  run_step "$ROOT/scripts/linux/16-always-on.sh"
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

phase_macos_intel() {
  header "Fase macOS Intel lab (SSH + Tailscale + Colima)"
  run_step "$ROOT/scripts/macos/04-macos-intel-lab.sh"
}

phase_linux() {
  header "Fase Linux core (lab remoto)"
  need_linux_root --phase linux
  run_linux_core
  run_step "$ROOT/scripts/linux/17-verify.sh"
  header "Listo (core)"
  ok "Lab remoto básico listo."
  info "Para insomnia+VPS+Portainer: sudo ./install.sh --phase linux-full"
  info "Docs: docs/CATALOGO.md · docs/CURSOR-CLAUDE-CODEX.md"
}

phase_linux_full() {
  header "Fase Linux FULL (lab tipo VPS)"
  need_linux_root --phase linux-full
  run_linux_core
  run_step "$ROOT/scripts/linux/19-insomnia.sh"
  run_step "$ROOT/scripts/linux/20-vps-stack.sh"
  run_step "$ROOT/scripts/linux/22-portainer.sh"
  run_step "$ROOT/scripts/linux/17-verify.sh"
  header "Listo (full)"
  ok "SSH + Docker + Tailscale + insomnia + Cockpit + Portainer."
  info "Para agentes/MCP/crear cualquier cosa: sudo ./install.sh --phase linux-agent"
}

phase_linux_agent() {
  header "Fase Linux AGENT — listo para crear lo que sea"
  need_linux_root --phase linux-agent
  run_linux_core
  run_step "$ROOT/scripts/linux/19-insomnia.sh"
  run_step "$ROOT/scripts/linux/20-vps-stack.sh"
  run_step "$ROOT/scripts/linux/22-portainer.sh"
  run_step "$ROOT/scripts/linux/23-agent-clis.sh"
  run_step "$ROOT/scripts/linux/24-mcp-kit.sh"
  run_step "$ROOT/scripts/linux/25-workspace-ready.sh"
  run_step "$ROOT/scripts/linux/26-vps-shell.sh"
  run_step "$ROOT/scripts/linux/17-verify.sh"
  header "Listo (agent / VPS shell)"
  ok "Lab completo: SSH, Docker, Tailscale, insomnia, Cockpit, Portainer,"
  ok "Claude/Codex/MCP, m1lab, sudo NOPASSWD, auto-aceptar términos."
  info "En la Mac:  m1lab vps && m1lab doctor"
  info "Instalar lo que pida:  m1lab get \"…\"   |   m1lab run <cmd>"
  info "Mover cosas:  m1lab move origen destino"
  echo
  ok "Install terminado — la Mac YA es el servidor (no tienes que reinstalar cada día)."
  info "Cómo ENTRAR desde Cursor / Termius / Claude:  m1lab connect"
  info "Docs: docs/CONECTAR.md · docs/VPS-SHELL.md"
  bash "$ROOT/scripts/client/print-connection-info.sh" || true
}

phase_desktop() {
  header "Fase escritorio liviano"
  need_linux_root --phase desktop
  run_step "$ROOT/scripts/linux/18-desktop-lite.sh"
}

phase_verify() {
  if [[ "$(detect_os)" == "linux" ]]; then
    if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
      sudo_reexec --phase verify
    fi
    run_step "$ROOT/scripts/linux/17-verify.sh"
  else
    print_platform_report
    warn "verify completo solo aplica en Linux."
  fi
}

run_named_step() {
  local name="$1"
  # Pasos de sistema → root
  case "$name" in
    base|ssh|docker|tailscale|devtools|lowram|always-on|verify|desktop|insomnia|vps|coolify|portainer|agent-clis|mcp|workspace|vps-shell|ollama)
      if [[ "$(detect_os)" == "linux" && "${EUID:-$(id -u)}" -ne 0 ]]; then
        sudo_reexec --step "$name"
      fi
      ;;
  esac
  case "$name" in
    prepare)    run_step "$ROOT/scripts/macos/01-prepare-disk.sh" ;;
    asahi)      run_step "$ROOT/scripts/macos/02-install-asahi.sh" ;;
    macos-ssh)  run_step "$ROOT/scripts/macos/03-macos-minimal-ssh.sh" ;;
    macos-intel) run_step "$ROOT/scripts/macos/04-macos-intel-lab.sh" ;;
    base)       run_step "$ROOT/scripts/linux/10-base-system.sh" ;;
    ssh)        run_step "$ROOT/scripts/linux/11-ssh-server.sh" ;;
    docker)     run_step "$ROOT/scripts/linux/12-docker.sh" ;;
    tailscale)  run_step "$ROOT/scripts/linux/13-tailscale.sh" ;;
    devtools)   run_step "$ROOT/scripts/linux/14-devtools.sh" ;;
    lowram)     run_step "$ROOT/scripts/linux/15-low-ram-tune.sh" ;;
    always-on)  run_step "$ROOT/scripts/linux/16-always-on.sh" ;;
    verify)     run_step "$ROOT/scripts/linux/17-verify.sh" ;;
    desktop)    run_step "$ROOT/scripts/linux/18-desktop-lite.sh" ;;
    insomnia)   run_step "$ROOT/scripts/linux/19-insomnia.sh" ;;
    vps)        run_step "$ROOT/scripts/linux/20-vps-stack.sh" ;;
    coolify)    run_step "$ROOT/scripts/linux/21-coolify-optional.sh" ;;
    portainer)  run_step "$ROOT/scripts/linux/22-portainer.sh" ;;
    agent-clis) run_step "$ROOT/scripts/linux/23-agent-clis.sh" ;;
    mcp)        run_step "$ROOT/scripts/linux/24-mcp-kit.sh" ;;
    workspace)  run_step "$ROOT/scripts/linux/25-workspace-ready.sh" ;;
    vps-shell)  run_step "$ROOT/scripts/linux/26-vps-shell.sh" ;;
    ollama)     run_step "$ROOT/scripts/linux/27-ollama.sh" ;;
    client-ssh) run_step "$ROOT/scripts/client/setup-ssh-config.sh" ;;
    conn-info)  run_step "$ROOT/scripts/client/print-connection-info.sh" ;;
    *) die "Paso desconocido: $name (usa --list)" ;;
  esac
}

auto_guide() {
  print_platform_report
  local os
  os="$(detect_os)"
  case "$os" in
    macos)
      if is_apple_silicon; then
        cat <<'EOF'

Estás en macOS Apple Silicon. Elige camino:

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
      else
        cat <<'EOF'

Estás en macOS INTEL (no M1). Asahi no aplica.
Se configurará SSH + Tailscale + Colima en macOS.

  Docs: docs/ESTA-MAC-ES-INTEL.md

EOF
        phase_macos_intel
      fi
      ;;
    linux)
      cat <<'EOF'

Estás en Linux. Opciones:

  1) linux-agent → RECOMENDADO: VPS + Claude + Codex + MCP + m1lab
  2) linux-full  → VPS sin CLIs de agentes
  3) linux       → solo core SSH/Docker/Tailscale

EOF
      if confirm "¿Instalar linux-agent (listo para crear lo que sea)?"; then
        phase_linux_agent
      else
        phase_linux_full
      fi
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
    asahi)       phase_asahi ;;
    macos-ssh)   phase_macos_ssh ;;
    macos-intel) phase_macos_intel ;;
    linux)       phase_linux ;;
    linux-full)  phase_linux_full ;;
    linux-agent) phase_linux_agent ;;
    desktop)     phase_desktop ;;
    verify)      phase_verify ;;
    *) die "Fase desconocida: $PHASE" ;;
  esac
else
  auto_guide
fi
