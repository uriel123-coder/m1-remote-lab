#!/usr/bin/env bash
# Catálogo de instaladores conocidos para m1lab install <id>
# Cada función: install_<id>  y  desc_<id> (texto corto)

pkg_list() {
  cat <<'EOF'
claude          Claude Code CLI (agentes Anthropic)
codex           OpenAI Codex CLI
gh              GitHub CLI
bun             Bun runtime
rust            Rust (rustup)
go              Go toolchain
nodejs-lts      Node.js LTS vía NodeSource/fnm/paquetes
uv              Astral uv (Python)
poetry          Poetry (Python)
pnpm            pnpm
yarn            Yarn
deno            Deno
mcp-kit         MCP servers base + configs
mcp-filesystem  MCP filesystem
mcp-memory      MCP memory
mcp-fetch       MCP fetch (uvx)
mcp-git         MCP git (uvx)
mcp-github      MCP GitHub (needs GITHUB_TOKEN)
docker-compose  plugin compose (si falta)
caddy           Caddy reverse proxy
nginx           nginx
sqlite          sqlite3
postgresql      PostgreSQL client+server (pesado)
redis           Redis server
ffmpeg          ffmpeg
imagemagick     ImageMagick
jq              jq
yq              yq
ripgrep         ripgrep
fd              fd-find
tmux            tmux
neovim          neovim
helix           helix editor
lazygit         lazygit
httpie          httpie
awscli          AWS CLI v2
gcloud          Google Cloud SDK (si disponible)
terraform       Terraform
kubectl         kubectl
helm            helm
k9s             k9s
portainer       Portainer CE
coolify         Coolify PaaS
insomnia        m1lab-insomnia
cockpit         Cockpit admin UI
fail2ban        fail2ban
ollama          Ollama (IA local open source)
ollama-models   Pull modelos livianos 8GB (llama3.2:1b, qwen2.5:1.5b)
EOF
}

# --- helpers usados por instaladores ---
_as_user() {
  if [[ "${EUID:-$(id -u)}" -eq 0 && -n "${SUDO_USER:-}" && "${SUDO_USER}" != "root" ]]; then
    sudo -u "$SUDO_USER" -H "$@"
  else
    "$@"
  fi
}

_npm_global() {
  # Prefijo user-local para no usar sudo con npm -g
  local prefix="${NPM_CONFIG_PREFIX:-$HOME/.local}"
  if [[ "${EUID:-$(id -u)}" -eq 0 && -n "${SUDO_USER:-}" ]]; then
    local uh
    uh="$(eval echo "~$SUDO_USER")"
    prefix="${uh}/.local"
    sudo -u "$SUDO_USER" -H bash -lc "mkdir -p '$prefix' && npm config set prefix '$prefix' && npm install -g $*"
  else
    mkdir -p "$prefix"
    npm config set prefix "$prefix"
    # shellcheck disable=SC2086
    npm install -g $*
  fi
}

_pkg_install() {
  # Instala paquetes del distro
  if command -v dnf >/dev/null 2>&1; then
    dnf -y install "$@"
  elif command -v apt-get >/dev/null 2>&1; then
    export DEBIAN_FRONTEND=noninteractive
    apt-get install -y "$@"
  elif command -v pacman >/dev/null 2>&1; then
    pacman -S --noconfirm "$@"
  else
    echo "Sin gestor de paquetes conocido" >&2
    return 1
  fi
}

install_claude() {
  if _as_user bash -lc 'command -v claude' >/dev/null 2>&1; then
    echo "claude ya instalado: $(_as_user claude --version 2>/dev/null || true)"
    return 0
  fi
  # Native installer (recomendado)
  if _as_user bash -lc 'curl -fsSL https://claude.ai/install.sh | bash'; then
    return 0
  fi
  _npm_global @anthropic-ai/claude-code@latest
}

install_codex() {
  if _as_user bash -lc 'command -v codex' >/dev/null 2>&1; then
    echo "codex ya instalado"
    return 0
  fi
  if _as_user bash -lc 'curl -fsSL https://chatgpt.com/codex/install.sh | sh'; then
    return 0
  fi
  _npm_global @openai/codex
}

install_gh() {
  if command -v gh >/dev/null 2>&1; then
    echo "gh ya instalado: $(gh --version | head -1)"
    return 0
  fi
  if command -v dnf >/dev/null 2>&1; then
    dnf -y install gh || _pkg_install gh
  elif command -v apt-get >/dev/null 2>&1; then
    # GitHub CLI oficial
    (type -p wget >/dev/null || _pkg_install wget) 
    mkdir -p -m 755 /etc/apt/keyrings
    wget -qO- https://cli.github.com/packages/githubcli-archive-keyring.gpg | tee /etc/apt/keyrings/githubcli-archive-keyring.gpg >/dev/null
    chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" > /etc/apt/sources.list.d/github-cli.list
    apt-get update -y && apt-get install -y gh
  else
    _pkg_install github-cli || _pkg_install gh
  fi
}

install_bun() {
  _as_user bash -lc 'curl -fsSL https://bun.sh/install | bash'
}

install_rust() {
  _as_user bash -lc 'curl --proto "=https" --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y'
}

install_go() {
  if command -v go >/dev/null 2>&1; then
    echo "go ya instalado: $(go version)"
    return 0
  fi
  _pkg_install golang || {
    local ver="1.23.4"
    local arch
    arch="$(uname -m)"
    case "$arch" in
      aarch64|arm64) arch=arm64 ;;
      x86_64) arch=amd64 ;;
    esac
    curl -fsSL "https://go.dev/dl/go${ver}.linux-${arch}.tar.gz" -o /tmp/go.tgz
    rm -rf /usr/local/go && tar -C /usr/local -xzf /tmp/go.tgz
    ln -sf /usr/local/go/bin/go /usr/local/bin/go
    ln -sf /usr/local/go/bin/gofmt /usr/local/bin/gofmt
  }
}

install_nodejs-lts() {
  if command -v node >/dev/null 2>&1; then
    echo "node ya: $(node -v)"
    return 0
  fi
  _pkg_install nodejs npm || true
  # Si quedó viejo, fnm
  if ! command -v node >/dev/null 2>&1; then
    _as_user bash -lc 'curl -fsSL https://fnm.vercel.app/install | bash'
  fi
}

install_uv() {
  _as_user bash -lc 'curl -fsSL https://astral.sh/uv/install.sh | sh'
}

install_poetry() {
  _as_user bash -lc 'curl -sSL https://install.python-poetry.org | python3 -'
}

install_pnpm() { _npm_global pnpm; }
install_yarn() { _npm_global yarn; }

install_deno() {
  _as_user bash -lc 'curl -fsSL https://deno.land/install.sh | sh'
}

install_mcp-kit() {
  # Config + prefetch de servers comunes
  local home projects
  if [[ "${EUID:-$(id -u)}" -eq 0 && -n "${SUDO_USER:-}" ]]; then
    home="$(eval echo "~$SUDO_USER")"
  else
    home="$HOME"
  fi
  projects="${home}/projects"
  mkdir -p "$projects" "${home}/.config/m1lab/mcp" "${home}/.cursor"
  [[ "${EUID:-$(id -u)}" -eq 0 && -n "${SUDO_USER:-}" ]] && chown -R "$SUDO_USER":"$SUDO_USER" "$projects" "${home}/.config/m1lab" "${home}/.cursor" || true

  # Prefetch npm packages (no falla el kit si alguno falla)
  _as_user bash -lc 'npx -y @modelcontextprotocol/server-filesystem --help >/dev/null 2>&1' || true
  _as_user bash -lc 'npx -y @modelcontextprotocol/server-memory --help >/dev/null 2>&1' || true
  _as_user bash -lc 'command -v uvx >/dev/null || curl -fsSL https://astral.sh/uv/install.sh | sh' || true

  local mcp_json="${home}/.config/m1lab/mcp/mcp.json"
  cat >"$mcp_json" <<EOF
{
  "mcpServers": {
    "filesystem": {
      "command": "npx",
      "args": ["-y", "@modelcontextprotocol/server-filesystem", "${projects}"]
    },
    "memory": {
      "command": "npx",
      "args": ["-y", "@modelcontextprotocol/server-memory"]
    },
    "fetch": {
      "command": "uvx",
      "args": ["mcp-server-fetch"]
    },
    "git": {
      "command": "uvx",
      "args": ["mcp-server-git", "--repository", "${projects}"]
    }
  }
}
EOF
  # Cursor-compatible copy
  cp "$mcp_json" "${home}/.cursor/mcp.json" 2>/dev/null || true
  [[ -n "${SUDO_USER:-}" ]] && chown "$SUDO_USER":"$SUDO_USER" "$mcp_json" "${home}/.cursor/mcp.json" 2>/dev/null || true
  echo "MCP kit → $mcp_json (también ~/.cursor/mcp.json)"
}

install_mcp-filesystem() {
  _as_user bash -lc 'npx -y @modelcontextprotocol/server-filesystem --help >/dev/null'
}

install_mcp-memory() {
  _as_user bash -lc 'npx -y @modelcontextprotocol/server-memory --help >/dev/null'
}

install_mcp-fetch() {
  _as_user bash -lc 'command -v uvx >/dev/null || curl -fsSL https://astral.sh/uv/install.sh | sh; uvx mcp-server-fetch --help >/dev/null 2>&1 || true'
}

install_mcp-git() {
  _as_user bash -lc 'command -v uvx >/dev/null || curl -fsSL https://astral.sh/uv/install.sh | sh; true'
}

install_mcp-github() {
  _npm_global @modelcontextprotocol/server-github || \
    _as_user bash -lc 'npx -y @modelcontextprotocol/server-github --help >/dev/null 2>&1' || true
  echo "Configura GITHUB_PERSONAL_ACCESS_TOKEN en el entorno del MCP client"
}

install_docker-compose() {
  if docker compose version >/dev/null 2>&1; then
    echo "docker compose OK"
    return 0
  fi
  _pkg_install docker-compose-plugin || _pkg_install docker-compose || true
}

install_caddy() { _pkg_install caddy; }
install_nginx() { _pkg_install nginx; }
install_sqlite() { _pkg_install sqlite || _pkg_install sqlite3; }
install_postgresql() { _pkg_install postgresql postgresql-server || _pkg_install postgresql postgresql-contrib; }
install_redis() { _pkg_install redis || _pkg_install redis-server; }
install_ffmpeg() { _pkg_install ffmpeg; }
install_imagemagick() { _pkg_install ImageMagick || _pkg_install imagemagick; }
install_jq() { _pkg_install jq; }
install_yq() {
  if command -v yq >/dev/null 2>&1; then return 0; fi
  local arch
  arch="$(uname -m)"
  case "$arch" in
    aarch64|arm64) arch=arm64 ;;
    x86_64) arch=amd64 ;;
  esac
  curl -fsSL "https://github.com/mikefarah/yq/releases/latest/download/yq_linux_${arch}" -o /usr/local/bin/yq
  chmod +x /usr/local/bin/yq
}
install_ripgrep() { _pkg_install ripgrep; }
install_fd() { _pkg_install fd-find || _pkg_install fd; }
install_tmux() { _pkg_install tmux; }
install_neovim() { _pkg_install neovim; }
install_helix() { _pkg_install helix || true; }
install_lazygit() {
  _pkg_install lazygit 2>/dev/null || \
    _as_user bash -lc 'go install github.com/jesseduffield/lazygit@latest' || true
}
install_httpie() { _pkg_install httpie || _npm_global httpie || true; }

install_awscli() {
  if command -v aws >/dev/null 2>&1; then return 0; fi
  local arch
  arch="$(uname -m)"
  case "$arch" in
    aarch64|arm64) arch=aarch64 ;;
    x86_64) arch=x86_64 ;;
  esac
  curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-${arch}.zip" -o /tmp/awscliv2.zip
  _pkg_install unzip || true
  unzip -q -o /tmp/awscliv2.zip -d /tmp
  /tmp/aws/install || /tmp/aws/install --update
}

install_gcloud() {
  _pkg_install google-cloud-cli 2>/dev/null || \
    echo "Instala gcloud manualmente: https://cloud.google.com/sdk/docs/install" >&2
}

install_terraform() {
  if command -v terraform >/dev/null 2>&1; then return 0; fi
  _pkg_install terraform 2>/dev/null || {
    local arch ver="1.9.8"
    arch="$(uname -m)"
    case "$arch" in aarch64|arm64) arch=arm64 ;; x86_64) arch=amd64 ;; esac
    curl -fsSL "https://releases.hashicorp.com/terraform/${ver}/terraform_${ver}_linux_${arch}.zip" -o /tmp/tf.zip
    unzip -o /tmp/tf.zip -d /usr/local/bin
  }
}

install_kubectl() {
  if command -v kubectl >/dev/null 2>&1; then return 0; fi
  local arch
  arch="$(uname -m)"
  case "$arch" in aarch64|arm64) arch=arm64 ;; x86_64) arch=amd64 ;; esac
  curl -fsSL "https://dl.k8s.io/release/$(curl -fsSL https://dl.k8s.io/release/stable.txt)/bin/linux/${arch}/kubectl" \
    -o /usr/local/bin/kubectl
  chmod +x /usr/local/bin/kubectl
}

install_helm() {
  curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
}

install_k9s() {
  _pkg_install k9s 2>/dev/null || \
    _as_user bash -lc 'go install github.com/derailed/k9s@latest' || true
}

_repo_root() {
  if [[ -n "${REPO_ROOT:-}" && -d "$REPO_ROOT/scripts/linux" ]]; then
    echo "$REPO_ROOT"
    return
  fi
  local here
  here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  if [[ -d /usr/local/lib/m1-remote-lab/scripts/linux ]]; then
    echo /usr/local/lib/m1-remote-lab
  else
    echo "$here"
  fi
}

install_portainer() {
  bash "$(_repo_root)/scripts/linux/22-portainer.sh"
}

install_coolify() {
  YES=1 bash "$(_repo_root)/scripts/linux/21-coolify-optional.sh"
}

install_insomnia() {
  bash "$(_repo_root)/scripts/linux/19-insomnia.sh"
}

install_cockpit() { _pkg_install cockpit || true; systemctl enable --now cockpit.socket 2>/dev/null || true; }
install_fail2ban() { _pkg_install fail2ban; systemctl enable --now fail2ban 2>/dev/null || true; }

install_ollama() {
  bash "$(_repo_root)/scripts/linux/27-ollama.sh"
}

install_ollama-models() {
  if ! command -v ollama >/dev/null 2>&1; then
    install_ollama
  fi
  local m
  for m in llama3.2:1b qwen2.5:1.5b gemma2:2b; do
    echo "pull $m"
    ollama pull "$m" || true
  done
}
