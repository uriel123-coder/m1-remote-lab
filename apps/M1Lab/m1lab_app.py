#!/usr/bin/env python3
"""
M1Lab — mini panel visual para Mac cliente y Mac lab.
Sin Homebrew. Solo Python 3 + tkinter (CLT / macOS).
"""
from __future__ import annotations

import json
import os
import platform
import socket
import subprocess
import threading
import tkinter as tk
from pathlib import Path
from tkinter import messagebox, simpledialog, ttk

APP_NAME = "M1Lab"
CONFIG_DIR = Path.home() / ".m1lab"
CONFIG_FILE = CONFIG_DIR / "ui.json"

# Paleta: pizarra + verde lab (nada púrpura / cream AI-default)
C = {
    "bg": "#12161c",
    "panel": "#1a212b",
    "panel2": "#232c38",
    "border": "#2e3a4a",
    "text": "#e8eef5",
    "muted": "#8b9bb0",
    "accent": "#3dd6c6",
    "accent_dim": "#2a9f93",
    "warn": "#e6b35a",
    "danger": "#e06c75",
    "ok": "#7dcea0",
    "btn": "#243041",
    "btn_hover": "#2f3f54",
}


def run(cmd: list[str], timeout: int = 12) -> tuple[int, str]:
    try:
        p = subprocess.run(
            cmd,
            capture_output=True,
            text=True,
            timeout=timeout,
        )
        out = (p.stdout or "") + (p.stderr or "")
        return p.returncode, out.strip()
    except Exception as e:
        return 1, str(e)


def open_url(url: str) -> None:
    subprocess.Popen(["open", url])


def open_app(name: str) -> None:
    subprocess.Popen(["open", "-a", name])


def load_config() -> dict:
    CONFIG_DIR.mkdir(parents=True, exist_ok=True)
    if CONFIG_FILE.exists():
        try:
            return json.loads(CONFIG_FILE.read_text())
        except Exception:
            pass
    return {
        "role": "auto",
        "hosts": [
            {
                "name": "lab",
                "host": os.environ.get("M1LAB_HOST", "192.168.0.230"),
                "user": os.environ.get("M1LAB_USER", "urielnakach"),
            }
        ],
        "active": 0,
    }


def save_config(cfg: dict) -> None:
    CONFIG_DIR.mkdir(parents=True, exist_ok=True)
    CONFIG_FILE.write_text(json.dumps(cfg, indent=2))


def detect_role() -> str:
    # Heurística: si hay Tailscale.app y hostname parece lab, o env
    env = os.environ.get("M1LAB_ROLE", "").lower()
    if env in ("client", "lab"):
        return env
    chip = platform.processor() or ""
    # El usuario decide en UI; default client en Mac “de trabajo”
    return "client"


def local_ips() -> list[str]:
    ips = []
    try:
        for line in subprocess.check_output(["ifconfig"], text=True).splitlines():
            line = line.strip()
            if line.startswith("inet ") and "127.0.0.1" not in line:
                ips.append(line.split()[1])
    except Exception:
        pass
    return ips


def tailscale_ip() -> str:
    for cmd in (
        ["/Applications/Tailscale.app/Contents/MacOS/Tailscale", "ip", "-4"],
        ["tailscale", "ip", "-4"],
    ):
        code, out = run(cmd, timeout=5)
        if code == 0 and out and out[0].isdigit():
            return out.splitlines()[0].strip()
    return ""


def port_open(host: str, port: int, timeout: float = 2.0) -> bool:
    try:
        with socket.create_connection((host, port), timeout=timeout):
            return True
    except OSError:
        return False


class Pill(tk.Frame):
    def __init__(self, master, text: str, ok: bool = True, **kw):
        super().__init__(master, bg=C["panel"], **kw)
        color = C["ok"] if ok else C["warn"]
        self.dot = tk.Label(self, text="●", fg=color, bg=C["panel"], font=("Helvetica", 10))
        self.dot.pack(side="left", padx=(0, 6))
        self.lbl = tk.Label(
            self, text=text, fg=C["text"], bg=C["panel"], font=("Helvetica", 11)
        )
        self.lbl.pack(side="left")

    def set(self, text: str, ok: bool) -> None:
        self.lbl.config(text=text)
        self.dot.config(fg=C["ok"] if ok else C["warn"])


class Btn(tk.Button):
    def __init__(self, master, text: str, command=None, primary: bool = False, **kw):
        bg = C["accent"] if primary else C["btn"]
        fg = "#0b1210" if primary else C["text"]
        super().__init__(
            master,
            text=text,
            command=command,
            bg=bg,
            fg=fg,
            activebackground=C["accent_dim"] if primary else C["btn_hover"],
            activeforeground=fg,
            relief="flat",
            bd=0,
            padx=14,
            pady=10,
            font=("Helvetica", 12, "bold"),
            cursor="hand2",
            highlightthickness=0,
            **kw,
        )


class M1LabApp(tk.Tk):
    def __init__(self) -> None:
        super().__init__()
        self.cfg = load_config()
        self.role = self.cfg.get("role") or "client"
        if self.role == "auto":
            self.role = detect_role()

        self.title(f"{APP_NAME} — {'Cliente' if self.role == 'client' else 'Lab'}")
        self.geometry("420x620")
        self.minsize(380, 520)
        self.configure(bg=C["bg"])
        self.resizable(True, True)

        self._build()
        self.after(200, self.refresh_status)

    def _build(self) -> None:
        top = tk.Frame(self, bg=C["bg"])
        top.pack(fill="x", padx=18, pady=(18, 8))

        tk.Label(
            top,
            text=APP_NAME,
            fg=C["accent"],
            bg=C["bg"],
            font=("Helvetica", 22, "bold"),
        ).pack(anchor="w")
        self.subtitle = tk.Label(
            top,
            text="",
            fg=C["muted"],
            bg=C["bg"],
            font=("Helvetica", 12),
        )
        self.subtitle.pack(anchor="w", pady=(2, 0))

        # Role switch
        roles = tk.Frame(self, bg=C["bg"])
        roles.pack(fill="x", padx=18, pady=(4, 10))
        Btn(roles, "Modo Cliente", command=lambda: self.set_role("client")).pack(
            side="left", padx=(0, 8)
        )
        Btn(roles, "Modo Lab", command=lambda: self.set_role("lab")).pack(side="left")

        self.body = tk.Frame(self, bg=C["bg"])
        self.body.pack(fill="both", expand=True, padx=18, pady=8)

        self.status_bar = tk.Frame(self, bg=C["panel"], highlightbackground=C["border"], highlightthickness=1)
        self.status_bar.pack(fill="x", padx=18, pady=(0, 14))
        self.pill_net = Pill(self.status_bar, "Red…", ok=False)
        self.pill_net.pack(side="left", padx=12, pady=10)
        self.pill_ts = Pill(self.status_bar, "Tailscale…", ok=False)
        self.pill_ts.pack(side="left", padx=12, pady=10)

        self.render_body()

    def set_role(self, role: str) -> None:
        self.role = role
        self.cfg["role"] = role
        save_config(self.cfg)
        self.title(f"{APP_NAME} — {'Cliente' if role == 'client' else 'Lab'}")
        self.render_body()
        self.refresh_status()

    def clear_body(self) -> None:
        for w in self.body.winfo_children():
            w.destroy()

    def render_body(self) -> None:
        self.clear_body()
        if self.role == "lab":
            self.subtitle.config(text="Panel del servidor (esta Mac lab)")
            self._ui_lab()
        else:
            self.subtitle.config(text="Entra al lab: terminal y pantalla")
            self._ui_client()

    def card(self, parent: tk.Widget) -> tk.Frame:
        f = tk.Frame(parent, bg=C["panel"], highlightbackground=C["border"], highlightthickness=1)
        f.pack(fill="x", pady=(0, 12))
        return f

    def section(self, parent: tk.Widget, title: str) -> tk.Frame:
        c = self.card(parent)
        tk.Label(
            c, text=title, fg=C["muted"], bg=C["panel"], font=("Helvetica", 10, "bold")
        ).pack(anchor="w", padx=14, pady=(12, 6))
        return c

    def active_host(self) -> dict:
        hosts = self.cfg.get("hosts") or []
        if not hosts:
            hosts = [{"name": "lab", "host": "192.168.0.230", "user": "urielnakach"}]
            self.cfg["hosts"] = hosts
        idx = int(self.cfg.get("active") or 0)
        idx = max(0, min(idx, len(hosts) - 1))
        self.cfg["active"] = idx
        return hosts[idx]

    def _ui_client(self) -> None:
        h = self.active_host()
        c = self.section(self.body, "SERVIDOR ACTIVO")
        self.host_lbl = tk.Label(
            c,
            text=f"{h.get('name', 'lab')}  ·  {h.get('user')}@{h.get('host')}",
            fg=C["text"],
            bg=C["panel"],
            font=("Menlo", 12),
        )
        self.host_lbl.pack(anchor="w", padx=14, pady=(0, 12))

        actions = self.section(self.body, "ACCIONES RÁPIDAS")
        inner = tk.Frame(actions, bg=C["panel"])
        inner.pack(fill="x", padx=14, pady=(0, 14))
        Btn(inner, "Terminal SSH", primary=True, command=self.do_ssh).pack(fill="x", pady=4)
        Btn(inner, "Ver pantalla macOS", primary=True, command=self.do_vnc).pack(fill="x", pady=4)
        Btn(inner, "Las dos a la vez", command=self.do_both).pack(fill="x", pady=4)

        more = self.section(self.body, "MÁS")
        m = tk.Frame(more, bg=C["panel"])
        m.pack(fill="x", padx=14, pady=(0, 14))
        Btn(m, "Comprobar estado", command=self.refresh_status).pack(fill="x", pady=4)
        Btn(m, "Abrir Tailscale", command=lambda: open_app("Tailscale")).pack(fill="x", pady=4)
        Btn(m, "Editar / agregar host SSH", command=self.edit_hosts).pack(fill="x", pady=4)
        Btn(m, "Copiar comando ssh", command=self.copy_ssh).pack(fill="x", pady=4)

    def _ui_lab(self) -> None:
        ips = local_ips()
        ts = tailscale_ip()
        info = self.section(self.body, "ESTA MAC (LAB)")
        tk.Label(
            info,
            text=f"Usuario: {os.environ.get('USER', '')}\nLAN: {', '.join(ips) or '—'}\nTailscale: {ts or 'no conectado'}",
            fg=C["text"],
            bg=C["panel"],
            justify="left",
            font=("Menlo", 11),
        ).pack(anchor="w", padx=14, pady=(0, 12))

        act = self.section(self.body, "MANTENER LISTO")
        a = tk.Frame(act, bg=C["panel"])
        a.pack(fill="x", padx=14, pady=(0, 14))
        Btn(a, "Abrir Tailscale", primary=True, command=lambda: open_app("Tailscale")).pack(
            fill="x", pady=4
        )
        Btn(a, "Abrir Compartir (pantalla / SSH)", command=self.open_sharing).pack(
            fill="x", pady=4
        )
        Btn(a, "Aplicar no-dormir + Tailscale al login", command=self.run_always_on).pack(
            fill="x", pady=4
        )
        Btn(a, "Copiar datos de conexión", command=self.copy_lab_info).pack(fill="x", pady=4)

        tip = self.section(self.body, "RECORDATORIO")
        tk.Label(
            tip,
            text="Compartir pantalla ON · Inicio de sesión remoto ON\n"
            "Administración remota OFF (si bloquea pantalla)\n"
            "Mac enchufada · Tailscale misma cuenta",
            fg=C["muted"],
            bg=C["panel"],
            justify="left",
            font=("Helvetica", 11),
        ).pack(anchor="w", padx=14, pady=(0, 12))

    def do_ssh(self) -> None:
        h = self.active_host()
        host, user = h["host"], h["user"]
        script = f'ssh -t {user}@{host}'
        subprocess.Popen(
            [
                "osascript",
                "-e",
                f'tell application "Terminal" to do script "{script}"',
                "-e",
                'tell application "Terminal" to activate',
            ]
        )

    def do_vnc(self) -> None:
        h = self.active_host()
        open_url(f"vnc://{h['user']}@{h['host']}")

    def do_both(self) -> None:
        self.do_vnc()
        self.after(600, self.do_ssh)

    def copy_ssh(self) -> None:
        h = self.active_host()
        cmd = f"ssh {h['user']}@{h['host']}"
        self.clipboard_clear()
        self.clipboard_append(cmd)
        messagebox.showinfo(APP_NAME, f"Copiado:\n{cmd}")

    def copy_lab_info(self) -> None:
        ips = local_ips()
        ts = tailscale_ip()
        user = os.environ.get("USER", "urielnakach")
        best = ts or (ips[0] if ips else "IP")
        block = (
            f"Usuario: {user}\n"
            f"LAN: {', '.join(ips)}\n"
            f"Tailscale: {ts or '(abre Tailscale → Log in)'}\n"
            f"SSH: ssh {user}@{best}\n"
            f"Pantalla: open vnc://{user}@{best}\n"
        )
        self.clipboard_clear()
        self.clipboard_append(block)
        messagebox.showinfo(APP_NAME, "Datos copiados al portapapeles.")

    def open_sharing(self) -> None:
        # Abre ajustes de compartir (varios deep links según macOS)
        for url in (
            "x-apple.systempreferences:com.apple.Sharing-Settings.extension",
            "x-apple.systempreferences:com.apple.preferences.sharing",
        ):
            subprocess.Popen(["open", url])
            break

    def run_always_on(self) -> None:
        script = (
            "curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/"
            "main/scripts/macos/07-always-on-tailscale.sh -o /tmp/m1lab-always.sh "
            "&& bash /tmp/m1lab-always.sh"
        )
        subprocess.Popen(
            [
                "osascript",
                "-e",
                f'tell application "Terminal" to do script "{script}"',
                "-e",
                'tell application "Terminal" to activate',
            ]
        )
        messagebox.showinfo(
            APP_NAME,
            "Se abrió Terminal para aplicar no-dormir + Tailscale al login.\n"
            "Escribe tu contraseña de macOS si la pide.",
        )

    def edit_hosts(self) -> None:
        win = tk.Toplevel(self)
        win.title("Hosts SSH")
        win.configure(bg=C["bg"])
        win.geometry("360x420")
        tk.Label(
            win, text="Hosts guardados", fg=C["accent"], bg=C["bg"], font=("Helvetica", 14, "bold")
        ).pack(anchor="w", padx=14, pady=12)

        lb = tk.Listbox(
            win,
            bg=C["panel"],
            fg=C["text"],
            selectbackground=C["accent_dim"],
            font=("Menlo", 11),
            relief="flat",
            highlightthickness=1,
            highlightbackground=C["border"],
        )
        lb.pack(fill="both", expand=True, padx=14, pady=8)

        def reload_list() -> None:
            lb.delete(0, "end")
            for i, h in enumerate(self.cfg.get("hosts") or []):
                mark = "★ " if i == self.cfg.get("active") else "  "
                lb.insert("end", f"{mark}{h.get('name')}: {h.get('user')}@{h.get('host')}")

        def add_host() -> None:
            name = simpledialog.askstring("Nombre", "Nombre (ej. lab-casa):", parent=win)
            host = simpledialog.askstring("Host", "IP o hostname:", parent=win)
            user = simpledialog.askstring("Usuario", "Usuario SSH:", parent=win, initialvalue="urielnakach")
            if name and host and user:
                self.cfg.setdefault("hosts", []).append(
                    {"name": name, "host": host, "user": user}
                )
                save_config(self.cfg)
                reload_list()

        def use_selected() -> None:
            sel = lb.curselection()
            if not sel:
                return
            self.cfg["active"] = int(sel[0])
            save_config(self.cfg)
            reload_list()
            self.render_body()

        def delete_selected() -> None:
            sel = lb.curselection()
            if not sel:
                return
            idx = int(sel[0])
            hosts = self.cfg.get("hosts") or []
            if len(hosts) <= 1:
                messagebox.showwarning(APP_NAME, "Deja al menos un host.")
                return
            hosts.pop(idx)
            self.cfg["hosts"] = hosts
            self.cfg["active"] = 0
            save_config(self.cfg)
            reload_list()
            self.render_body()

        bf = tk.Frame(win, bg=C["bg"])
        bf.pack(fill="x", padx=14, pady=10)
        Btn(bf, "Agregar", command=add_host).pack(side="left", padx=4)
        Btn(bf, "Usar", primary=True, command=use_selected).pack(side="left", padx=4)
        Btn(bf, "Borrar", command=delete_selected).pack(side="left", padx=4)
        reload_list()

    def refresh_status(self) -> None:
        def work() -> None:
            ts = tailscale_ip()
            if self.role == "client":
                h = self.active_host()
                host = h.get("host", "")
                ssh_ok = port_open(host, 22) if host else False
                vnc_ok = port_open(host, 5900) if host else False
                net_txt = f"SSH {'OK' if ssh_ok else '—'}" + (f" · VNC {'OK' if vnc_ok else '—'}")
                net_ok = ssh_ok
            else:
                ips = local_ips()
                net_txt = f"LAN {ips[0]}" if ips else "Sin IP LAN"
                net_ok = bool(ips)
            ts_txt = f"TS {ts}" if ts else "Tailscale off"
            ts_ok = bool(ts)

            def apply() -> None:
                self.pill_net.set(net_txt, net_ok)
                self.pill_ts.set(ts_txt, ts_ok)
                if self.role == "client" and hasattr(self, "host_lbl"):
                    h = self.active_host()
                    self.host_lbl.config(
                        text=f"{h.get('name', 'lab')}  ·  {h.get('user')}@{h.get('host')}"
                    )

            self.after(0, apply)

        threading.Thread(target=work, daemon=True).start()


def main() -> None:
    app = M1LabApp()
    app.mainloop()


if __name__ == "__main__":
    main()
