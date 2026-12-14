# Empezar — un solo pegado

## Mac lab (M1)

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/bootstrap.sh | bash
```

1ª vez (macOS) → Asahi → reinicia.  
2ª vez (Linux) → **el mismo comando** → lab completo.

## Tu otra Mac

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/cliente-bootstrap.sh | M1LAB_HOST=100.x.x.x M1LAB_USER=lab bash
ssh m1-lab
```

Repo: https://github.com/uriel123-coder/m1-remote-lab
