# macOS Firewall Baselines (LuLu or Murus / `pf`)

Safe, practical, well-documented firewall baseline configurations for everyday macOS internet use — built around two clear paths so you can **choose the one tool that fits how you work** (paired with macOS's built-in Application Firewall + Stealth Mode).

Maintained by **[AIMF Security](https://aimfsecurity.com/)** as the open-source companion repository to our macOS Defense Guides:

- [LuLu Firewall Setup Guide](https://aimfsecurity.com/cyber-defense-guides-by-device/macos-defense-hub/macos-defense-lulu-firewall/) — Download LuLu (Free & Open Source): [objective-see.org/products/lulu.html](https://objective-see.org/products/lulu.html)
- [Murus Firewall (`pf`) Guide](https://aimfsecurity.com/cyber-defense-guides-by-device/macos-defense-hub/macos-defense-murus-firewall/) — Download / Purchase Murus (Lite Free / Basic $10 / Pro $25): [murusfirewall.com/murus/](https://www.murusfirewall.com/murus/)
- [macOS Built-in Firewall Configuration Guide](https://aimfsecurity.com/cyber-defense-guides-by-device/macos-defense-hub/macos-defense-system-firewall-lockdown-configuration/)
- [All AIMF Defense Guides](https://aimfsecurity.com/cybersecurity-projects/cyberdefense-guides/)

> **Safety Notice:** Nothing in this repository modifies your Mac automatically. Every `pf.conf` template is syntax-checked offline with `pfctl -nf` (parse-only). Always keep [docs/RECOVERY.md](docs/RECOVERY.md) handy before applying firewall changes.

---

## Recommendation: Choose ONE — LuLu *or* Murus

For most macOS users, **pick one third-party firewall** (either **LuLu** *or* **Murus**) alongside macOS's built-in Firewall + Stealth Mode rather than stacking both third-party firewalls at the same time. Running both together adds troubleshooting friction and rule conflicts without much extra value for everyday browsing.

| Choose **LuLu** if you want… | Choose **Murus (`pf`)** if you want… |
|---|---|
| **Free, open-source, app-by-app outbound control** — popups showing which exact binary is trying to connect out, with one-click Allow/Block | **Kernel-level port lockdown** — silently drop every inbound and lateral-movement port everyday users never need (`22`, `137-139`, `445`, `548`, `5900`, `3283`, `5353`, exposed DB/dev ports) |
| Fast visibility into telemetry helpers, unknown binaries, and background updaters on open Wi-Fi or over VPN | A firewall that executes inside the **XNU kernel** (immune to macOS's user-space Network Extension fail-open under memory pressure) |
| Simple per-app rules with zero PF syntax to manage | Diagnostics-driven port hardening — mapping macOS `lsof`/`netstat`/`sysdiagnose` port logs to exact Murus rules (including with a **local or secure AI** analyzer) |

See **[docs/WHY-LAYERING-MATTERS.md](docs/WHY-LAYERING-MATTERS.md)** for the full side-by-side comparison of LuLu vs. Murus (`pf`), including our NE fail-open research findings.

---

## Track A: LuLu Outbound Firewall (App-Level Control)

Use **[lulu/LULU-BASELINE-CHECKLIST.md](lulu/LULU-BASELINE-CHECKLIST.md)** alongside the [LuLu Setup Guide](https://aimfsecurity.com/cyber-defense-guides-by-device/macos-defense-hub/macos-defense-lulu-firewall/) to learn:
- The **5-question Allow vs. Block popup decision framework** (process path, code signature, destination, port, and scope: Temporary vs. Endpoint vs. Process)
- **Open / Public Wi-Fi best practices** (Interactive Mode, temporary captive-portal handling, blocking unknown background updaters)
- **VPN best practices** (allowing the VPN daemon cleanly, understanding how LuLu filters *before* the tunnel, and catching DNS leaks)

---

## Track B: Murus / Kernel `pf` (Everyday Port Lockdown + Diagnostics Workflow)

All three PF profiles use **`block drop in log all`** (default-deny stealth inbound), preserve **`lo0` (`127.0.0.1` / `::1`)** so macOS IPC and local services stay healthy, and preserve Apple's `com.apple/*` PF anchors.

| Profile | Best For | Inbound Policy | Outbound Policy | Files |
|---|---|---|---|---|
| **01 — Everyday Internet** | Daily browsing, email, video calls, home/office Wi-Fi | Default-deny stealth (`block drop in log all`) + explicit blocks for SMB, AFP, VNC, ARD, SSH, mDNS, AirPlay, DB/dev ports | Stateful everyday outbound while blocking high-risk cleartext/lateral egress (`23`, `137-139`, `445`); optional commented strict outbound allowlist included | [pf.conf](profiles/01-everyday-internet/pf.conf) · [Murus UI Checklist](profiles/01-everyday-internet/MURUS-UI-CHECKLIST.md) |
| **02 — Travel / Untrusted Wi-Fi** | Coffee shops, hotels, airports, conferences | Default-deny stealth; blocks all local discovery (`5353` mDNS, `1900` SSDP, AirPlay) | **Strict outbound allowlist in `pf`:** `443/TCP`, `53/853` DNS, `123/UDP` NTP, `67-68/UDP` DHCP, minimal ICMPv6 NDP + commented toggles for VPN & temporary captive portal (`80/TCP`) | [pf.conf](profiles/02-travel-untrusted-wifi/pf.conf) · [Murus UI Checklist](profiles/02-travel-untrusted-wifi/MURUS-UI-CHECKLIST.md) |
| **03 — Developer / Localhost-Safe** | Local web/API development, Docker/DB work on a laptop | Default-deny stealth on all external interfaces; blocks LAN access to `3306`, `33060`, `5432`, `6379`, `27017`, `3000`, `5173`, `8000`, `8080`, `8888` even if a server binds `0.0.0.0` | Preserves full `lo0` (`127.0.0.1` / `::1`) traffic; allows HTTPS, DNS, NTP, DHCP, and outbound Git/SSH (`22/TCP`) | [pf.conf](profiles/03-developer-localhost-safe/pf.conf) · [Murus UI Checklist](profiles/03-developer-localhost-safe/MURUS-UI-CHECKLIST.md) |

### Mapping Your Mac's Diagnostics to Murus Rules (with Local / Secure AI)
Not sure which apps are actually using which ports on your Mac? Follow **[docs/DIAGNOSTICS-TO-MURUS-WORKFLOW.md](docs/DIAGNOSTICS-TO-MURUS-WORKFLOW.md)** to collect read-only `lsof`, `netstat`, and `sysdiagnose` network snapshots, sanitize them, and feed them to a **local or secure (zero-data-retention) AI system** using our ready-to-paste prompt to map every active port to its app and exact Murus rule.

---

## Quick Start (Safe, Read-Only First)

### 1. Audit your current listening ports and firewall state (Read-Only)
```bash
bash scripts/verify-read-only.sh
```
Makes **zero changes** — inspects macOS ALF, active PF status (when run with `sudo`), listening TCP/UDP sockets (`lsof`), and loaded Network Extensions.

### 2. Validate every `pf.conf` template offline (Parse-Only)
```bash
bash scripts/syntax-check.sh
```
Runs `pfctl -nf` against all three profile templates without loading or activating anything.

### 3. Emergency Rollback (If You Lock Yourself Out)
See **[docs/RECOVERY.md](docs/RECOVERY.md)** or run:
```bash
# Preview recovery commands without changing anything:
bash scripts/emergency-reset.sh

# Disable PF immediately and restore macOS stock /etc/pf.conf:
sudo pfctl -d && sudo pfctl -f /etc/pf.conf
```
- **Murus:** Open Murus → toggle PF Firewall **OFF**.
- **LuLu:** Click the LuLu menu bar icon → **Disable** (or switch temporarily to **Passive Mode**).

---

## Repository Contents

- [`PORT-POLICY.md`](PORT-POLICY.md) — Complete everyday outbound & blocked inbound port matrix
- [`lulu/LULU-BASELINE-CHECKLIST.md`](lulu/LULU-BASELINE-CHECKLIST.md) — LuLu Allow vs. Block popup decision guide + Open Wi-Fi & VPN best practices
- [`profiles/`](profiles/) — Commented `pf.conf` baselines + matching Murus UI checklists
- [`docs/DIAGNOSTICS-TO-MURUS-WORKFLOW.md`](docs/DIAGNOSTICS-TO-MURUS-WORKFLOW.md) — Using macOS diagnostics (`lsof`, `netstat`, `sysdiagnose`) + local/secure AI to map ports to Murus rules
- [`docs/WHY-LAYERING-MATTERS.md`](docs/WHY-LAYERING-MATTERS.md) — Comparing LuLu (NE) vs. Murus (kernel `pf`) + NE fail-open technical notes
- [`docs/MURUS-VERSION-NOTES.md`](docs/MURUS-VERSION-NOTES.md) — Murus Lite / Basic / Pro editions & `.murus2Preset` format notes
- [`docs/RECOVERY.md`](docs/RECOVERY.md) — Rollback & lockout recovery guide for `pf`, Murus, and LuLu
- [`scripts/`](scripts/) — Read-only verification, offline syntax checker, and safe reset helper

## Sanitization & Contributions

All example IPs in this repository use **RFC 5737** (`192.0.2.0/24`, `198.51.100.0/24`, `203.0.113.0/24`) or generic **RFC 1918** placeholders (`192.168.1.0/24`, `10.0.0.0/8`). Pull requests must never contain real LAN topologies, MAC addresses, serials, or license files.
