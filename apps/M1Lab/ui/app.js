(() => {
  const $ = (s, r = document) => r.querySelector(s);
  const $$ = (s, r = document) => [...r.querySelectorAll(s)];

  const state = {
    role: "client",
    config: null,
    status: null,
  };

  function toast(msg) {
    const el = $("#toast");
    el.textContent = msg;
    el.classList.add("show");
    clearTimeout(toast._t);
    toast._t = setTimeout(() => el.classList.remove("show"), 2400);
  }

  async function api(path, opts = {}) {
    const res = await fetch(path, {
      headers: { "Content-Type": "application/json", ...(opts.headers || {}) },
      ...opts,
    });
    if (!res.ok) {
      const t = await res.text();
      throw new Error(t || res.statusText);
    }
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
    $("#host-name").textContent = h.name || "lab";
    $("#host-meta").textContent = `${h.user}@${h.host}`;
  }

  function setRole(role) {
    state.role = role;
    $("#role-client").classList.toggle("active", role === "client");
    $("#role-lab").classList.toggle("active", role === "lab");
    $("#view-client").classList.toggle("hidden", role !== "client");
    $("#view-lab").classList.toggle("hidden", role !== "lab");
    $("#tagline").textContent =
      role === "client"
        ? "Entra al lab: terminal, pantalla y hosts"
        : "Mantén este servidor listo y visible";
    api("/api/role", { method: "POST", body: JSON.stringify({ role }) }).catch(() => {});
    refresh();
  }

  function setPill(id, text, ok) {
    const el = $(id);
    el.classList.toggle("ok", !!ok);
    el.querySelector("span").textContent = text;
  }

  async function refresh() {
    try {
      const data = await api("/api/status");
      state.status = data;
      state.config = data.config || state.config;
      renderHost();

      if (data.role === "lab" || state.role === "lab") {
        $("#lab-user").textContent = data.user || "—";
        const lan = (data.lan_ips || []).join(", ") || "sin LAN";
        const ts = data.tailscale || "Tailscale off";
        $("#lab-ips").textContent = `LAN ${lan} · ${ts}`;
        setPill("#pill-net", data.lan_ips?.length ? `LAN ${data.lan_ips[0]}` : "Sin LAN", !!data.lan_ips?.length);
        setPill("#pill-ts", data.tailscale ? `TS ${data.tailscale}` : "Tailscale off", !!data.tailscale);
        setPill("#pill-ssh", data.remote_login ? "Remote Login ON" : "Remote Login ?", !!data.remote_login);
      } else {
        setPill("#pill-net", data.ssh_ok ? "SSH reachable" : "SSH no responde", !!data.ssh_ok);
        setPill("#pill-ts", data.tailscale ? `TS ${data.tailscale}` : "Tailscale off", !!data.tailscale);
        setPill("#pill-ssh", data.vnc_ok ? "VNC abierto" : "VNC ?", !!data.vnc_ok);
      }
    } catch (e) {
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
      li.innerHTML = `<span><strong>${h.name}</strong><br/><small style="color:var(--muted);font-family:var(--mono)">${h.user}@${h.host}</small></span><span>Usar</span>`;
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
      if (name === "copy-ssh" || name === "copy-lab") {
        /* already copied server-side via pbcopy; also try client */
        if (res.clipboard) {
          try {
            await navigator.clipboard.writeText(res.clipboard);
          } catch (_) {}
        }
      }
      refresh();
    } catch (e) {
      toast(String(e.message || e));
    }
  }

  $$(".role-switch button").forEach((b) =>
    b.addEventListener("click", () => setRole(b.dataset.role))
  );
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
      state.role = boot.role || "client";
      setRole(state.role);
      renderHost();
      refresh();
      setInterval(refresh, 8000);
    } catch (e) {
      toast("Abre la app con el instalador M1Lab");
    }
  })();
})();
