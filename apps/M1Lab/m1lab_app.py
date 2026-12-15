#!/usr/bin/env python3
"""
M1Lab — app nativa macOS (tkinter). Sin navegador.
Cliente + Lab: SSH, pantalla, reinicio, bloqueo, sleep, hosts, invitaciones.
"""
from __future__ import annotations

import json
import os
import socket
import subprocess
import threading
import tkinter as tk
from pathlib import Path
from tkinter import messagebox, simpledialog

APP = "M1Lab"
CFG_DIR = Path.home() / ".m1lab"
CFG_FILE = CFG_DIR / "ui.json"
LOG = CFG_DIR / "app.log"

# Paleta estilo Tailscale+
C = {
    "bg": "#f4f1ec",
    "card": "#ffffff",
    "ink": "#1a1f2c",
    "muted": "#5c6578",
    "line": "#e4e0d8",
    "coral": "#ff6a3d",
    "coral2": "#e8552a",
    "soft": "#ffe8e0",
    "navy": "#243247",
    "ok": "#1f9d6a",
    "warn": "#c98512",
    "btn": "#fbfaf8",
}


def log(msg: str) -> None:
    CFG_DIR.mkdir(parents=True, exist_ok=True)
    try:
        with LOG.open("a", encoding="utf-8") as f:
            f.write(msg + "\n")
    except Exception:
        pass


def run(cmd: list[str], timeout: int = 25) -> tuple[int, str]:
    try:
        p = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
        return p.returncode, ((p.stdout or "") + (p.stderr or "")).strip()
    except Exception as e:
        return 1, str(e)


def pbcopy(text: str) -> None:
    try:
        p = subprocess.Popen(["pbcopy"], stdin=subprocess.PIPE)
        p.communicate(input=text.encode())
    except Exception:
        pass


def load_cfg() -> dict:
    CFG_DIR.mkdir(parents=True, exist_ok=True)
    if CFG_FILE.exists():
        try:
            cfg = json.loads(CFG_FILE.read_text())
            if not cfg.get("hosts"):
                cfg["hosts"] = default_hosts()
            return cfg
        except Exception:
            pass
    cfg = {
        "role": os.environ.get("M1LAB_ROLE", "client"),
        "active": 0,
        "hosts": default_hosts(),
    }
    if cfg["role"] not in ("client", "lab"):
        cfg["role"] = "client"
    save_cfg(cfg)
    return cfg


def default_hosts() -> list:
    return [
        {
            "name": "lab",
            "host": os.environ.get("M1LAB_HOST", "192.168.0.230"),
            "user": os.environ.get("M1LAB_USER", os.environ.get("USER", "urielnakach")),
        }
    ]


def save_cfg(cfg: dict) -> None:
    CFG_DIR.mkdir(parents=True, exist_ok=True)
    CFG_FILE.write_text(json.dumps(cfg, indent=2))


def active_host(cfg: dict) -> dict:
    hosts = cfg.get("hosts") or default_hosts()
    i = int(cfg.get("active") or 0)
    i = max(0, min(i, len(hosts) - 1))
    return hosts[i]


def local_ips() -> list[str]:
    ips = []
    _, out = run(["ifconfig"])
    for line in out.splitlines():
        line = line.strip()
        if line.startswith("inet ") and "127.0.0.1" not in line:
            ips.append(line.split()[1])
    return ips


def tailscale_ip() -> str:
    for cmd in (
        ["/Applications/Tailscale.app/Contents/MacOS/Tailscale", "ip", "-4"],
        ["tailscale", "ip", "-4"],
    ):
        code, out = run(cmd, 5)
        if code == 0 and out and out[0].isdigit():
            return out.splitlines()[0].strip()
    return ""


def port_open(host: str, port: int, t: float = 1.6) -> bool:
    try:
        with socket.create_connection((host, port), timeout=t):
            return True
    except OSError:
        return False


def ssh_base(user: str, host: str) -> list[str]:
    return [
        "ssh",
        "-o",
        "BatchMode=yes",
        "-o",
        "ConnectTimeout=8",
        "-o",
        "StrictHostKeyChecking=accept-new",
        f"{user}@{host}",
    ]


def ssh_run(user: str, host: str, remote: str, timeout: int = 40) -> tuple[int, str]:
    return run(ssh_base(user, host) + [remote], timeout=timeout)


def open_term_ssh(user: str, host: str) -> None:
    script = f"ssh -t {user}@{host}"
    run(
        [
            "osascript",
            "-e",
            f'tell application "Terminal" to do script "{script}"',
            "-e",
            'tell application "Terminal" to activate',
        ]
    )


class Pill(tk.Frame):
    def __init__(self, master, **kw):
        super().__init__(master, bg=C["card"], **kw)
        self.dot = tk.Label(self, text="●", bg=C["card"], fg=C["warn"], font=("Helvetica", 9))
        self.dot.pack(side="left", padx=(0, 6))
        self.lbl = tk.Label(self, text="…", bg=C["card"], fg=C["muted"], font=("Helvetica", 11))
        self.lbl.pack(side="left")

    def set(self, text: str, ok: bool = False) -> None:
        self.lbl.config(text=text, fg=C["ink"] if ok else C["muted"])
        self.dot.config(fg=C["ok"] if ok else C["warn"])


class Btn(tk.Frame):
    def __init__(self, master, title: str, sub: str, cmd, primary=False, danger=False):
        super().__init__(master, bg=C["card"])
        bg = C["coral"] if primary else ("#c94c4c" if danger else C["btn"])
        fg = "#ffffff" if (primary or danger) else C["ink"]
        self.b = tk.Button(
            self,
            text=f"{title}\n{sub}",
            command=cmd,
            bg=bg,
            fg=fg,
            activebackground=C["coral2"] if primary else C["line"],
            activeforeground=fg,
            relief="flat",
            bd=0,
            padx=14,
            pady=12,
            font=("Helvetica", 12, "bold"),
            justify="left",
            anchor="w",
            cursor="hand2",
            highlightthickness=1,
            highlightbackground=C["line"],
        )
        self.b.pack(fill="x")


class M1LabNative(tk.Tk):
    def __init__(self) -> None:
        super().__init__()
        self.cfg = load_cfg()
        self.role = self.cfg.get("role", "client")
        self.title(f"{APP} — nativa")
        self.geometry("420x720")
        self.minsize(400, 640)
        self.configure(bg=C["bg"])
        self._build_chrome()
        self.body = tk.Frame(self, bg=C["bg"])
        self.body.pack(fill="both", expand=True, padx=16, pady=(0, 12))
        self.render()
        self.after(200, self.refresh)

    def _build_chrome(self) -> None:
        top = tk.Frame(self, bg=C["bg"])
        top.pack(fill="x", padx=16, pady=(16, 8))
        tk.Label(top, text="M1Lab", bg=C["bg"], fg=C["navy"], font=("Helvetica", 26, "bold")).pack(
            anchor="w"
        )
        self.sub = tk.Label(
            top, text="App nativa macOS", bg=C["bg"], fg=C["muted"], font=("Helvetica", 12)
        )
        self.sub.pack(anchor="w")

        sw = tk.Frame(self, bg=C["line"])
        sw.pack(fill="x", padx=16, pady=8)
        inner = tk.Frame(sw, bg=C["line"], padx=4, pady=4)
        inner.pack(fill="x")
        self.b_client = tk.Button(
            inner,
            text="Cliente",
            command=lambda: self.set_role("client"),
            relief="flat",
            font=("Helvetica", 12, "bold"),
            cursor="hand2",
        )
        self.b_lab = tk.Button(
            inner,
            text="Lab",
            command=lambda: self.set_role("lab"),
            relief="flat",
            font=("Helvetica", 12, "bold"),
            cursor="hand2",
        )
        self.b_client.pack(side="left", expand=True, fill="x", padx=2)
        self.b_lab.pack(side="left", expand=True, fill="x", padx=2)
        self._paint_role()

        st = tk.Frame(self, bg=C["card"], highlightbackground=C["line"], highlightthickness=1)
        st.pack(fill="x", padx=16, pady=(4, 8))
        row = tk.Frame(st, bg=C["card"])
        row.pack(fill="x", padx=10, pady=10)
        self.p_net = Pill(row)
        self.p_net.pack(side="left", padx=(0, 12))
        self.p_ts = Pill(row)
        self.p_ts.pack(side="left", padx=(0, 12))
        self.p_extra = Pill(row)
        self.p_extra.pack(side="left")

    def _paint_role(self) -> None:
        for b, on in ((self.b_client, self.role == "client"), (self.b_lab, self.role == "lab")):
            b.config(
                bg=C["card"] if on else C["line"],
                fg=C["ink"] if on else C["muted"],
                activebackground=C["card"],
            )

    def set_role(self, role: str) -> None:
        self.role = role
        self.cfg["role"] = role
        save_cfg(self.cfg)
        self._paint_role()
        self.render()
        self.refresh()

    def clear(self) -> None:
        for w in self.body.winfo_children():
            w.destroy()

    def card(self) -> tk.Frame:
        f = tk.Frame(self.body, bg=C["card"], highlightbackground=C["line"], highlightthickness=1)
        f.pack(fill="x", pady=(0, 10))
        return f

    def title_in(self, parent: tk.Widget, text: str) -> None:
        tk.Label(
            parent,
            text=text,
            bg=C["card"],
            fg=C["muted"],
            font=("Helvetica", 9, "bold"),
        ).pack(anchor="w", padx=14, pady=(12, 6))

    def host(self) -> dict:
        return active_host(self.cfg)

    def render(self) -> None:
        self.clear()
        if self.role == "lab":
            self.sub.config(text="Panel del servidor (esta Mac)")
            self._ui_lab()
        else:
            self.sub.config(text="Control remoto del lab")
            self._ui_client()

    def _ui_client(self) -> None:
        h = self.host()
        c = self.card()
        self.title_in(c, "SERVIDOR ACTIVO")
        self.host_lbl = tk.Label(
            c,
            text=f"{h.get('name')}  ·  {h.get('user')}@{h.get('host')}",
            bg=C["card"],
            fg=C["coral2"],
            font=("Menlo", 12),
            justify="left",
        )
        self.host_lbl.pack(anchor="w", padx=14, pady=(0, 12))

        a = self.card()
        self.title_in(a, "CONECTAR")
        box = tk.Frame(a, bg=C["card"])
        box.pack(fill="x", padx=12, pady=(0, 12))
        Btn(box, "Terminal SSH", "Código y shell", self.do_ssh, primary=True).pack(fill="x", pady=4)
        Btn(box, "Pantalla macOS", "Compartir pantalla", self.do_vnc, primary=True).pack(
            fill="x", pady=4
        )
        Btn(box, "Las dos", "VNC + Terminal", self.do_both).pack(fill="x", pady=4)

        p = self.card()
        self.title_in(p, "CONTROL REMOTO")
        box = tk.Frame(p, bg=C["card"])
        box.pack(fill="x", padx=12, pady=(0, 12))
        Btn(box, "Bloquear pantalla", "En el lab", self.do_remote_lock).pack(fill="x", pady=4)
        Btn(box, "Dormir lab", "pmset sleep", self.do_remote_sleep).pack(fill="x", pady=4)
        Btn(box, "Reiniciar lab", "Apaga y prende", lambda: self.do_remote_power("restart"), danger=True).pack(
            fill="x", pady=4
        )
        Btn(box, "Apagar lab", "Shutdown", lambda: self.do_remote_power("halt"), danger=True).pack(
            fill="x", pady=4
        )

        m = self.card()
        self.title_in(m, "MÁS")
        box = tk.Frame(m, bg=C["card"])
        box.pack(fill="x", padx=12, pady=(0, 12))
        Btn(box, "Actualizar estado", "SSH / VNC / Tailscale", self.refresh).pack(fill="x", pady=4)
        Btn(box, "Abrir Tailscale", "Misma cuenta", self.open_ts).pack(fill="x", pady=4)
        Btn(box, "Hosts / más aparatos", "Agregar IPs", self.edit_hosts).pack(fill="x", pady=4)
        Btn(box, "Copiar ssh", "Portapapeles", self.copy_ssh).pack(fill="x", pady=4)
        Btn(box, "Cómo invitar gente", "Más personas", self.invite).pack(fill="x", pady=4)

    def _ui_lab(self) -> None:
        ips = local_ips()
        ts = tailscale_ip()
        c = self.card()
        self.title_in(c, "ESTA MAC")
        tk.Label(
            c,
            text=f"Usuario: {os.environ.get('USER','')}\nLAN: {', '.join(ips) or '—'}\nTailscale: {ts or 'off'}",
            bg=C["card"],
            fg=C["ink"],
            justify="left",
            font=("Menlo", 11),
        ).pack(anchor="w", padx=14, pady=(0, 12))

        a = self.card()
        self.title_in(a, "MANTENER LISTO")
        box = tk.Frame(a, bg=C["card"])
        box.pack(fill="x", padx=12, pady=(0, 12))
        Btn(box, "Abrir Tailscale", "Login si hace falta", self.open_ts, primary=True).pack(
            fill="x", pady=4
        )
        Btn(box, "Ajustes → Compartir", "SSH y pantalla", self.open_sharing, primary=True).pack(
            fill="x", pady=4
        )
        Btn(box, "No dormir + Tailscale al login", "Always-on", self.always_on).pack(fill="x", pady=4)
        Btn(box, "Copiar datos de conexión", "Para otras Macs", self.copy_lab).pack(fill="x", pady=4)
        Btn(box, "Invitar más personas / aparatos", "Tarjeta + Tailscale", self.invite).pack(
            fill="x", pady=4
        )

        p = self.card()
        self.title_in(p, "ESTA MAC — ENERGÍA")
        box = tk.Frame(p, bg=C["card"])
        box.pack(fill="x", padx=12, pady=(0, 12))
        Btn(box, "Bloquear pantalla", "Ahora", self.local_lock).pack(fill="x", pady=4)
        Btn(box, "Dormir", "Sleep", self.local_sleep).pack(fill="x", pady=4)
        Btn(box, "Reiniciar", "Reinicia esta Mac", lambda: self.local_power("restart"), danger=True).pack(
            fill="x", pady=4
        )
        Btn(box, "Apagar", "Apaga esta Mac", lambda: self.local_power("halt"), danger=True).pack(
            fill="x", pady=4
        )

    # —— actions ——
    def bg(self, fn) -> None:
        threading.Thread(target=fn, daemon=True).start()

    def do_ssh(self) -> None:
        h = self.host()
        open_term_ssh(h["user"], h["host"])

    def do_vnc(self) -> None:
        h = self.host()
        run(["open", f"vnc://{h['user']}@{h['host']}"])

    def do_both(self) -> None:
        self.do_vnc()
        self.after(500, self.do_ssh)

    def open_ts(self) -> None:
        if Path("/Applications/Tailscale.app").exists():
            run(["open", "-a", "Tailscale"])
        else:
            run(["open", "https://tailscale.com/download/mac"])

    def open_sharing(self) -> None:
        run(["open", "x-apple.systempreferences:com.apple.Sharing-Settings.extension"])

    def always_on(self) -> None:
        script = (
            "curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/"
            "main/scripts/macos/07-always-on-tailscale.sh -o /tmp/a.sh && bash /tmp/a.sh"
        )
        run(
            [
                "osascript",
                "-e",
                f'tell application "Terminal" to do script "{script}"',
                "-e",
                'tell application "Terminal" to activate',
            ]
        )
        messagebox.showinfo(APP, "Se abrió Terminal para always-on.")

    def invite(self) -> None:
        script = (
            "curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/"
            "main/scripts/macos/08-invitar-acceso.sh | bash"
        )
        run(
            [
                "osascript",
                "-e",
                f'tell application "Terminal" to do script "{script}"',
                "-e",
                'tell application "Terminal" to activate',
            ]
        )

    def copy_ssh(self) -> None:
        h = self.host()
        cmd = f"ssh {h['user']}@{h['host']}"
        pbcopy(cmd)
        messagebox.showinfo(APP, f"Copiado:\n{cmd}")

    def copy_lab(self) -> None:
        ips = local_ips()
        ts = tailscale_ip()
        me = os.environ.get("USER", "user")
        best = ts or (ips[0] if ips else "IP")
        block = (
            f"Usuario: {me}\nLAN: {', '.join(ips)}\nTailscale: {ts or '(login)'}\n"
            f"SSH: ssh {me}@{best}\nPantalla: open vnc://{me}@{best}\n"
        )
        pbcopy(block)
        messagebox.showinfo(APP, "Datos copiados.")

    def local_lock(self) -> None:
        # Cmd+Ctrl+Q vía AppleScript / pmset
        run(["pmset", "displaysleepnow"])
        run(
            [
                "osascript",
                "-e",
                'tell application "System Events" to keystroke "q" using {command down, control down}',
            ]
        )

    def local_sleep(self) -> None:
        if messagebox.askyesno(APP, "¿Dormir esta Mac ahora?"):
            run(["pmset", "sleepnow"])

    def local_power(self, kind: str) -> None:
        if kind == "restart":
            if not messagebox.askyesno(APP, "¿REINICIAR esta Mac ahora?"):
                return
            run(["osascript", "-e", 'tell app "System Events" to restart'])
        else:
            if not messagebox.askyesno(APP, "¿APAGAR esta Mac ahora?"):
                return
            run(["osascript", "-e", 'tell app "System Events" to shut down'])

    def do_remote_lock(self) -> None:
        h = self.host()

        def work() -> None:
            # Intenta sin contraseña (llave SSH). Si falla, abre Terminal interactivo.
            code, out = ssh_run(
                h["user"],
                h["host"],
                "pmset displaysleepnow; osascript -e 'tell application \"System Events\" to keystroke \"q\" using {command down, control down}' || true",
            )
            self.after(
                0,
                lambda: messagebox.showinfo(
                    APP,
                    "Bloqueo enviado."
                    if code == 0
                    else f"No pude por SSH automático.\nAbre Terminal SSH y bloquea a mano.\n{out[:300]}",
                ),
            )

        self.bg(work)

    def do_remote_sleep(self) -> None:
        if not messagebox.askyesno(APP, "¿Dormir el lab remoto?"):
            return
        h = self.host()

        def work() -> None:
            code, out = ssh_run(h["user"], h["host"], "pmset sleepnow")
            self.after(
                0,
                lambda: messagebox.showinfo(
                    APP, "Sleep enviado." if code == 0 else f"Falló:\n{out[:400]}"
                ),
            )

        self.bg(work)

    def do_remote_power(self, kind: str) -> None:
        label = "REINICIAR" if kind == "restart" else "APAGAR"
        if not messagebox.askyesno(APP, f"¿Seguro que quieres {label} el lab remoto?"):
            return
        h = self.host()
        remote = "sudo -n shutdown -r now" if kind == "restart" else "sudo -n shutdown -h now"

        def work() -> None:
            code, out = ssh_run(h["user"], h["host"], remote, timeout=15)
            if code != 0:
                # Abrir sesión interactiva para que pongan password de sudo
                cmd = (
                    f"ssh -t {h['user']}@{h['host']} "
                    + ("'sudo shutdown -r now'" if kind == "restart" else "'sudo shutdown -h now'")
                )
                run(
                    [
                        "osascript",
                        "-e",
                        f'tell application "Terminal" to do script "{cmd}"',
                        "-e",
                        'tell application "Terminal" to activate',
                    ]
                )
                self.after(
                    0,
                    lambda: messagebox.showinfo(
                        APP,
                        "Se abrió Terminal: confirma la contraseña de sudo en el lab.",
                    ),
                )
            else:
                self.after(0, lambda: messagebox.showinfo(APP, f"{label} enviado."))

        self.bg(work)

    def edit_hosts(self) -> None:
        win = tk.Toplevel(self)
        win.title("Hosts / aparatos")
        win.configure(bg=C["bg"])
        win.geometry("380x420")
        tk.Label(win, text="Labs / aparatos", bg=C["bg"], fg=C["navy"], font=("Helvetica", 16, "bold")).pack(
            anchor="w", padx=14, pady=12
        )
        lb = tk.Listbox(
            win,
            bg=C["card"],
            fg=C["ink"],
            font=("Menlo", 11),
            relief="flat",
            highlightthickness=1,
            highlightbackground=C["line"],
        )
        lb.pack(fill="both", expand=True, padx=14, pady=8)

        def reload() -> None:
            lb.delete(0, "end")
            for i, h in enumerate(self.cfg.get("hosts") or []):
                mark = "★ " if i == self.cfg.get("active") else "  "
                lb.insert("end", f"{mark}{h['name']}: {h['user']}@{h['host']}")

        def add() -> None:
            name = simpledialog.askstring("Nombre", "Ej. lab-casa / mini-pc:", parent=win)
            host = simpledialog.askstring("IP / host", "100.x o 192.168.x:", parent=win)
            user = simpledialog.askstring(
                "Usuario", "Usuario SSH:", parent=win, initialvalue="urielnakach"
            )
            if name and host and user:
                self.cfg.setdefault("hosts", []).append({"name": name, "host": host, "user": user})
                save_cfg(self.cfg)
                reload()
                self.render()

        def use() -> None:
            sel = lb.curselection()
            if not sel:
                return
            self.cfg["active"] = int(sel[0])
            save_cfg(self.cfg)
            reload()
            self.render()
            self.refresh()

        def delete() -> None:
            sel = lb.curselection()
            if not sel:
                return
            hosts = self.cfg.get("hosts") or []
            if len(hosts) <= 1:
                messagebox.showwarning(APP, "Deja al menos uno.")
                return
            hosts.pop(int(sel[0]))
            self.cfg["hosts"] = hosts
            self.cfg["active"] = 0
            save_cfg(self.cfg)
            reload()
            self.render()

        bf = tk.Frame(win, bg=C["bg"])
        bf.pack(fill="x", padx=14, pady=10)
        for text, cmd, prim in (
            ("Agregar", add, False),
            ("Usar", use, True),
            ("Borrar", delete, False),
        ):
            tk.Button(
                bf,
                text=text,
                command=cmd,
                bg=C["coral"] if prim else C["card"],
                fg="#fff" if prim else C["ink"],
                relief="flat",
                padx=10,
                pady=8,
                font=("Helvetica", 11, "bold"),
            ).pack(side="left", padx=4)
        reload()

    def refresh(self) -> None:
        def work() -> None:
            ts = tailscale_ip()
            if self.role == "lab":
                ips = local_ips()
                net_ok = bool(ips)
                net = f"LAN {ips[0]}" if ips else "Sin LAN"
                extra_ok = True
                extra = "Lab local"
            else:
                h = self.host()
                host = h.get("host", "")
                ssh_ok = port_open(host, 22) if host else False
                vnc_ok = port_open(host, 5900) if host else False
                net_ok = ssh_ok
                net = "SSH OK" if ssh_ok else "SSH —"
                extra_ok = vnc_ok
                extra = "VNC OK" if vnc_ok else "VNC —"
            ts_ok = bool(ts)
            ts_txt = f"TS {ts}" if ts else "Tailscale off"

            def apply() -> None:
                self.p_net.set(net, net_ok)
                self.p_ts.set(ts_txt, ts_ok)
                self.p_extra.set(extra, extra_ok)
                if self.role == "client" and hasattr(self, "host_lbl"):
                    h = self.host()
                    self.host_lbl.config(text=f"{h.get('name')}  ·  {h.get('user')}@{h.get('host')}")

            self.after(0, apply)

        self.bg(work)


def main() -> None:
    log("=== M1Lab native start 3.0.1 ===")
    try:
        app = M1LabNative()
        app.mainloop()
    except Exception as e:
        log(f"FATAL: {e}")
        try:
            from tkinter import messagebox

            r = tk.Tk()
            r.withdraw()
            messagebox.showerror(APP, f"No pudo iniciar:\n{e}\n\nMira ~/.m1lab/app.log")
        except Exception:
            pass
        raise


if __name__ == "__main__":
    main()
