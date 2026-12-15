# Empezar (léelo en 30 segundos)

## 2 Macs

1. **Mac M1 vieja** = el **VPS** (servidor). Ahí instalas.
2. **Tu otra Mac** = desde donde trabajas (Cursor, Terminal).

## En la Mac M1 (VPS) — un pegado

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/bootstrap.sh | bash
```

macOS → Asahi → reinicia → **el mismo comando otra vez** → al final te sale un bloque para copiar.

## En tu otra Mac — el bloque que te salió

O este (cambia la IP):

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/cliente-bootstrap.sh | M1LAB_HOST=100.x.x.x M1LAB_USER=lab bash
ssh m1-lab
```

https://github.com/uriel123-coder/m1-remote-lab
