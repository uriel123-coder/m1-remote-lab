# Terminal + pantalla a la vez

**Sí.** Son dos canales distintos:

| Canal | Para qué | Cómo |
|-------|----------|------|
| **SSH** | Código, Cursor Remote-SSH, Terminal | `ssh m1-lab` |
| **Compartir pantalla** | Ver el escritorio macOS | `open vnc://IP` |

Puedes tener **los dos abiertos al mismo tiempo**: Cursor/terminal por SSH y la ventana de pantalla al lado.

## Mini app / lanzador (tu Mac de trabajo)

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/cliente/instalar-lanzador.sh | M1LAB_HOST=192.168.0.230 M1LAB_USER=urielnakach bash
```

Luego doble clic en **M1Lab Rapido** (Aplicaciones) o:

```bash
~/.m1lab/m1lab-rapido.sh
```

Menú: Terminal / Pantalla / Las dos / Estado / Tailscale.

## Que no se apague + Tailscale fijo (en la Mac lab)

Por SSH en el lab:

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/scripts/macos/07-always-on-tailscale.sh | bash
```

- No dormir (enchufada)
- Abre Tailscale al iniciar sesión
