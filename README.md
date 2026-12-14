# m1lab — Mac M1 → lab remoto (como un VPS)

Convierte una **Mac M1 abandonada** en un servidor Linux siempre prendido.  
Desde **otra Mac** entras con Tailscale + SSH (Cursor, Termius, Claude, Codex…).

**Linux:** Fedora Asahi Remix Minimal.

---

## Instalación = pegar UN bloque

### 1) En la Mac M1 lab (terminal)

Copia **todo** esto, pégalo y Enter:

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/bootstrap.sh | bash
```

- Si estás en **macOS**: abre Asahi (elige Fedora Minimal/Server) y **reinicia**.
- Cuando ya estés en **Linux**, pega **el mismo bloque otra vez** → instala TODO solo (SSH, Docker, Tailscale, agentes, VPS shell…).

Haz backup antes. Deja la Mac **enchufada**.

### 2) En tu otra Mac (para entrar)

Tailscale instalado + misma cuenta. Luego:

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/cliente-bootstrap.sh | M1LAB_HOST=100.x.x.x M1LAB_USER=lab bash
```

(Sustituye `100.x.x.x` por la IP Tailscale del lab y `lab` por tu usuario.)

```bash
ssh m1-lab
```

**Cursor** → Remote-SSH → **`m1-lab`**.

---

## Qué instala el lab

SSH · Tailscale · Docker · Portainer · Cockpit · fail2ban · Claude/Codex/gh · MCP · `m1lab` · insomnia · VPS shell (sudo sin password, auto-aceptar prompts).

Opcional después: `m1lab install ollama`

```bash
m1lab connect    # tarjeta de conexión
m1lab doctor
m1lab get "necesito ffmpeg"
```

---

## Docs

| Archivo | Tema |
|---------|------|
| [`EMPEZAR.md`](EMPEZAR.md) | Resumen |
| [`docs/CONECTAR.md`](docs/CONECTAR.md) | Apps / Tailscale |
| [`docs/IA-OPENSOURCE.md`](docs/IA-OPENSOURCE.md) | Ollama |
| [`docs/TROUBLESHOOTING.md`](docs/TROUBLESHOOTING.md) | Problemas |

## Licencia

MIT
