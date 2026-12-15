#!/usr/bin/env bash
# Detección de plataforma para Mac M1 / Asahi / Linux ARM
# shellcheck source=common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

detect_os() {
  case "$(uname -s)" in
    Darwin) echo "macos" ;;
    Linux)  echo "linux" ;;
    *)      echo "unknown" ;;
  esac
}

detect_arch() {
  local m
  m="$(uname -m)"
  # En macOS bajo Rosetta 2, uname -m dice x86_64 aunque el chip sea M1/M2/…
  if [[ "$(uname -s)" == "Darwin" ]]; then
    if [[ "$(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)" == "1" ]]; then
      echo "arm64"
      return 0
    fi
  fi
  case "$m" in
    arm64|aarch64) echo "arm64" ;;
    x86_64|amd64)  echo "x86_64" ;;
    *)             echo "$m" ;;
  esac
}

is_apple_silicon() {
  if [[ "$(detect_os)" == "macos" ]]; then
    # Fuente de verdad: el chip, no el proceso (Rosetta engaña a uname)
    if [[ "$(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)" == "1" ]]; then
      return 0
    fi
    case "$(sysctl -n machdep.cpu.brand_string 2>/dev/null || true)" in
      *Apple*) return 0 ;;
    esac
    return 1
  fi
  [[ "$(detect_arch)" == "arm64" ]] || return 1
  # Asahi / Linux en Apple Silicon
  if [[ -d /proc/device-tree/chosen ]] || grep -qi apple /proc/cpuinfo 2>/dev/null; then
    return 0
  fi
  if [[ -f /etc/asahi-release ]] || command -v asahi-diagnose >/dev/null 2>&1; then
    return 0
  fi
  return 1
}

apple_chip_report() {
  if [[ "$(detect_os)" != "macos" ]]; then
    return 0
  fi
  info "Chip:      $(sysctl -n machdep.cpu.brand_string 2>/dev/null || echo '?')"
  info "uname -m:  $(uname -m)  (si dice x86_64 en M1, es Rosetta; ya lo corregimos)"
  info "arm64 HW:  $(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)"
}

is_asahi() {
  [[ -f /etc/asahi-release ]] && return 0
  command -v asahi-diagnose >/dev/null 2>&1 && return 0
  grep -qi asahi /etc/os-release 2>/dev/null && return 0
  return 1
}

detect_distro() {
  if [[ "$(detect_os)" != "linux" ]]; then
    echo "none"
    return
  fi
  if [[ -f /etc/os-release ]]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    echo "${ID:-unknown}"
  else
    echo "unknown"
  fi
}

detect_pkg_manager() {
  if command -v apt-get >/dev/null 2>&1; then echo "apt"
  elif command -v dnf >/dev/null 2>&1; then echo "dnf"
  elif command -v pacman >/dev/null 2>&1; then echo "pacman"
  elif command -v brew >/dev/null 2>&1; then echo "brew"
  else echo "unknown"
  fi
}

print_platform_report() {
  header "Reporte de plataforma"
  info "OS:        $(detect_os)"
  info "Arch:      $(detect_arch)"
  info "Kernel:    $(uname -r)"
  info "Hostname:  $(hostname 2>/dev/null || echo '?')"
  info "Distro:    $(detect_distro)"
  info "Pkg mgr:   $(detect_pkg_manager)"
  apple_chip_report
  if is_apple_silicon; then
    ok "Apple Silicon / ARM64 detectado"
  else
    warn "No parece Apple Silicon"
  fi

  if is_asahi; then
    ok "Asahi Linux detectado"
  fi
  if [[ -f /proc/meminfo ]]; then
    local mem_kb
    mem_kb="$(awk '/MemTotal/ {print $2}' /proc/meminfo)"
    info "RAM total: $((mem_kb / 1024)) MiB"
  elif [[ "$(detect_os)" == "macos" ]]; then
    local bytes
    bytes="$(sysctl -n hw.memsize 2>/dev/null || echo 0)"
    info "RAM total: $((bytes / 1024 / 1024)) MiB"
  fi
}
