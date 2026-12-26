# Murus UI Checklist — Profile 01: Everyday Internet Use

Use this checklist to configure **Profile 01 (Everyday Internet)** inside **Murus Configurator** (Murus Lite, Basic, or Pro) without relying on binary `.murus2Preset` imports.

---

## Compatible Murus Editions

- **Murus Lite (Free):** Supports all **Inbound** rules and PF Options below. Pair with **LuLu** for outbound control.
- **Murus Basic ($10) & Murus Pro ($25):** Supports both **Inbound** and **Outbound** rules below.

---

## Step 1: PF Base Options (Option Rules → PF Options)

- **Block Policy:** `drop` (stealth — drops unsolicited packets without replying)
- **Skip Interface:** Keep `lo0` (loopback) skipped — never filter `lo0`
- **Apple Anchors:** Keep `com.apple/*` enabled
- **Default Inbound Policy:** **Block** (with logging enabled if using Basic/Pro or PF Log Reader)
- **Default Outbound Policy:** **Pass** (paired with **LuLu** for per-app outbound visibility; use Basic/Pro outbound blocks below for dangerous protocols)

---

## Step 2: Inbound Rules (Block & Log)

Verify that **no** inbound allow rules exist for any of the following services (or add explicit **Block & Log** rules on all external interfaces):

| Service | Protocol | Port(s) | Action | Notes |
|---|---|---|---|---|
| SSH / Remote Login | TCP | `22` | **Block & Log** | Also turn off Remote Login in System Settings → General → Sharing |
| SMB / NetBIOS | TCP & UDP | `137-139`, `445` | **Block & Log** | Prevents LAN file-sharing exposure |
| AFP (Apple Filing) | TCP | `548` | **Block & Log** | Legacy Apple file sharing |
| VNC / Screen Sharing | TCP & UDP | `5900` | **Block & Log** | Also turn off Screen Sharing in System Settings |
| Apple Remote Desktop (ARD) | TCP & UDP | `3283` | **Block & Log** | Blocks remote management scans |
| AirPlay Receiver | TCP | `5000`, `7000` | **Block & Log** | Also disable AirPlay Receiver in System Settings |
| mDNS / Bonjour | UDP | `5353` | **Block** | Only allow on a trusted home LAN if AirPrint/local printer discovery is needed |
| SSDP / UPnP | UDP | `1900` | **Block** | Blocks local UPnP discovery noise |
| Local DBs & Dev Ports | TCP | `3000`, `3306`, `5173`, `5432`, `6379`, `8000`, `8080`, `8888`, `27017`, `33060` | **Block & Log** | Protects local services bound to `0.0.0.0` while `lo0` keeps `127.0.0.1` working |

---

## Step 3: Outbound Rules (Murus Basic / Pro Only)

Keep default outbound **Pass (stateful)** and add explicit outbound **Block & Log** rules for cleartext / lateral-movement egress:

| Service | Protocol | Port(s) | Action | Notes |
|---|---|---|---|---|
| Telnet | TCP | `23` | **Block & Log** | Cleartext legacy protocol |
| NetBIOS / SMB Outbound | TCP & UDP | `137-139`, `445` | **Block & Log** | Prevents accidental NTLM/SMB credential leaks on untrusted networks |
| AFP Outbound | TCP | `548` | **Block & Log** | Legacy file sharing |
| *(Optional)* QUIC / HTTP3 | UDP | `443` | **Block** | Optional — forces browsers to use `443/TCP` TLS cleanly |

---

## Step 4: Save & Verify

1. Save this profile in Murus as **`Everyday-Internet`**.
2. Activate the ruleset and test:
   - Web browsing (`https://aimfsecurity.com`)
   - DNS resolution (`dig aimfsecurity.com` or loading a new site)
   - Run `bash scripts/verify-read-only.sh` to confirm PF is enabled and no unexpected services are listening on `0.0.0.0`.
3. Pair with **[lulu/LULU-BASELINE-CHECKLIST.md](../../lulu/LULU-BASELINE-CHECKLIST.md)** for outbound per-application visibility.
