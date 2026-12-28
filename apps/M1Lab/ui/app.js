(() => {
  const $ = (s, r = document) => r.querySelector(s);
  const $$ = (s, r = document) => [...r.querySelectorAll(s)];

  const state = { role: "lab", config: null, status: null };

  function toast(msg) {
    const el = $("#toast");
    el.textContent = msg;
    el.classList.add("show");
    clearTimeout(toast._t);
    toast._t = setTimeout(() => el.classList.remove("show"), 2600);
  }

  async function api(path, opts = {}) {
    const res = await fetch(path, {
      headers: { "Content-Type": "application/json", ...(opts.headers || {}) },
      ...opts,
    });
    if (!res.ok) throw new Error((await res.text()) || res.statusText);
    const ct = res.headers.get("content-type") || "";
    if (ct.includes("application/json")) return res.json();
    return res.text();
  }

  function activeHost() {
    const cfg = state.config || { hosts: [], active: 0 };
    const hosts = cfg.hosts || [];
    const i = Math.min(Math.max(cfg.active || 0, 0), Math.max(hosts.length - 1, 0));
    return hosts[i] || { name: "lab", host: "127.0.0.1", user: "user" };
  }

  function renderHost() {
    const h = activeHost();
    const name = $("#host-name");
    const meta = $("#host-meta");
    if (name) name.textContent = h.name || "lab";
    if (meta) meta.textContent = `${h.user}@${h.host}`;
  }

  function applyRole(role) {
    state.role = role === "client" ? "client" : "lab";
    const isClient = state.role === "client";

    document.body.classList.toggle("theme-client", isClient);
    document.body.classList.toggle("theme-lab", !isClient);

    $("#view-client").classList.toggle("hidden", !isClient);
    $("#view-lab").classList.toggle("hidden", isClient);

    $("#mode-badge").textContent = isClient ? "Cliente · Control" : "Servidor · Lab";
    $("#brand-title").innerHTML = isClient
      ? 'M1<span>Control</span>'
      : 'M1<span>Server</span>';
    $("#tagline").textContent = isClient
      ? "Entra al lab: terminal, pantalla y control remoto"
      : "Mantén este lab listo, visible y siempre encendido";
    document.title = isClient ? "M1 Control" : "M1 Server";
    $("#footer").textContent = isClient
      ? "M1 Control · tu Mac de trabajo"
      : "M1 Server · Mac lab / VPS";
  }

  function setPill(id, text, ok) {
    const el = $(id);
    if (!el) return;
    el.classList.toggle("ok", !!ok);
    const span = el.querySelector("span");
    if (span) span.textContent = text;
  }

  function setCheck(id, ok) {
    const el = $(id);
    if (!el) return;
    el.className = "mark " + (ok ? "ok" : "bad");
    el.textContent = ok ? "✓" : "!";
  }

  async function refresh() {
    try {
      const data = await api("/api/status");
      state.status = data;
      state.config = data.config || state.config;
      if (data.role && data.role !== state.role) applyRole(data.role);
      renderHost();

      if (state.role === "lab") {
        $("#lab-user").textContent = data.user || "—";
        const lan = (data.lan_ips || []).join(", ") || "sin LAN";
        const ts = data.tailscale || "Tailscale off";
        $("#lab-ips").textContent = `LAN ${lan} · TS ${ts}`;
        setPill("#pill-net", data.lan_ips?.length ? `LAN ${data.lan_ips[0]}` : "Sin LAN", !!data.lan_ips?.length);
        setPill("#pill-ts", data.tailscale ? `TS ${data.tailscale}` : "Tailscale off", !!data.tailscale);
        setPill("#pill-ssh", data.remote_login ? "Remote Login ON" : "Activa Remote Login", !!data.remote_login);
        setCheck("#ck-ts", !!data.tailscale);
        setCheck("#ck-ssh", !!data.remote_login);
        setCheck("#ck-lan", !!(data.lan_ips && data.lan_ips.length));
        setCheck("#ck-fv", !data.filevault_on);
        setCheck("#ck-al", !!data.auto_login);
      } else {
        setPill("#pill-net", data.ssh_ok ? "SSH OK" : "SSH no responde", !!data.ssh_ok);
        setPill("#pill-ts", data.tailscale ? `TS local ${data.tailscale}` : "Tailscale off", !!data.tailscale);
        setPill("#pill-ssh", data.vnc_ok ? "VNC abierto" : "VNC cerrado", !!data.vnc_ok);
      }
    } catch (_) {
      toast("No pude actualizar estado");
    }
  }

  function renderHostList() {
    const ul = $("#host-list");
    ul.innerHTML = "";
    const cfg = state.config || { hosts: [], active: 0 };
    (cfg.hosts || []).forEach((h, i) => {
      const li = document.createElement("li");
      if (i === cfg.active) li.classList.add("active");
      li.innerHTML = `<span><strong>${h.name}</strong><br/><small style="color:var(--muted)">${h.user}@${h.host}</small></span><span>Usar</span>`;
      li.onclick = async () => {
        await api("/api/hosts/active", { method: "POST", body: JSON.stringify({ index: i }) });
        state.config = await api("/api/config");
        renderHost();
        renderHostList();
        toast(`Activo: ${h.name}`);
        refresh();
      };
      ul.appendChild(li);
    });
  }

  async function action(name) {
    try {
      if (name === "refresh") return refresh();
      if (name === "hosts") {
        state.config = await api("/api/config");
        renderHostList();
        $("#hosts-modal").classList.add("open");
        return;
      }
      const res = await api("/api/action", {
        method: "POST",
        body: JSON.stringify({ action: name }),
      });
      toast(res.message || "Listo");
      if ((name === "copy-ssh" || name === "copy-lab") && res.clipboard) {
        try {
          await navigator.clipboard.writeText(res.clipboard);
        } catch (_) {}
      }
      refresh();
    } catch (e) {
      toast(String(e.message || e));
    }
  }

  $$("[data-action]").forEach((b) =>
    b.addEventListener("click", () => action(b.dataset.action))
  );

  $("#hosts-close").onclick = () => $("#hosts-modal").classList.remove("open");
  $("#hosts-add").onclick = async () => {
    const name = $("#f-name").value.trim();
    const host = $("#f-host").value.trim();
    const user = $("#f-user").value.trim() || "urielnakach";
    if (!name || !host) return toast("Nombre e IP requeridos");
    await api("/api/hosts", {
      method: "POST",
      body: JSON.stringify({ name, host, user }),
    });
    $("#f-name").value = "";
    $("#f-host").value = "";
    state.config = await api("/api/config");
    renderHost();
    renderHostList();
    toast("Host agregado");
  };

  (async () => {
    try {
      const boot = await api("/api/bootstrap");
      state.config = boot.config;
      applyRole(boot.role || "lab");
      renderHost();
      refresh();
      setInterval(refresh, 8000);
    } catch (_) {
      toast("Abre M1Lab desde el instalador");
    }
  })();
})();
