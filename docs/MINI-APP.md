# M1Lab — app **nativa** macOS (AppKit / Swift)

Es una **app de Mac real** compilada con Swift (sin tkinter, sin navegador).  
Si viste error **código 134**, era el crash de tkinter: ya está corregido en v3.1.

## Qué puedes hacer

### Modo Cliente (tu Mac)
- Terminal SSH / pantalla / las dos  
- **Bloquear**, **dormir**, **reiniciar**, **apagar** el lab (por SSH)  
- Varios hosts / aparatos  
- Tailscale, copiar ssh, invitar gente  

### Modo Lab (la Mac servidor)
- Ver IPs / Tailscale  
- Abrir Compartir, always-on  
- Bloquear / dormir / reiniciar / apagar **esta** Mac  
- Invitar más personas y aparatos  

## Instalar

**Cliente:**
```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/apps/M1Lab/install-app.sh | M1LAB_ROLE=client M1LAB_HOST=192.168.0.230 M1LAB_USER=urielnakach bash
```

**Lab:**
```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/apps/M1Lab/install-app.sh | M1LAB_ROLE=lab bash
```

Si reinicio/apague remoto pide sudo: se abre Terminal para poner la contraseña del lab.

Más gente: [INVITAR.md](./INVITAR.md)
