#!/usr/bin/env python3
"""
M1Lab — app premium estable (servidor local + ventana nativa keep-alive).
La ventana nativa evita que macOS cierre el proceso al abrir el panel web.
"""
from __future__ import annotations

import json
import os
import socket
import subprocess
import sys
import threading
import time
import traceback
import webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlparse

ROOT = Path(__file__).resolve().parent
UI_CANDIDATES = [
    ROOT / "ui",
    ROOT / "Resources" / "ui",
    Path(getattr(sys, "_MEIPASS", ROOT)) / "ui",  # type: ignore[arg-type]
]
CONFIG_DIR = Path.home() / ".m1lab"
CONFIG_FILE = CONFIG_DIR / "ui.json"
LOG_FILE = CONFIG_DIR / "app.log"
PORT_FILE = CONFIG_DIR / "ui.port"


def log(msg: str) -> None:
    CONFIG_DIR.mkdir(parents=True, exist_ok=True)
    line = f"{time.strftime('%Y-%m-%d %H:%M:%S')} {msg}\n"
    try:
        with LOG_FILE.open("a", encoding="utf-8") as f:
            f.write(line)
    except Exception:
        pass
    print(msg, flush=True)


def find_ui() -> Path:
    for p in UI_CANDIDATES:
        if (p / "index.html").exists():
            return p
    raise FileNotFoundError("No se encontró ui/index.html")


def run(cmd: list[str], timeout: int = 20) -> tuple[int, str]:
    try:
        p = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
        return p.returncode, ((p.stdout or "") + (p.stderr or "")).strip()
    except Exception as e:
        return 1, str(e)


def pbcopy(text: str) -> None:
    try:
        p = subprocess.Popen(["pbcopy"], stdin=subprocess.PIPE)
        p.communicate(input=text.encode("utf-8"))
    except Exception:
        pass


def load_config() -> dict:
    CONFIG_DIR.mkdir(parents=True, exist_ok=True)
    if CONFIG_FILE.exists():
        try:
            cfg = json.loads(CONFIG_FILE.read_text())
            if not cfg.get("hosts"):
                cfg["hosts"] = [
                    {
                        "name": "lab",
                        "host": os.environ.get("M1LAB_HOST", "192.168.0.230"),
                        "user": os.environ.get("M1LAB_USER", os.environ.get("USER", "user")),
                    }
                ]
            return cfg
        except Exception:
            pass
    role = os.environ.get("M1LAB_ROLE", "client")
    host = os.environ.get("M1LAB_HOST", "192.168.0.230")
    user = os.environ.get("M1LAB_USER", os.environ.get("USER", "urielnakach"))
    cfg = {
        "role": role if role in ("client", "lab") else "client",
        "active": 0,
        "hosts": [{"name": "lab", "host": host, "user": user}],
    }
    save_config(cfg)
    return cfg


def save_config(cfg: dict) -> None:
    CONFIG_DIR.mkdir(parents=True, exist_ok=True)
    CONFIG_FILE.write_text(json.dumps(cfg, indent=2))


def active_host(cfg: dict) -> dict:
    hosts = cfg.get("hosts") or [{"name": "lab", "host": "127.0.0.1", "user": "user"}]
    idx = int(cfg.get("active") or 0)
    idx = max(0, min(idx, len(hosts) - 1))
    return hosts[idx]


def local_ips() -> list[str]:
    ips: list[str] = []
    code, out = run(["ifconfig"])
    if code != 0:
        return ips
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
        code, out = run(cmd, timeout=5)
        if code == 0 and out and out[0].isdigit():
            return out.splitlines()[0].strip()
    return ""


def port_open(host: str, port: int, timeout: float = 1.8) -> bool:
    try:
        with socket.create_connection((host, port), timeout=timeout):
            return True
    except OSError:
        return False


def remote_login_guess() -> bool:
    _, out = run(["systemsetup", "-getremotelogin"])
    if "On" in out:
        return True
    _, out = run(["sudo", "-n", "systemsetup", "-getremotelogin"])
    return "On" in out


def open_terminal_ssh(user: str, host: str) -> None:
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


def do_action(name: str, cfg: dict) -> dict:
    h = active_host(cfg)
    user, host = h.get("user", "user"), h.get("host", "127.0.0.1")

    if name == "ssh":
        open_terminal_ssh(user, host)
        return {"message": f"Terminal → {user}@{host}"}
    if name == "vnc":
        run(["open", f"vnc://{user}@{host}"])
        return {"message": "Abriendo pantalla…"}
    if name == "both":
        run(["open", f"vnc://{user}@{host}"])
        time.sleep(0.45)
        open_terminal_ssh(user, host)
        return {"message": "Pantalla + Terminal"}
    if name == "tailscale":
        if Path("/Applications/Tailscale.app").exists():
            run(["open", "-a", "Tailscale"])
        else:
            run(["open", "https://tailscale.com/download/mac"])
        return {"message": "Tailscale"}
    if name == "sharing":
        run(["open", "x-apple.systempreferences:com.apple.Sharing-Settings.extension"])
        return {"message": "Ajustes → Compartir"}
    if name == "always-on":
        script = (
            "curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/"
            "main/scripts/macos/07-always-on-tailscale.sh -o /tmp/m1lab-always.sh "
            "&& bash /tmp/m1lab-always.sh"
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
        return {"message": "Always-on en Terminal…"}
    if name == "copy-ssh":
        cmd = f"ssh {user}@{host}"
        pbcopy(cmd)
        return {"message": "ssh copiado", "clipboard": cmd}
    if name == "copy-lab":
        ips = local_ips()
        ts = tailscale_ip()
        me = os.environ.get("USER", user)
        best = ts or (ips[0] if ips else "IP")
        block = (
            f"Usuario: {me}\nLAN: {', '.join(ips)}\nTailscale: {ts or '(login)'}\n"
            f"SSH: ssh {me}@{best}\nPantalla: open vnc://{me}@{best}\n"
            f"Invitar más gente: misma red Tailscale + Remote Login ON\n"
        )
        pbcopy(block)
        return {"message": "Datos copiados", "clipboard": block}
    if name == "invite":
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
        return {"message": "Guía para invitar personas…"}
    return {"message": f"Acción desconocida: {name}"}


class Handler(BaseHTTPRequestHandler):
    ui_dir: Path = Path(".")

    def log_message(self, fmt: str, *args) -> None:
        log("HTTP " + (fmt % args))

    def _json(self, code: int, obj: dict | list) -> None:
        raw = json.dumps(obj).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(raw)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(raw)

    def _read_json(self) -> dict:
        n = int(self.headers.get("Content-Length") or 0)
        if n <= 0:
            return {}
        return json.loads(self.rfile.read(n).decode("utf-8"))

    def do_GET(self) -> None:
        path = urlparse(self.path).path
        if path == "/api/bootstrap":
            cfg = load_config()
            return self._json(200, {"role": cfg.get("role", "client"), "config": cfg})
        if path == "/api/config":
            return self._json(200, load_config())
        if path == "/api/status":
            cfg = load_config()
            role = cfg.get("role", "client")
            ts = tailscale_ip()
            payload: dict = {
                "role": role,
                "config": cfg,
                "tailscale": ts,
                "user": os.environ.get("USER", ""),
                "lan_ips": local_ips(),
            }
            if role == "lab":
                payload["remote_login"] = remote_login_guess()
            else:
                h = active_host(cfg)
                host = h.get("host", "")
                payload["ssh_ok"] = port_open(host, 22) if host else False
                payload["vnc_ok"] = port_open(host, 5900) if host else False
            return self._json(200, payload)

        rel = path.lstrip("/") or "index.html"
        if ".." in rel:
            self.send_error(400)
            return
        file_path = self.ui_dir / rel
        if not file_path.exists():
            self.send_error(404)
            return
        data = file_path.read_bytes()
        ctype = "text/plain"
        if rel.endswith(".html"):
            ctype = "text/html; charset=utf-8"
        elif rel.endswith(".css"):
            ctype = "text/css; charset=utf-8"
        elif rel.endswith(".js"):
            ctype = "application/javascript; charset=utf-8"
        elif rel.endswith(".svg"):
            ctype = "image/svg+xml"
        elif rel.endswith(".png"):
            ctype = "image/png"
        elif rel.endswith(".jpg") or rel.endswith(".jpeg"):
            ctype = "image/jpeg"
        self.send_response(200)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_POST(self) -> None:
        path = urlparse(self.path).path
        body = self._read_json()
        cfg = load_config()
        if path == "/api/role":
            role = body.get("role")
            if role in ("client", "lab"):
                cfg["role"] = role
                save_config(cfg)
            return self._json(200, {"ok": True, "role": cfg.get("role")})
        if path == "/api/hosts":
            cfg.setdefault("hosts", []).append(
                {
                    "name": body.get("name", "lab"),
                    "host": body.get("host", ""),
                    "user": body.get("user", "urielnakach"),
                }
            )
            save_config(cfg)
            return self._json(200, cfg)
        if path == "/api/hosts/active":
            cfg["active"] = int(body.get("index") or 0)
            save_config(cfg)
            return self._json(200, cfg)
        if path == "/api/action":
            return self._json(200, do_action(str(body.get("action") or ""), cfg))
        self.send_error(404)


def free_port() -> int:
    s = socket.socket()
    s.bind(("127.0.0.1", 0))
    port = s.getsockname()[1]
    s.close()
    return port


def open_ui(url: str) -> None:
    # Lo más estable en macOS: `open` nativo (no depende de Chrome)
    code, out = run(["open", url])
    if code != 0:
        log(f"open falló: {out}; usando webbrowser")
        webbrowser.open(url)


def start_server(ui_dir: Path) -> tuple[ThreadingHTTPServer, str]:
    port = free_port()
    PORT_FILE.write_text(str(port))
    Handler.ui_dir = ui_dir
    server = ThreadingHTTPServer(("127.0.0.1", port), Handler)
    url = f"http://127.0.0.1:{port}/"
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server, url


def run_native_shell(url: str) -> None:
    """Ventana nativa mínima: mantiene vivo el .app en macOS."""
    try:
        import tkinter as tk
    except Exception as e:
        log(f"tkinter no disponible ({e}); keep-alive por sleep")
        open_ui(url)
        while True:
            time.sleep(3600)

    root = tk.Tk()
    root.title("M1Lab")
    root.geometry("360x210")
    root.configure(bg="#f4f1ec")
    root.resizable(False, False)

    tk.Label(
        root,
        text="M1Lab",
        fg="#243247",
        bg="#f4f1ec",
        font=("Helvetica", 22, "bold"),
    ).pack(pady=(22, 4))
    tk.Label(
        root,
        text="El panel está activo.\nNo cierres esta ventana.",
        fg="#5c6578",
        bg="#f4f1ec",
        font=("Helvetica", 12),
        justify="center",
    ).pack()

    def reopen() -> None:
        open_ui(url)

    btn = tk.Button(
        root,
        text="Abrir panel premium",
        command=reopen,
        bg="#FF6A3D",
        fg="#ffffff",
        activebackground="#e8552a",
        activeforeground="#ffffff",
        relief="flat",
        padx=16,
        pady=10,
        font=("Helvetica", 12, "bold"),
        cursor="hand2",
    )
    btn.pack(pady=18)

    tk.Label(
        root,
        text=url,
        fg="#8a93a3",
        bg="#f4f1ec",
        font=("Menlo", 9),
    ).pack()

    root.after(350, reopen)

    def on_close() -> None:
        log("Usuario cerró la ventana keep-alive — saliendo")
        root.destroy()

    root.protocol("WM_DELETE_WINDOW", on_close)
    root.mainloop()


def main() -> None:
    try:
        CONFIG_DIR.mkdir(parents=True, exist_ok=True)
        log("=== M1Lab start ===")
        ui = find_ui()
        log(f"UI: {ui}")
        load_config()
        _server, url = start_server(ui)
        log(f"Serving {url}")
        run_native_shell(url)
    except Exception:
        log(traceback.format_exc())
        # Último recurso: no salir en silencio
        try:
            import tkinter as tk
            from tkinter import messagebox

            r = tk.Tk()
            r.withdraw()
            messagebox.showerror(
                "M1Lab",
                f"No pudo iniciar.\nRevisa ~/.m1lab/app.log\n\n{traceback.format_exc()[-500:]}",
            )
        except Exception:
            pass
        sys.exit(1)


if __name__ == "__main__":
    main()
