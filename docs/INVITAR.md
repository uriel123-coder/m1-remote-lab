# Invitar a más personas al lab

## Lo más fácil (Tailscale)

1. Tú (dueño): https://login.tailscale.com/admin → **Users** → invitar  
2. Ellos instalan Tailscale y aceptan  
3. En la Mac lab: **Compartir → Inicio de sesión remoto** y **Compartir pantalla** con esos usuarios  

## Comando en la Mac lab

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/scripts/macos/08-invitar-acceso.sh | bash
```

Imprime una **tarjeta** para mandarles (también la copia) y abre Ajustes / Tailscale admin.

## Qué les mandas

```text
1) Instala Tailscale y entra con la invitación
2) ssh USUARIO@100.x.x.x
3) Pantalla: open vnc://USUARIO@100.x.x.x
4) App:
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/apps/M1Lab/install-app.sh | M1LAB_ROLE=client M1LAB_HOST=100.x.x.x M1LAB_USER=USUARIO bash
```

## Seguridad

- Prefiere **un usuario por persona** en la Mac lab  
- O **llaves SSH** (`ssh-copy-id`) en vez de compartir la misma contraseña  
