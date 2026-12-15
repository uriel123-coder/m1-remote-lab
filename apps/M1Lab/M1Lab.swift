import AppKit
import Foundation

// M1Lab — app nativa AppKit (sin tkinter / sin web)
// Estilo claro + coral (tipo Tailscale)

final class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    var role: String = ProcessInfo.processInfo.environment["M1LAB_ROLE"] ?? "lab"
    var statusLabel: NSTextField!
    var hostLabel: NSTextField!

    func applicationDidFinishLaunching(_ notification: Notification) {
        let frame = NSRect(x: 0, y: 0, width: 420, height: 640)
        window = NSWindow(
            contentRect: frame,
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "M1Lab"
        window.center()
        window.backgroundColor = NSColor(calibratedRed: 0.956, green: 0.945, blue: 0.925, alpha: 1)

        let root = NSView(frame: frame)
        root.wantsLayer = true

        var y = frame.height - 70
        let title = makeLabel("M1Lab", size: 28, bold: true, color: NSColor(calibratedRed: 0.14, green: 0.20, blue: 0.28, alpha: 1))
        title.frame = NSRect(x: 24, y: y, width: 370, height: 34)
        root.addSubview(title)
        y -= 28

        let sub = makeLabel("App nativa macOS · sin navegador", size: 12, bold: false, color: .secondaryLabelColor)
        sub.frame = NSRect(x: 24, y: y, width: 370, height: 20)
        root.addSubview(sub)
        y -= 36

        // Role buttons
        let clientBtn = makeButton("Cliente", action: #selector(setClient), x: 24, y: y, w: 180)
        let labBtn = makeButton("Lab", action: #selector(setLab), x: 216, y: y, w: 180)
        root.addSubview(clientBtn)
        root.addSubview(labBtn)
        y -= 40

        hostLabel = makeLabel(hostSummary(), size: 12, bold: true, color: NSColor(calibratedRed: 0.91, green: 0.33, blue: 0.16, alpha: 1))
        hostLabel.frame = NSRect(x: 24, y: y, width: 370, height: 40)
        hostLabel.maximumNumberOfLines = 2
        root.addSubview(hostLabel)
        y -= 50

        statusLabel = makeLabel("Estado: …", size: 11, bold: false, color: .secondaryLabelColor)
        statusLabel.frame = NSRect(x: 24, y: y, width: 370, height: 20)
        root.addSubview(statusLabel)
        y -= 36

        let actions: [(String, Selector)] = role == "lab" ? labActions() : clientActions()
        for (title, sel) in actions {
            let b = makePrimaryButton(title, action: sel, x: 24, y: y, w: 372)
            root.addSubview(b)
            y -= 48
            if y < 60 { break }
        }

        window.contentView = root
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        refreshStatus()
    }

    func clientActions() -> [(String, Selector)] {
        [
            ("Terminal SSH", #selector(doSSH)),
            ("Pantalla macOS", #selector(doVNC)),
            ("Las dos (SSH + pantalla)", #selector(doBoth)),
            ("Bloquear lab", #selector(doLock)),
            ("Reiniciar lab", #selector(doRestart)),
            ("Apagar lab", #selector(doHalt)),
            ("Abrir Tailscale", #selector(doTailscale)),
            ("Hosts / más aparatos", #selector(doHosts)),
            ("Invitar personas", #selector(doInvite)),
            ("Actualizar estado", #selector(refreshStatus)),
        ]
    }

    func labActions() -> [(String, Selector)] {
        [
            ("Abrir Tailscale", #selector(doTailscale)),
            ("Ajustes → Compartir", #selector(doSharing)),
            ("No dormir + Tailscale login", #selector(doAlwaysOn)),
            ("Copiar datos de conexión", #selector(doCopyLab)),
            ("Invitar personas / aparatos", #selector(doInvite)),
            ("Bloquear esta Mac", #selector(doLocalLock)),
            ("Reiniciar esta Mac", #selector(doLocalRestart)),
            ("Apagar esta Mac", #selector(doLocalHalt)),
            ("Actualizar estado", #selector(refreshStatus)),
        ]
    }

    func rebuild() {
        // Recrear ventana simple
        window.close()
        applicationDidFinishLaunching(Notification(name: Notification.Name("rebuild")))
    }

    @objc func setClient() {
        role = "client"
        setEnvRole("client")
        rebuild()
    }

    @objc func setLab() {
        role = "lab"
        setEnvRole("lab")
        rebuild()
    }

    func setEnvRole(_ r: String) {
        let cfg = cfgPath()
        try? FileManager.default.createDirectory(at: cfg.deletingLastPathComponent(), withIntermediateDirectories: true)
        let host = ProcessInfo.processInfo.environment["M1LAB_HOST"] ?? "192.168.0.230"
        let user = ProcessInfo.processInfo.environment["M1LAB_USER"] ?? NSUserName()
        let json = """
        {"role":"\(r)","active":0,"hosts":[{"name":"lab","host":"\(host)","user":"\(user)"}]}
        """
        try? json.write(to: cfg, atomically: true, encoding: .utf8)
    }

    func cfgPath() -> URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".m1lab/ui.json")
    }

    func hostSummary() -> String {
        if role == "lab" {
            return "Modo Lab · \(NSUserName()) · esta Mac"
        }
        if let data = try? Data(contentsOf: cfgPath()),
           let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let hosts = obj["hosts"] as? [[String: Any]],
           let active = obj["active"] as? Int,
           active < hosts.count,
           let h = hosts[active]["host"] as? String,
           let u = hosts[active]["user"] as? String {
            return "\(u)@\(h)"
        }
        let host = ProcessInfo.processInfo.environment["M1LAB_HOST"] ?? "192.168.0.230"
        let user = ProcessInfo.processInfo.environment["M1LAB_USER"] ?? "urielnakach"
        return "\(user)@\(host)"
    }

    func currentHost() -> (String, String) {
        if let data = try? Data(contentsOf: cfgPath()),
           let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let hosts = obj["hosts"] as? [[String: Any]],
           let active = obj["active"] as? Int,
           active < hosts.count,
           let h = hosts[active]["host"] as? String,
           let u = hosts[active]["user"] as? String {
            return (u, h)
        }
        return (
            ProcessInfo.processInfo.environment["M1LAB_USER"] ?? "urielnakach",
            ProcessInfo.processInfo.environment["M1LAB_HOST"] ?? "192.168.0.230"
        )
    }

    @objc func refreshStatus() {
        hostLabel.stringValue = hostSummary()
        let ts = run("/bin/bash", args: ["-lc", "/Applications/Tailscale.app/Contents/MacOS/Tailscale ip -4 2>/dev/null || tailscale ip -4 2>/dev/null || true"]).trimmingCharacters(in: .whitespacesAndNewlines)
        if role == "client" {
            let (_, host) = currentHost()
            let ssh = portOpen(host, 22) ? "SSH OK" : "SSH —"
            let vnc = portOpen(host, 5900) ? "VNC OK" : "VNC —"
            let t = ts.isEmpty ? "Tailscale off" : "TS \(ts)"
            statusLabel.stringValue = "\(ssh) · \(vnc) · \(t)"
        } else {
            let t = ts.isEmpty ? "Tailscale off" : "TS \(ts)"
            statusLabel.stringValue = "Lab activo · \(t)"
        }
    }

    func portOpen(_ host: String, _ port: Int) -> Bool {
        // quick bash /dev/tcp
        let r = run("/bin/bash", args: ["-lc", "nc -z -G 2 \(host) \(port) >/dev/null 2>&1 && echo ok || true"])
        return r.contains("ok")
    }

    @objc func doSSH() {
        let (u, h) = currentHost()
        let script = "ssh -t \(u)@\(h)"
        run("/usr/bin/osascript", args: ["-e", "tell application \"Terminal\" to do script \"\(script)\"", "-e", "tell application \"Terminal\" to activate"])
    }

    @objc func doVNC() {
        let (u, h) = currentHost()
        run("/usr/bin/open", args: ["vnc://\(u)@\(h)"])
    }

    @objc func doBoth() {
        doVNC()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.doSSH() }
    }

    @objc func doLock() {
        let (u, h) = currentHost()
        _ = run("/usr/bin/ssh", args: ["-o", "ConnectTimeout=8", "\(u)@\(h)", "pmset displaysleepnow || true"])
        alert("Bloqueo enviado (si SSH con llave/password funciona).")
    }

    @objc func doRestart() {
        guard confirm("¿Reiniciar el lab remoto?") else { return }
        let (u, h) = currentHost()
        let cmd = "ssh -t \(u)@\(h) 'sudo shutdown -r now'"
        run("/usr/bin/osascript", args: ["-e", "tell application \"Terminal\" to do script \"\(cmd)\"", "-e", "tell application \"Terminal\" to activate"])
    }

    @objc func doHalt() {
        guard confirm("¿Apagar el lab remoto?") else { return }
        let (u, h) = currentHost()
        let cmd = "ssh -t \(u)@\(h) 'sudo shutdown -h now'"
        run("/usr/bin/osascript", args: ["-e", "tell application \"Terminal\" to do script \"\(cmd)\"", "-e", "tell application \"Terminal\" to activate"])
    }

    @objc func doTailscale() {
        if FileManager.default.fileExists(atPath: "/Applications/Tailscale.app") {
            run("/usr/bin/open", args: ["-a", "Tailscale"])
        } else {
            run("/usr/bin/open", args: ["https://tailscale.com/download/mac"])
        }
    }

    @objc func doSharing() {
        run("/usr/bin/open", args: ["x-apple.systempreferences:com.apple.Sharing-Settings.extension"])
    }

    @objc func doAlwaysOn() {
        let cmd = "curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/scripts/macos/07-always-on-tailscale.sh -o /tmp/a.sh && bash /tmp/a.sh"
        run("/usr/bin/osascript", args: ["-e", "tell application \"Terminal\" to do script \"\(cmd)\"", "-e", "tell application \"Terminal\" to activate"])
    }

    @objc func doInvite() {
        let cmd = "curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/scripts/macos/08-invitar-acceso.sh | bash"
        run("/usr/bin/osascript", args: ["-e", "tell application \"Terminal\" to do script \"\(cmd)\"", "-e", "tell application \"Terminal\" to activate"])
    }

    @objc func doCopyLab() {
        let cmd = "curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/scripts/macos/08-invitar-acceso.sh | bash"
        run("/usr/bin/osascript", args: ["-e", "tell application \"Terminal\" to do script \"\(cmd)\"", "-e", "tell application \"Terminal\" to activate"])
        alert("Se abrió Terminal con la tarjeta / datos.")
    }

    @objc func doHosts() {
        let host = prompt("IP del nuevo aparato / lab", defaultValue: "100.x.x.x") ?? ""
        let user = prompt("Usuario SSH", defaultValue: "urielnakach") ?? "urielnakach"
        let name = prompt("Nombre", defaultValue: "lab2") ?? "lab2"
        guard !host.isEmpty else { return }
        let json = """
        {"role":"client","active":0,"hosts":[{"name":"\(name)","host":"\(host)","user":"\(user)"}]}
        """
        try? json.write(to: cfgPath(), atomically: true, encoding: .utf8)
        // also set env for session via file
        let env = """
        export M1LAB_HOST="\(host)"
        export M1LAB_USER="\(user)"
        export M1LAB_ROLE="client"
        """
        let envUrl = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".m1lab/session.env")
        try? env.write(to: envUrl, atomically: true, encoding: .utf8)
        rebuild()
    }

    @objc func doLocalLock() {
        _ = run("/usr/bin/pmset", args: ["displaysleepnow"])
    }

    @objc func doLocalRestart() {
        guard confirm("¿Reiniciar ESTA Mac?") else { return }
        run("/usr/bin/osascript", args: ["-e", "tell app \"System Events\" to restart"])
    }

    @objc func doLocalHalt() {
        guard confirm("¿Apagar ESTA Mac?") else { return }
        run("/usr/bin/osascript", args: ["-e", "tell app \"System Events\" to shut down"])
    }

    // UI helpers
    func makeLabel(_ text: String, size: CGFloat, bold: Bool, color: NSColor) -> NSTextField {
        let t = NSTextField(labelWithString: text)
        t.font = bold ? NSFont.boldSystemFont(ofSize: size) : NSFont.systemFont(ofSize: size)
        t.textColor = color
        t.isEditable = false
        t.isBordered = false
        t.backgroundColor = .clear
        return t
    }

    func makeButton(_ title: String, action: Selector, x: CGFloat, y: CGFloat, w: CGFloat) -> NSButton {
        let b = NSButton(frame: NSRect(x: x, y: y, width: w, height: 32))
        b.title = title
        b.bezelStyle = .rounded
        b.target = self
        b.action = action
        return b
    }

    func makePrimaryButton(_ title: String, action: Selector, x: CGFloat, y: CGFloat, w: CGFloat) -> NSButton {
        let b = makeButton(title, action: action, x: x, y: y, w: w)
        b.bezelStyle = .regularSquare
        b.isBordered = true
        b.wantsLayer = true
        b.layer?.backgroundColor = NSColor(calibratedRed: 1, green: 0.416, blue: 0.239, alpha: 1).cgColor
        b.layer?.cornerRadius = 10
        b.contentTintColor = .white
        b.attributedTitle = NSAttributedString(
            string: title,
            attributes: [
                .foregroundColor: NSColor.white,
                .font: NSFont.boldSystemFont(ofSize: 13),
            ]
        )
        b.frame = NSRect(x: x, y: y, width: w, height: 40)
        return b
    }

    func run(_ launchPath: String, args: [String]) -> String {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: launchPath)
        p.arguments = args
        let pipe = Pipe()
        p.standardOutput = pipe
        p.standardError = pipe
        do {
            try p.run()
            p.waitUntilExit()
        } catch {
            return ""
        }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        return String(data: data, encoding: .utf8) ?? ""
    }

    func alert(_ msg: String) {
        let a = NSAlert()
        a.messageText = "M1Lab"
        a.informativeText = msg
        a.runModal()
    }

    func confirm(_ msg: String) -> Bool {
        let a = NSAlert()
        a.messageText = "M1Lab"
        a.informativeText = msg
        a.addButton(withTitle: "Sí")
        a.addButton(withTitle: "No")
        return a.runModal() == .alertFirstButtonReturn
    }

    func prompt(_ msg: String, defaultValue: String) -> String? {
        let a = NSAlert()
        a.messageText = "M1Lab"
        a.informativeText = msg
        a.addButton(withTitle: "OK")
        a.addButton(withTitle: "Cancelar")
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 260, height: 24))
        field.stringValue = defaultValue
        a.accessoryView = field
        let r = a.runModal()
        return r == .alertFirstButtonReturn ? field.stringValue : nil
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
