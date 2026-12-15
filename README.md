# m1lab — convierte tu Mac M1 en un VPS

## Hay 2 computadoras (no te confundas)

| Máquina | Qué es | Qué haces |
|---------|--------|-----------|
| **Mac M1 abandonada** | El **servidor / VPS** | Ahí pegas el comando de instalar. Queda siempre prendida. |
| **Tu otra Mac** (la que usas) | El **cliente** | Desde ahí entras con Cursor / Terminal / Termius. |

```
Tu otra Mac  ──Tailscale + SSH──►  Mac M1 (el VPS)
   (tú trabajas aquí)                 (siempre enchufada)
```

---

## Paso 1 — En la Mac M1 (la que se vuelve VPS)

Abre Terminal **en esa Mac M1**, copia TODO esto, pégalo, Enter:

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/bootstrap.sh -o /tmp/m1lab.sh && bash /tmp/m1lab.sh
```

- Si es **Mac M1/M2/…**: instala Asahi → Fedora Minimal/Server → reinicia → **mismo comando** en Linux.
- Si es **Mac Intel** (ej. i5): Asahi no aplica; el script deja **macOS como lab SSH** (Tailscale + Colima). Ver `docs/ESTA-MAC-ES-INTEL.md`.
- Al final imprime un **bloque listo para copiar** (host, usuario e IP) para tu otra Mac.

Deja la Mac lab **enchufada**.

### Mini app visual (ambas Macs)

Cliente:

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/apps/M1Lab/install-app.sh | M1LAB_ROLE=client M1LAB_HOST=IP M1LAB_USER=urielnakach bash
```

Lab:

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/apps/M1Lab/install-app.sh | M1LAB_ROLE=lab bash
```

---

## Paso 2 — En tu otra Mac (para entrar al VPS)

1. Instala [Tailscale](https://tailscale.com/download/mac) e inicia sesión con **la misma cuenta** que en la M1.
2. Copia el bloque que te salió al final del install **o** pega este (pon la IP `100.x` real):

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/cliente-bootstrap.sh | M1LAB_HOST=100.x.x.x M1LAB_USER=lab bash
ssh m1-lab
```

3. **Cursor** → Remote-SSH → host **`m1-lab`**.

---

## Qué queda en el VPS (Mac M1)

Hostname (ej. `m1lab`) · SSH · Tailscale · Docker · Portainer · Cockpit · Claude/Codex · MCP · `m1lab` · tapa cerrada sin dormir · sudo sin pedir password.

```bash
m1lab connect   # vuelve a mostrar el bloque para copiar
m1lab doctor
```

Repo: https://github.com/uriel123-coder/m1-remote-lab  
Licencia: MIT
