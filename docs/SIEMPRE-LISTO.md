# Lab siempre listo: batería + sin pantalla de login

## Batería

Esta MacBook Air Intel es vieja: la batería aguanta poco **si va a batería**.
Como lab tiene que ir **siempre enchufada**. Además el lab está configurado para
**no dormir** (así SSH no se cae), y eso gasta más si está desenchufada.

Qué hacer:
- Cargador original (o uno de 30 W+) siempre conectado.
- Pantalla que se apague (el sistema sigue despierto).
- No dejes la tapa cerrada dentro de una mochila encendida.

En el lab:
```bash
pmset -g batt
system_profiler SPPowerDataType | grep -E 'Cycle|Condition|Maximum'
```

## Pantalla de inicio / contraseña

Pasa cuando la Mac **se apaga** (batería a 0, corte de luz, reinicio).
Al encender pide login. Si **FileVault** está ON, ni siquiera hay red todavía:
desde la otra Mac **no** se puede desbloquear.

Arreglo (en el lab, una vez):

1. FileVault OFF: Ajustes → Privacidad y seguridad → FileVault
2. Login automático: Ajustes → Usuarios y grupos → Iniciar sesión automáticamente
3. Pantalla de bloqueo: pedir contraseña = Nunca
4. En M1 Server: botón **Sin login al prender + no dormir**
   o en Terminal del lab:
```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/scripts/macos/09-siempre-listo.sh -o /tmp/s.sh
bash /tmp/s.sh
```
   Pide la contraseña de esa Mac y activa login automático.

`autorestart 1` hace que, si se fue la luz y vuelve, la Mac se encienda sola.
Con login automático entra sola y SSH/Tailscale vuelven.

Nota: login automático + FileVault OFF es cómodo para un lab en casa;
quien tenga la Mac en la mano puede entrar. No lo uses si la dejas en un sitio público.
