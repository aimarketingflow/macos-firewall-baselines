# Choosing Between LuLu and Murus (and How macOS NE Fail-Open Factors In)

A common question on macOS is whether you should install **LuLu**, **Murus**, or **both**.

**Our practical recommendation for everyday macOS users: pick ONE primary third-party firewall — either LuLu *or* Murus — and pair it with macOS's built-in Application Firewall (ALF) + Stealth Mode.** Running two separate third-party firewalls simultaneously creates rule overlap and makes troubleshooting blocked apps twice as frustrating when something breaks on travel Wi-Fi or over a VPN.

---

## 1. Side-by-Side: LuLu vs. Murus (`pf`)

| Dimension | **LuLu** (Objective-See) | **Murus** (The Murus Team) |
|---|---|---|
| **Official Website** | [objective-see.org/products/lulu.html](https://objective-see.org/products/lulu.html) | [murusfirewall.com/murus/](https://www.murusfirewall.com/murus/) |
| **Cost** | **Free & Open Source** (donation-supported) | **Murus Lite: Free** (inbound only) · **Basic: $10** · **Pro: $25** · **Pro Bundle: $40** |
| **Where It Runs** | User-space System Extension (`NEFilterDataProvider`) | **XNU Kernel** (`pf` Packet Filter) |
| **Primary Strength** | Outbound **app-by-app visibility** — pops up with process path, code signature, and destination so you choose Allow vs. Block | **Port & protocol lockdown** — stealth default-deny inbound (`block drop in log all`) + blocking ports everyday users never need |
| **Best For** | People who want interactive popups to stop noisy telemetry, unknown binaries, and unwanted phone-home apps (including over open Wi-Fi & VPNs) | People who want hard port lockdown, zero popup fatigue, and diagnostics-driven control over listening & outbound ports |
| **Key Tradeoff** | Outbound-only (rely on macOS ALF for inbound); subject to macOS **NE fail-open** under severe RAM pressure | Filters by IP/port/protocol, not app binary (use macOS `lsof`/`sysdiagnose` + local/secure AI to map ports to apps) |

---

## 2. Understanding macOS Network Extension Fail-Open (Why Architecture Matters)

Modern third-party macOS application firewalls — including **LuLu**, **Little Snitch**, and enterprise macOS EDR network filters — rely on Apple's user-space **Network Extension Framework** (`NEFilterDataProvider`).

In AIMF Security's Apple Silicon memory-pressure testing (reproduced on M1 8 GB and M3 16 GB Macs):

1. **Background memory priority:** `NEFilterDataProvider` System Extensions run at **Jetsam Priority 40 (Background)** and cannot wire memory into RAM with `mlock()`.
2. **Paging stalls verdict delivery:** Under severe RAM exhaustion (e.g., runaway IDEs, browsers, or a memory-exhaustion attack), the kernel reclaims pages from the firewall extension. Filter threads block on `apfs_vnop_pagein` → `buf_biowait`, increasing verdict latency by **100×+** (from ~188 ms baseline to 21+ seconds in M3 tests).
3. **Silent fail-open:** When the NE Framework stops receiving verdicts, macOS **fails open** — passing network traffic through unfiltered with **no user alert, no menu bar warning, and no system log entry**.

> **How to use this fact when choosing your tool:**
> - This is an architectural behavior of Apple's Network Extension Framework, **not** a bug specific to LuLu.
> - If you run **LuLu** (especially on an 8 GB Mac), keep an eye on Memory Pressure in Activity Monitor and keep macOS's Built-in Firewall + Stealth Mode enabled.
> - If you prioritize **kernel-level enforcement that never fails open under user-space RAM spikes** — or want strict inbound/outbound port lockdown with zero popup fatigue — **Murus (`pf`)** runs directly inside XNU and is unaffected by user-space NE paging.

*(Advanced security practitioners who explicitly accept the extra troubleshooting complexity can still run both — using Murus for inbound port lockdown and LuLu for outbound app alerts — but everyday users are better served mastering **one** cleanly.)*

---

## Related AIMF Security Guides

- [LuLu Firewall Setup Guide](https://aimfsecurity.com/cyber-defense-guides-by-device/macos-defense-hub/macos-defense-lulu-firewall/)
- [Murus Firewall (`pf`) Guide](https://aimfsecurity.com/cyber-defense-guides-by-device/macos-defense-hub/macos-defense-murus-firewall/)
- [macOS Built-in Firewall Configuration](https://aimfsecurity.com/cyber-defense-guides-by-device/macos-defense-hub/macos-defense-system-firewall-lockdown-configuration/)
- [macOS Remote Login Settings vs. Custom SSHD Backdoors](https://aimfsecurity.com/blog/macos-sshd-backdoors-remote-login/)
