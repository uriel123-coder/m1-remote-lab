# VPS shell — la Mac como un VPS de verdad

## Opinión / diseño

Una Mac abandonada usada como lab remoto **sí puede** sentirse como un VPS (`ssh` + root efectivo + instalar/mover/servir lo que sea), **si**:

1. No se atasca en preguntas (`[Y/n]`, términos, timezone).
2. El usuario del lab puede `sudo` sin password (máquina personal, no compartida).
3. Los agentes (Cursor/Claude/Codex) pueden instalar tools y mover archivos solos.

Eso es lo que activa `--step vps-shell` (incluido en `linux-agent`).

> Advertencia: NOPASSWD + auto-aceptar es potente. Solo en **tu** lab. No en PCs con datos ajenos.

---

## Qué queda configurado

| Pieza | Efecto |
|-------|--------|
| `sudo NOPASSWD` | El usuario lab hace de root sin pedir clave |
| `DEBIAN_FRONTEND=noninteractive` | apt no pregunta |
| apt/dnf `assumeyes` | Instala con yes |
| debconf preseeds | timezone/teclado sin wizard |
| needrestart auto | reinicia servicios sin prompt |
| `m1lab-autoanswer` | responde y/yes/aceptar/enter a scripts viejos |
| `m1lab run` / `m1lab yes` | wrappers para cualquier comando |
| `m1lab move` | mueve con sudo si hace falta |

---

## Cómo lo usan los agentes

```bash
# Instalar lo que haga falta (acepta prompts)
m1lab get "necesito nginx"
m1lab run sudo dnf install -y lo-que-sea
m1lab yes ./algun-installer.sh

# Mover / desplegar
m1lab move ./build /var/www/app
sudo systemctl restart nginx   # sin password

# Verificar
m1lab vps
m1lab ready
```

En `~/projects/AGENTS.md` se indica a Cursor/Claude/Codex que usen estos comandos en lugar de quedarse esperando input humano.

---

## Límites honestos

- Login OAuth de Claude/Codex (abrir browser / pegar token) **a veces** sigue siendo manual la primera vez.
- Licencias de software propietario raras pueden pedir un click en GUI: ahí usa desktop liviano una vez, o un script específico.
- “Hacer todo lo de un VPS” = red + procesos + disco + paquetes + docker. **No** incluye milagros fuera de la máquina (DNS público, IP fija del ISP) salvo Tailscale/túneles.

Para el 95% del trabajo de agentes y deploys, con esto basta.
