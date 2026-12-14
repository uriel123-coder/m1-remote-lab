# Guía rápida — Mac M1 → lab remoto

## Objetivo

Tu Mac M1 vieja queda **siempre prendida**, con **Linux liviano**, y desde tu PC entras con:

```bash
ssh m1-lab
```

…igual que si fuera un VPS. Cursor, Claude Code y Codex se conectan por ese mismo SSH.

---

## Camino recomendado (Asahi + Tailscale)

### Día 1 — frente a la Mac

1. Enchufa la Mac a corriente y a Internet.
2. Backup (Time Machine o copia de lo importante).
3. Copia este repo a la Mac.
4. Corre:

```bash
chmod +x install.sh scripts/**/*.sh
./install.sh --phase asahi
```

5. En el instalador Asahi:
   - Elige **Fedora Asahi Remix** Minimal/Server
   - Deja ~60–100 GB si quieres conservar macOS; o casi todo el disco si ya no la usas
6. Reinicia eligiendo el volumen Asahi (botón de power sostenido → opciones de arranque).

### Día 1 (cont.) — ya en Linux

```bash
sudo -E SSH_PUBLIC_KEY="$(cat /ruta/id_ed25519.pub)" ./install.sh --phase linux-agent
```

Eso deja SSH + Docker + Tailscale + **insomnia** + Cockpit + Portainer + **Claude/Codex/MCP** + CLI **`m1lab`** (instala lo que pidas).

Opcional con pantalla liviana:

```bash
sudo M1LAB_DESKTOP=xfce ./install.sh --phase desktop
```

Anota la **IP Tailscale** (`100.x.x.x`).

### En tu PC (esto es el día a día — el install ya no se repite)

1. Instala **[Tailscale](https://tailscale.com/download)** e inicia sesión (misma cuenta que la Mac).
2. Configura SSH una vez:

```bash
M1LAB_HOST=100.x.x.x M1LAB_USER=<tu-usuario> ./scripts/client/setup-ssh-config.sh
ssh m1-lab
```

3. Entra desde la app que quieras:
   - **Cursor** → Remote-SSH → `m1-lab`
   - **Termius** / Warp → host `100.x` + tu llave
   - **Claude / Codex** → `ssh m1-lab` y listo

En la Mac, cuando quieras ver la tarjeta otra vez: `m1lab connect`  
Guía: [`CONECTAR.md`](CONECTAR.md)

---

## Checklist “siempre prendida”

- [ ] Cable de corriente permanente
- [ ] `./install.sh --step always-on` ya corrido
- [ ] Tailscale conectado en Mac y en tu PC
- [ ] Router no apaga puertos Ethernet por ahorro (si usas cable)
- [ ] (Opcional) UPS barato si se va la luz seguido

---

## Si algo falla

Ver [`TROUBLESHOOTING.md`](TROUBLESHOOTING.md).
