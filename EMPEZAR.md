# Empezar (léelo en 30 segundos)

## 2 Macs

1. **Mac M1 vieja** = el **VPS** (servidor). Ahí instalas.
2. **Tu otra Mac** = desde donde trabajas (Cursor, Terminal).

## En la Mac servidor (VPS) — un pegado

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/bootstrap.sh -o /tmp/m1lab.sh && bash /tmp/m1lab.sh
```

En **Mac Intel** ya **no usa Homebrew** (a menudo Apple/Homebrew lo bloquean).  
Al final debe salir `RESULTADO (sin Homebrew)`. Guía: docs/SIN-HOMEBREW-INTEL.md

macOS → Asahi → reinicia → **el mismo comando otra vez** → al final te sale un bloque para copiar.

## Mini app premium M1Lab (logo + botones) — DOS Macs

**Cliente (tu Mac):**

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/apps/M1Lab/install-app.sh | M1LAB_ROLE=client M1LAB_HOST=192.168.0.230 M1LAB_USER=urielnakach bash
```

**Lab:**

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/apps/M1Lab/install-app.sh | M1LAB_ROLE=lab bash
```

Guía app: https://github.com/uriel123-coder/m1-remote-lab/blob/main/docs/MINI-APP.md  

**Invitar a más personas** (en el lab):

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/scripts/macos/08-invitar-acceso.sh | bash
```

https://github.com/uriel123-coder/m1-remote-lab/blob/main/docs/INVITAR.md

## En tu otra Mac — el bloque que te salió

O este (cambia la IP):

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/cliente-bootstrap.sh | M1LAB_HOST=100.x.x.x M1LAB_USER=lab bash
ssh m1-lab
```

## Si el chip dice Intel (no M1)

Asahi **no** sirve. El `bootstrap.sh` deja lab SSH en macOS **ya**.  
**Linux + pantalla sin USB** (VM UTM):

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/scripts/macos/06-linux-vm-sin-usb.sh | bash
```

**Linux en el disco** (Ubuntu T2, sí pide USB una vez):

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/scripts/macos/05-preparar-linux-intel.sh | bash
```

Guías: [sin USB](https://github.com/uriel123-coder/m1-remote-lab/blob/main/docs/LINUX-CON-PANTALLA-SIN-USB.md) · [en disco](https://github.com/uriel123-coder/m1-remote-lab/blob/main/docs/LINUX-EN-INTEL.md)

## Si no aparece el menú de discos / Asahi

iCloud **no** es el problema. En la Mac M1 pega:

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/scripts/macos/diagnostico-arranque.sh | bash
```

Guía: https://github.com/uriel123-coder/m1-remote-lab/blob/main/docs/NO-APARECE-DISCOS.md

https://github.com/uriel123-coder/m1-remote-lab
