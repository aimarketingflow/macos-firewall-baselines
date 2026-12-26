# Murus UI Checklist — Profile 03: Developer / Localhost-Safe

Use this checklist on development Macs running local web servers, APIs, Docker containers, or databases (MySQL, Postgres, Redis, Node, Python, PHP). It keeps `127.0.0.1` fast and unblocked while preventing accidental LAN/Wi-Fi exposure when a dev tool binds to `0.0.0.0` (`*:<port>`).

---

## Compatible Murus Editions

- **Murus Lite (Free):** Covers all **Inbound** protection and `lo0` preservation below. Pair with **LuLu** for outbound app control.
- **Murus Basic ($10) & Murus Pro ($25):** Adds outbound rules and custom port groups.

---

## Step 1: Audit Your Current Local Listeners First (Read-Only)

Run this in Terminal before configuring rules:

```bash
lsof -nP -iTCP -sTCP:LISTEN
```

Look at the `NAME` column:
- `127.0.0.1:8080` or `[::1]:8080` → Bound to loopback only (safe from LAN).
- `*:3306` or `*:5900` or `*:8080` → Bound to **all interfaces (`0.0.0.0`)** — reachable from other devices on Wi-Fi unless blocked by `pf`!

Fix bindings at the service level whenever possible (e.g., `bind-address = 127.0.0.1` in `my.cnf`, `127.0.0.1:8080` in dev servers), **and** enforce the kernel `pf` blocks below as a safety net.

---

## Step 2: PF Base Options

- **Block Policy:** `drop` (stealth)
- **Skip Interface:** **`lo0` MUST remain skipped** (this is what keeps `127.0.0.1` and `::1` working without friction)
- **Apple Anchors:** Keep `com.apple/*` enabled
- **Default Inbound Policy:** **Block & Log**
- **Default Outbound Policy:** **Pass** (paired with **LuLu**)

---

## Step 3: Explicit Inbound Blocks on External Interfaces

| Category | Protocol | Port(s) | Action |
|---|---|---|---|
| System Remote Access | TCP & UDP | `22` (SSH), `5900` (VNC), `3283` (ARD), `3389` (RDP) | **Block & Log** |
| File Sharing & Discovery | TCP & UDP | `137-139`, `445` (SMB), `548` (AFP), `5353` (mDNS), `1900` (SSDP), `5000`/`7000` (AirPlay) | **Block & Log** |
| Databases & Caches | TCP | `3306` (MySQL), `33060` (MySQL X), `5432` (PostgreSQL), `6379` (Redis), `27017` (MongoDB) | **Block & Log** |
| Local Web / Dev / Debugger Ports | TCP | `3000`, `3001`, `4000`, `5173`, `8000`, `8080-8082`, `8888`, `9000`, `9229` (Node inspector) | **Block & Log** |

---

## Step 4: Outbound Rules (Murus Basic / Pro)

- **Allow:** HTTPS (`443/TCP`), HTTP (`80/TCP`), DNS (`53`, `853`), NTP (`123/UDP`), DHCP (`67-68/UDP`), and **Git/SSH outbound (`22/TCP`)**.
- **Block & Log:** Telnet (`23/TCP`), NetBIOS/SMB (`137-139`, `445`), AFP (`548/TCP`).

---

## Step 5: Save & Verify

1. Save this profile in Murus as **`Developer-Localhost-Safe`**.
2. Verify local apps on `http://127.0.0.1:<port>` continue to respond immediately.
3. Verify external inbound isolation by checking `sudo pfctl -sr` and running `bash scripts/verify-read-only.sh`.
