# Mac Intel: lab **sin** Homebrew

Tu Mac tiene **procesador Intel** (ej. i5-8210Y). Eso está bien para el lab.

**Homebrew** hoy está pensado sobre todo para **Apple Silicon**. En muchas Mac Intel el instalador **dice que no se puede** o queda en Tier 3 / bloqueado.  
**No lo necesitamos.**

El bootstrap en Intel instala:

| Pieza | Cómo (sin brew) |
|-------|------------------|
| SSH | Ajustes del sistema / `systemsetup` |
| Tailscale | `.pkg` oficial de tailscale.com |
| Node | `.pkg` oficial de nodejs.org |
| Claude / Codex | `npm` después de Node |

## Comando

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/bootstrap.sh -o /tmp/m1lab.sh && bash /tmp/m1lab.sh
```

Al final debe salir la tabla **RESULTADO (sin Homebrew)**.
