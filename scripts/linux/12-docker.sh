#!/usr/bin/env bash
# Instala Docker Engine (o podman) en ARM64 con límites de memoria bajos
set -euo pipefail
# shellcheck source=../lib/detect.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)/detect.sh"

header "Linux: Docker (bajo consumo de RAM)"

[[ "$(detect_os)" == "linux" ]] || die "Solo en Linux."
need_root

ensure_state_dir
skip_if_done "linux-docker" && exit 0

PKG="$(detect_pkg_manager)"
TARGET_USER="${SUDO_USER:-${M1LAB_USER:-lab}}"

install_docker_official() {
  need_cmd curl
  curl -fsSL https://get.docker.com | sh
}

case "$PKG" in
  dnf)
    # Fedora Asahi: docker-ce o moby-engine
    if dnf -y install docker docker-compose-plugin 2>/dev/null; then
      ok "Docker instalado vía dnf"
    elif dnf -y install moby-engine docker-compose 2>/dev/null; then
      ok "moby-engine instalado vía dnf"
    else
      warn "Paquetes locales fallaron; usando get.docker.com"
      install_docker_official
    fi
    ;;
  apt)
    install_docker_official
    ;;
  pacman)
    pacman -S --noconfirm docker docker-compose
    ;;
  *)
    install_docker_official
    ;;
esac

mkdir -p /etc/docker
backup_file /etc/docker/daemon.json
cp "$CONFIGS_DIR/docker-daemon.json" /etc/docker/daemon.json
ok "daemon.json (límites de log + overlay2) aplicado"

systemctl enable --now docker

if id "$TARGET_USER" >/dev/null 2>&1; then
  usermod -aG docker "$TARGET_USER" || true
  ok "Usuario $TARGET_USER agregado al grupo docker (re-login para aplicar)"
fi

# Smoke test
if docker info >/dev/null 2>&1; then
  ok "Docker responde"
else
  warn "docker info falló; puede necesitar reinicio o re-login"
fi

mark_done "linux-docker"
