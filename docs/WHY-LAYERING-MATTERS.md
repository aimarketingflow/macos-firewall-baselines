# Why Layering Matters: Kernel `pf` (Murus) + macOS ALF + LuLu

A common mistake on macOS is installing **only** an outbound application firewall (such as LuLu or Little Snitch) or relying **only** on Apple's built-in Application Layer Firewall (ALF). Each control sits at a different layer of macOS and has distinct architectural blind spots.

---

## 1. The Architectural Blind Spot in User-Space Network Extensions (NE Fail-Open)

Modern third-party macOS application firewalls — including **LuLu**, **Little Snitch**, and major enterprise EDR network filters — rely on Apple's **Network Extension Framework** (`NEFilterDataProvider`), which runs as a user-space System Extension.

In AIMF Security's macOS memory-pressure testing (reproduced on both Apple Silicon M1 8 GB and M3 16 GB systems), three architectural behaviors converge whenever memory pressure spikes:

1. **No elevated memory priority for security extensions:** `NEFilterDataProvider` System Extensions run at **Jetsam Priority 40 (Background)** — the same priority band as ordinary background processes — and cannot wire their working set into RAM with `mlock()`.
2. **Paging stalls verdict delivery:** Under severe RAM pressure (e.g., runaway language servers, browsers, or a malicious memory allocator), the XNU kernel reclaims pages from the firewall extension and the dyld shared cache. Filter threads block on `apfs_vnop_pagein` → `buf_biowait`, causing verdict latency to climb by over **100×** (from ~188 ms baseline to 21+ seconds in controlled M3 testing).
3. **Silent fail-open by design:** When the NE Framework cannot obtain timely verdicts from a content filter, macOS **fails open** — passing network traffic through unfiltered with **no user alert, no menu bar warning, and no system log entry** indicating degraded enforcement.

> **Key takeaway:** This is not a bug in LuLu or any single firewall vendor; it is a property of Apple's user-space Network Extension Framework. Treating LuLu as your *only* firewall means a single memory spike can silently drop your network policy to allow-all.

---

## 2. How Kernel `pf` (Murus) Closes That Gap

macOS ships with OpenBSD-derived **`pf` (Packet Filter)** compiled directly into the **XNU kernel**:

- **No user-space verdict loop:** `pf` evaluates packets inline inside the kernel network stack. It is not subject to user-space Jetsam priority 40 paging or `NEFilterDataProvider` fail-open timeouts.
- **Default-deny inbound enforcement:** `block drop in log all` drops unsolicited inbound packets (SSH `22`, SMB `445`, VNC `5900`, ARD `3283`, exposed local databases/dev servers) before they ever reach a listening socket — even if a custom `LaunchDaemon` listens on an unexpected port (see [AIMF's SSHD backdoor research](https://aimfsecurity.com/blog/macos-sshd-backdoors-remote-login/)).
- **Strict outbound port guardrails:** In Travel / Untrusted Wi-Fi mode (Profile 2), `pf` enforces a hard kernel-level outbound port allowlist (`443/TCP`, `53/853`, `123/UDP`, DHCP) that persists regardless of user-space memory pressure.

**What `pf` cannot do by itself:** `pf` filters on network tuples (interface, IP, protocol, port). It cannot distinguish between Safari connecting to `443/TCP` and an unknown signed or unsigned binary exfiltrating data over `443/TCP`.

---

## 3. How the Three Layers Complement Each Other

```text
Incoming Packet ──► [1. Kernel pf / Murus] ──► [2. macOS Built-in ALF] ──► Local Socket / App
                     • Default-deny inbound     • Inbound app allowlist
                     • Port/IP/proto blocks     • Stealth Mode
                     • Immune to NE fail-open

Local App ────────► [3. LuLu (NE Filter)] ───► [1. Kernel pf / Murus] ──► Internet
                     • Per-app outbound rules   • Outbound port guardrails
                     • Unknown binary alerts    • Blocks SMB/Telnet egress
                     • Telemetry blocking       • Enforces Travel allowlist
```

1. **Kernel `pf` (Murus):** Hard floor at the network layer. Blocks inbound attacks, local service leakage, and forbidden outbound ports inside XNU.
2. **macOS Built-in Firewall (`socketfilterfw`):** Lightweight inbound app-level backup with Stealth Mode enabled (`System Settings → Network → Firewall`).
3. **LuLu (Objective-See):** Application-layer visibility for outbound connections over allowed ports like `443/TCP`, catching unknown binaries, unwanted telemetry, and suspicious processes before they leave your Mac.

---

## Related AIMF Security Research & Guides

- [LuLu Firewall Setup Guide](https://aimfsecurity.com/macos-defense-guides/macos-defense-lulu-firewall-setup/)
- [Murus Firewall Guide](https://aimfsecurity.com/macos-defense-guides/macos-defense-murus-firewall/)
- [macOS Built-in Firewall Lockdown](https://aimfsecurity.com/macos-defense-guides/macos-defense-system-firewall-lockdown/)
- [macOS Remote Login Settings vs. Custom SSHD Backdoors](https://aimfsecurity.com/blog/macos-sshd-backdoors-remote-login/)
- [AIMF Security Research Blog](https://aimfsecurity.com/blog/)
