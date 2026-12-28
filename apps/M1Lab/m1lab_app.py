#!/usr/bin/env python3
"""
M1Lab motor HTTP — usado por la app nativa de escritorio (WKWebView).
Sin tkinter. Con --serve-only no abre el navegador (la app nativa carga la UI).
"""
from __future__ import annotations

import json
import os
import socket
import subprocess
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlparse

ROOT = Path(__file__).resolve().parent
UI = ROOT / "ui"
CFG_DIR = Path.home() / ".m1lab"
CFG_FILE = CFG_DIR / "ui.json"
PORT_FILE = CFG_DIR / "port"
LOG = CFG_DIR / "app.log"
VERSION = "3.5.0-nolock"


def log(msg: str) -> None:
    CFG_DIR.mkdir(parents=True, exist_ok=True)
    try:
        with LOG.open("a", encoding="utf-8") as f:
            f.write(time.strftime("%H:%M:%S ") + msg + "\n")
    except Exception:
        pass
    print(msg, flush=True)


def run(cmd: list[str], timeout: int = 30) -> tuple[int, str]:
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
    # El rol de la instalación (env) manda: cada Mac queda fija
    env_role = os.environ.get("M1LAB_ROLE", "")
    host = os.environ.get("M1LAB_HOST", "192.168.0.230")
    user = os.environ.get("M1LAB_USER", os.environ.get("USER", "urielnakach"))
    cfg = {
        "role": "lab",
        "active": 0,
        "hosts": [{"name": "lab", "host": host, "user": user}],
    }
    if CFG_FILE.exists():
        try:
            loaded = json.loads(CFG_FILE.read_text())
            if isinstance(loaded, dict):
                cfg.update(loaded)
        except Exception:
            pass
    if env_role in ("client", "lab"):
        cfg["role"] = env_role
    elif cfg.get("role") not in ("client", "lab"):
        cfg["role"] = "lab"
    # Hosts: si hay env host, asegura el primero
    if not cfg.get("hosts"):
        cfg["hosts"] = [{"name": "lab", "host": host, "user": user}]
    save_cfg(cfg)
    return cfg


def save_cfg(cfg: dict) -> None:
    CFG_DIR.mkdir(parents=True, exist_ok=True)
    CFG_FILE.write_text(json.dumps(cfg, indent=2))


def host_of(cfg: dict) -> dict:
    hosts = cfg.get("hosts") or [{"name": "lab", "host": "127.0.0.1", "user": "user"}]
    i = max(0, min(int(cfg.get("active") or 0), len(hosts) - 1))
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
    for c in (
        ["/Applications/Tailscale.app/Contents/MacOS/Tailscale", "ip", "-4"],
        ["tailscale", "ip", "-4"],
    ):
        code, out = run(c, 5)
        if code == 0 and out and out[0].isdigit():
            return out.splitlines()[0].strip()
    return ""


def port_open(host: str, port: int) -> bool:
    try:
        with socket.create_connection((host, port), timeout=1.5):
            return True
    except OSError:
        return False


def open_ssh(user: str, host: str) -> None:
    s = f"ssh -t {user}@{host}"
    run(
        [
            "osascript",
            "-e",
            f'tell application "Terminal" to do script "{s}"',
            "-e",
            'tell application "Terminal" to activate',
        ]
    )


def action(name: str, cfg: dict) -> dict:
    h = host_of(cfg)
    user, host = h.get("user", "user"), h.get("host", "127.0.0.1")

    if name == "ssh":
        open_ssh(user, host)
        return {"message": f"SSH {user}@{host}"}
    if name == "vnc":
        run(["open", f"vnc://{user}@{host}"])
        return {"message": "Pantalla"}
    if name == "both":
        run(["open", f"vnc://{user}@{host}"])
        time.sleep(0.4)
        open_ssh(user, host)
        return {"message": "SSH + pantalla"}
    if name == "tailscale":
        if Path("/Applications/Tailscale.app").exists():
            run(["open", "-a", "Tailscale"])
        else:
            run(["open", "https://tailscale.com/download/mac"])
        return {"message": "Tailscale"}
    if name == "sharing":
        run(["open", "x-apple.systempreferences:com.apple.Sharing-Settings.extension"])
        return {"message": "Compartir"}
    if name == "always-on" or name == "no-login":
        # Preferir script empaquetado en la app; si no, bajar fresco
        local_script = ROOT / "scripts" / "09-siempre-listo.sh"
        if local_script.is_file():
            cmd = f'bash "{local_script}"'
        else:
            cmd = (
                "curl -fsSL https://raw.githubusercontent.com/uriel123-coder/"
                "m1-remote-lab/main/scripts/macos/09-siempre-listo.sh -o /tmp/s.sh && bash /tmp/s.sh"
            )
        # Escapar comillas para AppleScript
        cmd_as = cmd.replace("\\", "\\\\").replace('"', '\\"')
        run(
            [
                "osascript",
                "-e",
                f'tell application "Terminal" to do script "{cmd_as}"',
                "-e",
                'tell application "Terminal" to activate',
            ]
        )
        return {
            "message": "Abre Terminal: contraseña + sin login al arrancar"
            if name == "no-login"
            else "Always-on / sin login"
        }
    if name == "invite":
        cmd = "curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/scripts/macos/08-invitar-acceso.sh | bash"
        run(
            [
                "osascript",
                "-e",
                f'tell application "Terminal" to do script "{cmd}"',
                "-e",
                'tell application "Terminal" to activate',
            ]
        )
        return {"message": "Invitar"}
    if name == "copy-ssh":
        cmd = f"ssh {user}@{host}"
        pbcopy(cmd)
        return {"message": "Copiado", "clipboard": cmd}
    if name == "copy-lab":
        ips = local_ips()
        ts = tailscale_ip()
        me = os.environ.get("USER", user)
        best = ts or (ips[0] if ips else "IP")
        block = f"Usuario: {me}\nLAN: {', '.join(ips)}\nTS: {ts or '-'}\nssh {me}@{best}\nopen vnc://{me}@{best}\n"
        pbcopy(block)
        return {"message": "Datos copiados", "clipboard": block}
    if name == "lock-local":
        run(["pmset", "displaysleepnow"])
        return {"message": "Pantalla bloqueada"}
    if name == "sleep-local":
        run(["pmset", "sleepnow"])
        return {"message": "Sleep"}
    if name == "restart-local":
        run(["osascript", "-e", 'tell app "System Events" to restart'])
        return {"message": "Reiniciando…"}
    if name == "halt-local":
        run(["osascript", "-e", 'tell app "System Events" to shut down'])
        return {"message": "Apagando…"}
    if name == "lock-remote":
        run(
            [
                "ssh",
                "-o",
                "ConnectTimeout=8",
                f"{user}@{host}",
                "pmset displaysleepnow || true",
            ]
        )
        return {"message": "Lock remoto enviado"}
    if name == "restart-remote":
        cmd = f"ssh -t {user}@{host} 'sudo shutdown -r now'"
        run(
            [
                "osascript",
                "-e",
                f'tell application "Terminal" to do script "{cmd}"',
                "-e",
                'tell application "Terminal" to activate',
            ]
        )
        return {"message": "Reinicio remoto (Terminal)"}
    if name == "halt-remote":
        cmd = f"ssh -t {user}@{host} 'sudo shutdown -h now'"
        run(
            [
                "osascript",
                "-e",
                f'tell application "Terminal" to do script "{cmd}"',
                "-e",
                'tell application "Terminal" to activate',
            ]
        )
        return {"message": "Apagado remoto (Terminal)"}
    return {"message": f"Desconocido: {name}"}


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args) -> None:
        pass

    def _json(self, code: int, obj) -> None:
        raw = json.dumps(obj).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(raw)))
        self.end_headers()
        self.wfile.write(raw)

    def _body(self) -> dict:
        n = int(self.headers.get("Content-Length") or 0)
        if not n:
            return {}
        return json.loads(self.rfile.read(n))

    def do_GET(self) -> None:
        path = urlparse(self.path).path
        cfg = load_cfg()
        if path == "/api/bootstrap":
            return self._json(200, {"role": cfg.get("role", "lab"), "config": cfg, "version": VERSION})
        if path == "/api/config":
            return self._json(200, cfg)
        if path == "/api/status":
            role = cfg.get("role", "lab")
            ts = tailscale_ip()
            payload = {
                "role": role,
                "config": cfg,
                "tailscale": ts,
                "user": os.environ.get("USER", ""),
                "lan_ips": local_ips(),
                "version": VERSION,
            }
            if role == "client":
                h = host_of(cfg)
                payload["ssh_ok"] = port_open(h["host"], 22)
                payload["vnc_ok"] = port_open(h["host"], 5900)
            else:
                payload["remote_login"] = "On" in run(["systemsetup", "-getremotelogin"])[1]
                fv = run(["fdesetup", "status"])[1]
                payload["filevault_on"] = "FileVault is On" in fv
                al = run(
                    ["defaults", "read", "/Library/Preferences/com.apple.loginwindow", "autoLoginUser"]
                )
                payload["auto_login"] = al[0] == 0 and bool(al[1].strip())
                payload["auto_login_user"] = al[1].strip() if al[0] == 0 else ""
            return self._json(200, payload)

        rel = path.lstrip("/") or "index.html"
        if ".." in rel:
            self.send_error(400)
            return
        fp = UI / rel
        if not fp.is_file():
            self.send_error(404)
            return
        data = fp.read_bytes()
        ctype = "text/plain"
        if rel.endswith(".html"):
            ctype = "text/html; charset=utf-8"
        elif rel.endswith(".css"):
            ctype = "text/css; charset=utf-8"
        elif rel.endswith(".js"):
            ctype = "application/javascript; charset=utf-8"
        elif rel.endswith(".svg"):
            ctype = "image/svg+xml"
        elif rel.endswith(".jpg"):
            ctype = "image/jpeg"
        elif rel.endswith(".png"):
            ctype = "image/png"
        self.send_response(200)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_POST(self) -> None:
        path = urlparse(self.path).path
        body = self._body()
        cfg = load_cfg()
        if path == "/api/role":
            if body.get("role") in ("client", "lab"):
                cfg["role"] = body["role"]
                save_cfg(cfg)
            return self._json(200, {"ok": True})
        if path == "/api/hosts":
            cfg.setdefault("hosts", []).append(
                {
                    "name": body.get("name", "lab"),
                    "host": body.get("host", ""),
                    "user": body.get("user", "urielnakach"),
                }
            )
            save_cfg(cfg)
            return self._json(200, cfg)
        if path == "/api/hosts/active":
            cfg["active"] = int(body.get("index") or 0)
            save_cfg(cfg)
            return self._json(200, cfg)
        if path == "/api/action":
            return self._json(200, action(str(body.get("action") or ""), cfg))
        self.send_error(404)


def main() -> None:
    serve_only = "--serve-only" in sys.argv
    log(f"=== M1Lab {VERSION} start serve_only={serve_only} ===")
    if not (UI / "index.html").exists():
        log(f"FATAL: no UI at {UI}")
        sys.exit(1)
    load_cfg()
    sock = socket.socket()
    sock.bind(("127.0.0.1", 0))
    port = sock.getsockname()[1]
    sock.close()
    CFG_DIR.mkdir(parents=True, exist_ok=True)
    PORT_FILE.write_text(str(port))
    server = ThreadingHTTPServer(("127.0.0.1", port), Handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    url = f"http://127.0.0.1:{port}/"
    log(f"UI {url}")
    # Solo abrir navegador si NO hay app nativa envolviendo
    if not serve_only:
        run(["open", url])
    try:
        while True:
            time.sleep(3600)
    except KeyboardInterrupt:
        pass
    finally:
        try:
            PORT_FILE.unlink(missing_ok=True)
        except Exception:
            pass


if __name__ == "__main__":
    main()
