# M1 Control / M1 Server — app de escritorio

App **nativa de macOS** (ventana propia + icono en el Dock).  
No abre Safari: la interfaz se muestra dentro de la app (AppKit + WKWebView).  
Se compila con `clang` (sin Swift, sin tkinter).

| Mac | Rol | App | Aspecto |
|-----|-----|-----|---------|
| Lab | `lab` | **M1 Server** | Clara / coral — servidor |
| Trabajo | `client` | **M1 Control** | Oscura / teal — control remoto |

## Lab

```bash
export M1LAB_ROLE=lab
rm -rf ~/Applications/"M1 Server.app" ~/Applications/"M1 Control.app" ~/Applications/M1Lab.app /tmp/m1lab-src
git clone --depth 1 https://github.com/uriel123-coder/m1-remote-lab.git /tmp/m1lab-src
bash /tmp/m1lab-src/apps/M1Lab/install-app.sh
open ~/Applications/"M1 Server.app"
```

## Cliente (otra Mac)

```bash
export M1LAB_ROLE=client
export M1LAB_HOST=100.x.x.x
export M1LAB_USER=urielnakach
rm -rf ~/Applications/"M1 Server.app" ~/Applications/"M1 Control.app" ~/Applications/M1Lab.app /tmp/m1lab-src
git clone --depth 1 https://github.com/uriel123-coder/m1-remote-lab.git /tmp/m1lab-src
bash /tmp/m1lab-src/apps/M1Lab/install-app.sh
open ~/Applications/"M1 Control.app"
```

Si falla: `cat ~/.m1lab/app.log ~/.m1lab/server.log`
