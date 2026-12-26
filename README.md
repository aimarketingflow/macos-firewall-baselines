# macOS Firewall Baselines (LuLu + Murus / `pf` + macOS ALF)

Safe, practical, well-documented firewall baseline configurations for everyday macOS internet use while protecting sensitive inbound and lateral-movement ports.

Maintained by **[AIMF Security](https://aimfsecurity.com/)** as the open-source companion repository to our macOS Defense Guides:

- [LuLu Firewall Setup Guide](https://aimfsecurity.com/macos-defense-guides/macos-defense-lulu-firewall-setup/)
- [Murus Firewall (`pf`) Guide](https://aimfsecurity.com/macos-defense-guides/macos-defense-murus-firewall/)
- [macOS Built-in Firewall Configuration Guide](https://aimfsecurity.com/macos-defense-guides/macos-defense-system-firewall-lockdown/)
- [macOS Defense Guides Hub](https://aimfsecurity.com/defense-guides/)

> **Safety Notice:** Nothing in this repository modifies your Mac automatically. Every `pf.conf` template is syntax-checked offline with `pfctl -nf` (parse-only). Always keep [docs/RECOVERY.md](docs/RECOVERY.md) open before testing firewall rules, and never test restrictive rules over a remote-only SSH session without a console recovery path.

---

## Why Three Layers?

Relying on a single macOS firewall leaves architectural blind spots:

| Layer | Tool | Runs In | Protects Against | Key Limitation |
|---|---|---|---|---|
| **1. Kernel Packet Filter** | **Murus / `pf`** | XNU Kernel | Unsolicited inbound connections, lateral-movement ports (`22`, `137-139`, `445`, `548`, `5900`, `3283`, `5353`), exposed local DB/dev listeners, strict travel outbound allowlists | Filters by IP/port/protocol/interface — does not know which app binary opened a socket |
| **2. Built-in App Firewall (ALF)** | **macOS Firewall (`socketfilterfw`)** | macOS (`socketfilterfw`) | Unauthorized apps accepting incoming connections + Stealth Mode | Inbound only; zero outbound control; Apple-signed binaries & custom `LaunchDaemon` services can bypass expectations |
| **3. Outbound App Firewall** | **LuLu** (Objective-See) | User-space System Extension (`NEFilterDataProvider`) | Outbound phone-home traffic, telemetry, unknown binaries, malware C2 & data exfiltration | Runs at Jetsam Priority 40 and **fails open silently** under severe memory pressure (see [docs/WHY-LAYERING-MATTERS.md](docs/WHY-LAYERING-MATTERS.md)) |

When combined, **kernel `pf` (via Murus) stays enforcing inside XNU even if user-space Network Extensions degrade under memory pressure**, while **LuLu provides per-application outbound visibility** that kernel `pf` cannot see on its own.

---

## Tiered Profiles Included

All three profiles use **`block drop in log all`** (default-deny stealth inbound), preserve **`lo0` (`127.0.0.1` / `::1`)** so macOS IPC and local services do not break, and preserve Apple's `com.apple/*` PF anchors.

| Profile | Best For | Inbound Policy | Outbound Policy | Files |
|---|---|---|---|---|
| **01 — Everyday Internet** | Daily browsing, email, video calls, home/office Wi-Fi | Default-deny stealth (`block drop in log all`) + explicit blocks for SMB, AFP, VNC, ARD, SSH, mDNS, AirPlay, DB/dev ports | Stateful outbound allowed in `pf` while blocking high-risk cleartext/lateral egress (`23`, `137-139`, `445`); **LuLu** enforces per-app outbound control (optional strict-outbound section included) | [pf.conf](profiles/01-everyday-internet/pf.conf) · [Murus UI Checklist](profiles/01-everyday-internet/MURUS-UI-CHECKLIST.md) |
| **02 — Travel / Untrusted Wi-Fi** | Coffee shops, hotels, airports, conferences | Default-deny stealth; blocks all local discovery (`5353` mDNS, `1900` SSDP, AirPlay) | **Strict outbound allowlist in `pf`:** `443/TCP`, `53/853` DNS, `123/UDP` NTP, `67-68/UDP` DHCP, minimal ICMPv6 NDP + commented toggles for VPN & temporary captive portal (`80/TCP`) | [pf.conf](profiles/02-travel-untrusted-wifi/pf.conf) · [Murus UI Checklist](profiles/02-travel-untrusted-wifi/MURUS-UI-CHECKLIST.md) |
| **03 — Developer / Localhost-Safe** | Local web/API development, Docker/DB work on a laptop | Default-deny stealth on all external interfaces (`en0`, `en1`, etc.); blocks LAN access to `3306`, `33060`, `5432`, `6379`, `27017`, `3000`, `5173`, `8000`, `8080`, `8888` even if a server binds `0.0.0.0` | Preserves full `lo0` (`127.0.0.1` / `::1`) traffic; allows HTTPS, DNS, NTP, DHCP, outbound Git/SSH (`22/TCP`), and optional local dev egress | [pf.conf](profiles/03-developer-localhost-safe/pf.conf) · [Murus UI Checklist](profiles/03-developer-localhost-safe/MURUS-UI-CHECKLIST.md) |

See **[PORT-POLICY.md](PORT-POLICY.md)** for the full port-by-port rationale, including QUIC (`443/UDP`), WebRTC/video call tradeoffs, and IPv6 Neighbor Discovery notes.

---

## Quick Start (Safe, Step-by-Step)

### 1. Audit your current listening ports and firewall state (Read-Only)
```bash
bash scripts/verify-read-only.sh
```
This script makes **zero changes** — it checks `pf` status, active `socketfilterfw` settings, listening TCP sockets (`lsof -nP -iTCP -sTCP:LISTEN`), and loaded Network Extensions.

### 2. Validate every `pf.conf` template offline (Parse-Only)
```bash
bash scripts/syntax-check.sh
```
Runs `pfctl -nf` against all three profile templates to confirm valid macOS `pf` syntax without loading or activating anything.

### 3. Apply using Murus GUI (Recommended) or raw `pf`
- **Using Murus (Lite / Basic / Pro):** Follow the matching `MURUS-UI-CHECKLIST.md` inside your chosen profile folder. We intentionally provide plain-text `pf.conf` rules and UI checklists rather than binary `.murus2Preset` archives because `.murus2Preset` blobs break across Murus major releases and license tiers — see [docs/MURUS-VERSION-NOTES.md](docs/MURUS-VERSION-NOTES.md).
- **Using LuLu alongside Murus:** Follow [lulu/LULU-BASELINE-CHECKLIST.md](lulu/LULU-BASELINE-CHECKLIST.md) to pair kernel `pf` with outbound application-level visibility.
- **Using raw `pfctl` (Advanced):** Test syntax first (`sudo pfctl -nf /path/to/pf.conf`), keep a local Terminal open with [docs/RECOVERY.md](docs/RECOVERY.md), and never overwrite `/etc/pf.conf` without backing it up first.

---

## Emergency Rollback (If You Lock Yourself Out)

If a rule blocks internet access or an essential app, see **[docs/RECOVERY.md](docs/RECOVERY.md)** or run the dry-run helper first:

```bash
# Preview exact recovery steps without making changes:
bash scripts/emergency-reset.sh

# Disable PF immediately and restore macOS stock /etc/pf.conf:
sudo pfctl -d
sudo pfctl -f /etc/pf.conf
```

- **Murus:** Open Murus → toggle the PF firewall **OFF**, or choose **Murus → Uninstall / Stop PF** to revert to macOS defaults.
- **LuLu:** Click the LuLu menu bar icon → **Disable** (or switch temporarily to **Passive Mode**) to isolate whether a block came from LuLu or `pf`.

---

## Repository Contents

- [`PORT-POLICY.md`](PORT-POLICY.md) — Complete outbound usability & inbound port-blocking matrix
- [`profiles/`](profiles/) — Commented `pf.conf` baselines + matching Murus UI checklists
- [`lulu/LULU-BASELINE-CHECKLIST.md`](lulu/LULU-BASELINE-CHECKLIST.md) — Practical LuLu outbound ruleset checklist
- [`docs/WHY-LAYERING-MATTERS.md`](docs/WHY-LAYERING-MATTERS.md) — Kernel `pf` vs. macOS ALF vs. NE fail-open architecture
- [`docs/MURUS-VERSION-NOTES.md`](docs/MURUS-VERSION-NOTES.md) — Murus Lite / Basic / Pro editions & `.murus2Preset` format notes
- [`docs/RECOVERY.md`](docs/RECOVERY.md) — Rollback & lockout recovery guide for `pf`, Murus, and LuLu
- [`scripts/`](scripts/) — Read-only verification, offline syntax checker, and safe reset helper

## Sanitization & Contributions

All example IP addresses in this repository use **RFC 5737** documentation ranges (`192.0.2.0/24`, `198.51.100.0/24`, `203.0.113.0/24`) or generic **RFC 1918** placeholders (`192.168.1.0/24`, `10.0.0.0/8`). Pull requests must never include real private network diagrams, MAC addresses, serial numbers, or vendor license files.
