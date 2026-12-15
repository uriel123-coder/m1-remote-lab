# M1 Control + M1 Server

Dos apps distintas (mismo instalador, rol fijo):

| Mac | Rol | App | Aspecto |
|-----|-----|-----|---------|
| Lab / Air Intel | `lab` | **M1 Server** | Clara, coral — deja el servidor listo |
| Tu Mac de trabajo | `client` | **M1 Control** | Oscura, teal — entra y controla el lab |

## Lab (servidor)

```bash
export M1LAB_ROLE=lab
rm -rf ~/Applications/"M1 Server.app" ~/Applications/"M1 Control.app" ~/Applications/M1Lab.app /tmp/m1lab-src
git clone --depth 1 https://github.com/uriel123-coder/m1-remote-lab.git /tmp/m1lab-src
bash /tmp/m1lab-src/apps/M1Lab/install-app.sh
open ~/Applications/"M1 Server.app"
```

En la app: Tailscale, Compartir, No dormir, copiar datos, invitar.

## Cliente (tu Mac)

Copia la IP Tailscale del lab (botón “Copiar datos” en M1 Server) y luego:

```bash
export M1LAB_ROLE=client
export M1LAB_HOST=100.x.x.x
export M1LAB_USER=urielnakach
rm -rf ~/Applications/"M1 Server.app" ~/Applications/"M1 Control.app" ~/Applications/M1Lab.app /tmp/m1lab-src
git clone --depth 1 https://github.com/uriel123-coder/m1-remote-lab.git /tmp/m1lab-src
bash /tmp/m1lab-src/apps/M1Lab/install-app.sh
open ~/Applications/"M1 Control.app"
```

En la app: SSH, pantalla, hosts, bloquear/reiniciar/apagar el lab.
