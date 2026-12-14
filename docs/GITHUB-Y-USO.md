# Subir a GitHub, instalar y usar

## 1) Subir el proyecto a GitHub

Este chat empezó como **proyecto nuevo** (el código ya está pusheado al branch `main`).

1. En Cursor / Grok Build pulsa **Create repo**.
2. Nombre recomendado: **`m1-remote-lab`** (público o privado).
3. Cuenta GitHub conectada: **uriel123-coder**
4. URL esperada:

```text
https://github.com/uriel123-coder/m1-remote-lab
```

5. En cualquier Mac:

```bash
git clone https://github.com/uriel123-coder/m1-remote-lab.git
cd m1-remote-lab
```

Si eliges otro nombre al crear el repo, cambia la URL del clone.

---

## 2) En la Mac M1 lab (una vez)

```bash
# Aún en macOS:
./install.sh --phase asahi
# …reinicia a Fedora Asahi Minimal…

# Ya en Linux:
export SSH_PUBLIC_KEY="$(cat /ruta/a/tu/id_ed25519.pub)"
sudo -E ./install.sh --phase linux-agent

# Ver cómo conectar:
m1lab connect
```

Dejas la Mac **enchufada**. No vuelves a instalar cada día.

---

## 3) En tu otra Mac / PC (cada día)

```bash
# Tailscale abierto (misma cuenta)
ssh m1-lab
# o Cursor → Remote-SSH → m1-lab
```

---

## 4) Qué tanto puedes hacer

Con `linux-agent` + VPS shell puedes, de forma práctica:

- Entrar por SSH desde Cursor, Termius, Terminal, Claude, Codex  
- Crear proyectos (`m1lab workspace`)  
- Instalar lo que falte (`m1lab get "…"` / `m1lab run`)  
- Docker / Portainer / Cockpit  
- MCP para agentes  
- IA local open source con Ollama (`m1lab install ollama`)  

**Límite del M1 8 GB:** no esperes un cluster Kubernetes enorme ni modelos 70B locales. Sí un lab serio de desarrollo + modelos chicos/medianos cuantizados.

Guías: [`CONECTAR.md`](CONECTAR.md) · [`LISTO-PARA-TODO.md`](LISTO-PARA-TODO.md) · [`IA-OPENSOURCE.md`](IA-OPENSOURCE.md)
