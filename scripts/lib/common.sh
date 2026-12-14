#!/usr/bin/env bash
# Librería compartida para m1-remote-lab
set -euo pipefail

# Colores (si hay TTY)
if [[ -t 1 ]]; then
  C_RESET=$'\033[0m'
  C_BOLD=$'\033[1m'
  C_DIM=$'\033[2m'
  C_RED=$'\033[31m'
  C_GREEN=$'\033[32m'
  C_YELLOW=$'\033[33m'
  C_BLUE=$'\033[34m'
  C_CYAN=$'\033[36m'
else
  C_RESET=""; C_BOLD=""; C_DIM=""; C_RED=""; C_GREEN=""; C_YELLOW=""; C_BLUE=""; C_CYAN=""
fi

log()   { printf '%s[%s]%s %s\n' "$C_DIM" "$(date '+%H:%M:%S')" "$C_RESET" "$*"; }
info()  { printf '%sℹ%s  %s\n' "$C_BLUE" "$C_RESET" "$*"; }
ok()    { printf '%s✓%s  %s\n' "$C_GREEN" "$C_RESET" "$*"; }
warn()  { printf '%s!%s  %s\n' "$C_YELLOW" "$C_RESET" "$*"; }
err()   { printf '%s✗%s  %s\n' "$C_RED" "$C_RESET" "$*" >&2; }
die()   { err "$*"; exit 1; }
header() {
  printf '\n%s━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━%s\n' "$C_CYAN" "$C_RESET"
  printf '%s%s%s\n' "$C_BOLD" "$*" "$C_RESET"
  printf '%s━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━%s\n\n' "$C_CYAN" "$C_RESET"
}

# Raíz del repo (dos niveles arriba de scripts/lib)
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
export REPO_ROOT
CONFIGS_DIR="$REPO_ROOT/configs"
SCRIPTS_DIR="$REPO_ROOT/scripts"
STATE_DIR="${M1LAB_STATE_DIR:-$HOME/.m1-remote-lab}"
LOG_DIR="$STATE_DIR/logs"

ensure_state_dir() {
  mkdir -p "$STATE_DIR" "$LOG_DIR"
}

mark_done() {
  local step="$1"
  ensure_state_dir
  touch "$STATE_DIR/done.$step"
  ok "Paso marcado como hecho: $step"
}

is_done() {
  local step="$1"
  [[ -f "$STATE_DIR/done.$step" ]]
}

skip_if_done() {
  local step="$1"
  if is_done "$step" && [[ "${FORCE:-0}" != "1" ]]; then
    info "Saltando $step (ya ejecutado). Usa FORCE=1 para forzar."
    return 0
  fi
  return 1
}

need_root() {
  if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
    die "Este paso necesita root. Ejecuta con: sudo $0 $*"
  fi
}

need_cmd() {
  local cmd="$1"
  command -v "$cmd" >/dev/null 2>&1 || die "Falta el comando requerido: $cmd"
}

confirm() {
  local prompt="${1:-¿Continuar?}"
  if [[ "${YES:-0}" == "1" ]]; then
    return 0
  fi
  local reply
  read -r -p "$prompt [y/N] " reply || true
  [[ "$reply" =~ ^[YySs]$ ]]
}

run_logged() {
  local name="$1"
  shift
  ensure_state_dir
  local logfile="$LOG_DIR/${name}-$(date +%Y%m%d-%H%M%S).log"
  info "Ejecutando: $* (log: $logfile)"
  "$@" 2>&1 | tee "$logfile"
}

# Detecta si estamos en una sesión no interactiva
is_interactive() {
  [[ -t 0 && -t 1 ]]
}

# Escribe un archivo solo si el contenido cambió
write_file_if_changed() {
  local dest="$1"
  local content="$2"
  local tmp
  tmp="$(mktemp)"
  printf '%s' "$content" >"$tmp"
  if [[ -f "$dest" ]] && cmp -s "$tmp" "$dest"; then
    rm -f "$tmp"
    return 1
  fi
  mkdir -p "$(dirname "$dest")"
  mv "$tmp" "$dest"
  return 0
}

append_once() {
  local file="$1"
  local line="$2"
  mkdir -p "$(dirname "$file")"
  touch "$file"
  if grep -Fqx "$line" "$file" 2>/dev/null; then
    return 0
  fi
  printf '%s\n' "$line" >>"$file"
}

backup_file() {
  local file="$1"
  if [[ -f "$file" ]]; then
    local bak="${file}.bak.$(date +%Y%m%d-%H%M%S)"
    cp -a "$file" "$bak"
    info "Backup: $bak"
  fi
}
