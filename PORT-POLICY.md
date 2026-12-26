# macOS Everyday Firewall Port-Policy Matrix

This document defines **what normal macOS internet use actually requires outbound** versus **which inbound and lateral-movement ports should be blocked by default**. Every rule in `profiles/` maps directly back to this table.

> **Important PF Principle:** macOS `pf` is **stateful** (`keep state` / `modulate state`). When your Mac initiates an outbound connection (for example, HTTPS to port `443/TCP`), `pf` tracks the connection in its state table and automatically allows return packets back to your Mac's ephemeral port. You do **not** need inbound allow rules for normal web browsing, email, or updates.

---

## 1. Outbound Ports: What Everyday Internet Use Actually Needs

| Service / Protocol | Port(s) & Transport | Everyday Internet (Profile 1) | Travel / Untrusted Wi-Fi (Profile 2) | Dev / Localhost-Safe (Profile 3) | Usability & Security Notes |
|---|---|---|---|---|---|
| **Loopback (`lo0`)** | All (`127.0.0.1`, `::1`) | Allow (`set skip on lo0`) | Allow (`set skip on lo0`) | Allow (`set skip on lo0`) | Essential for macOS IPC, XPC, local proxies, and local dev servers. Never block `lo0`. |
| **HTTPS (Web, APIs, DoH, Software Update)** | `443/TCP` | Allow | Allow | Allow | Covers 95%+ of modern web browsing, webmail, Apple updates, and DNS-over-HTTPS (DoH). |
| **HTTP (Captive Portals / Redirects / OCSP)** | `80/TCP` | Allow (optional to disable) | **Blocked by default** (commented captive-portal toggle) | Allow (optional to disable) | Needed temporarily for hotel/airport Wi-Fi sign-in pages and legacy HTTP→HTTPS redirects. |
| **DNS (Standard)** | `53/UDP`, `53/TCP` | Allow | Allow (prefer encrypted DNS / VPN once connected) | Allow | Blocking `53` entirely can break captive portals and local router DNS resolution. |
| **DNS over TLS (DoT)** | `853/TCP` | Allow | Allow | Allow | Encrypted system/resolver DNS without relying on plaintext port 53. |
| **DHCP (IPv4 & IPv6 Lease)** | `67-68/UDP` (`546-547/UDP` IPv6) | Allow | Allow | Allow | Required to acquire and renew IP addresses on Wi-Fi and Ethernet. Blocking breaks connectivity when leases expire. |
| **NTP (Clock Sync)** | `123/UDP` | Allow | Allow | Allow | Required for accurate system time. Clock drift causes TLS/HTTPS certificate validation failures across every browser and OS service. |
| **QUIC / HTTP3** | `443/UDP` | Allowed in default stateful mode; documented block option | **Blocked** (cleanly falls back to `443/TCP`) | Allowed in default stateful mode; documented block option | Blocking `443/UDP` forces browsers (Chrome, Safari, Firefox) to fall back cleanly to `443/TCP` TLS, which is simpler to log and inspect. |
| **WebRTC / Video Calls** (Zoom, Google Meet, Teams, FaceTime) | `3478-3481/UDP`, `8801-8802/UDP`, `16384-16403/UDP` | Allowed in default stateful mode (documented in strict mode) | **Blocked** (falls back to `443/TCP` or runs inside VPN) | Allowed in default stateful mode | Major video platforms work over `443/TCP` fallback, though UDP lowers audio/video jitter. On untrusted Wi-Fi, route calls through a VPN or enable the commented WebRTC block selectively. |
| **Email Clients** (IMAP/SMTP) | `993/TCP`, `587/TCP`, `465/TCP` | Allowed in default stateful mode (commented in strict mode) | Commented opt-in (or via VPN) | Allowed in default stateful mode | Not needed if you use webmail (`443/TCP` only). |
| **VPN Tunnels** (WireGuard, IPSec/IKEv2, OpenVPN) | `51820/UDP`, `500/UDP`, `4500/UDP`, `1194/UDP,TCP` | Allowed in default stateful mode | Commented opt-in (uncomment your VPN protocol) | Allowed in default stateful mode | Recommended on public Wi-Fi; adjust port if your provider uses a custom port. |
| **Outbound SSH / Git** | `22/TCP` | Optional (commented block for non-devs) | **Blocked** (use VPN if needed) | **Allow** | Everyday users rarely initiate SSH; developers need `22/TCP` for Git/SSH remotes (or Git over `443/TCP`). |
| **ICMP & ICMPv6 Control** | Echo out, Path MTU (`frag-needed`), IPv6 NDP (`133-136`) | Allow minimal (`keep state`) | Allow minimal MTU + IPv6 NDP (`133-136`) only | Allow minimal (`keep state`) | **Warning:** Blocking all ICMPv6 breaks IPv6 Neighbor Discovery (`routeradv`, `routersol`, `neighbrsol`, `neighbradv`) and Path MTU Discovery. |

---

## 2. Inbound & Lateral-Movement Ports: Blocked by Default

Every baseline profile starts with **`block drop in log all`** (stealth drop — no TCP RST or ICMP unreachable replies) and explicitly blocks and logs high-risk ports so they are never accidentally exposed by future rules.

| Port(s) & Transport | Service / Protocol | Why It Must Be Blocked by Default | Notes / Opt-In Exception |
|---|---|---|---|
| **`22/TCP`** | SSH / macOS Remote Login | Brute-force target and lateral-movement vector. Also note: disabling macOS Remote Login in System Settings does not stop custom `LaunchDaemon` SSH listeners on alternate ports (see [AIMF SSHD Backdoor Research](https://aimfsecurity.com/blog/macos-sshd-backdoors-remote-login/)). | Only allow from a single trusted RFC 1918/documentation admin host if explicitly required. |
| **`137-139/TCP,UDP`**, **`445/TCP`** | NetBIOS & SMB File Sharing | Primary LAN lateral-movement and credential-relay vector. Also blocked outbound in all profiles unless you explicitly enable LAN file sharing. | Keep disabled on public Wi-Fi and laptops that roam networks. |
| **`548/TCP`** | AFP (Apple Filing Protocol) | Legacy Apple file-sharing protocol; deprecated and unnecessary for modern internet use. | Block in both directions unless maintaining legacy local storage. |
| **`5900/TCP,UDP`** | VNC / macOS Screen Sharing | Direct remote graphical control. Frequently left listening on `0.0.0.0` when Screen Sharing is enabled. | Disable in System Settings → General → Sharing **and** block at `pf`. |
| **`3283/TCP,UDP`** | Apple Remote Desktop (ARD) | Remote administration protocol targeted on shared LANs. | Block unless enrolled in a managed enterprise environment that requires it. |
| **`5353/UDP`** | mDNS / Bonjour | Broadcasts your Mac's hostname and local services to every device on the Wi-Fi segment. | Blocked inbound in all profiles; blocked **both directions** in Profile 2 (Travel/Untrusted Wi-Fi). On a trusted home LAN, you may allow local printing/AirPrint selectively. |
| **`5000/TCP`**, **`7000/TCP`** | macOS AirPlay Receiver | macOS listens on ports 5000/7000 when AirPlay Receiver is enabled, exposing local HTTP/RTSP endpoints. | Turn off AirPlay Receiver in System Settings → General → AirDrop & Handoff **and** block inbound at `pf`. |
| **`1900/UDP`** | SSDP / UPnP | Local network discovery protocol commonly abused for device profiling and reflection. | Block inbound across all profiles; block outbound in Travel profile. |
| **`3306`, `33060`, `5432`, `6379`, `27017/TCP`** | MySQL, MySQL X, PostgreSQL, Redis, MongoDB | Local databases often bind to `0.0.0.0` by default in Homebrew/Docker setups, accidentally exposing unauthenticated DBs to coffee-shop Wi-Fi. | Blocked on all external interfaces; Profile 3 preserves `127.0.0.1` via `lo0`. Still bind DBs to `127.0.0.1` in their own configs! |
| **`3000`, `5173`, `8000`, `8080`, `8888/TCP`** | Local Dev Servers (Node, Vite, Python, PHP, Jupyter) | Dev servers frequently have debug modes enabled and no authentication. | Blocked on all external interfaces; Profile 3 preserves `127.0.0.1` via `lo0`. |
| **`20-21/TCP`, `23/TCP`, `3389/TCP`** | FTP, Telnet, RDP | Legacy cleartext protocols and top internet/LAN scan targets. | Blocked inbound and outbound (`23/TCP` Telnet & `445/TCP` SMB) by default. |

---

## 3. Protocol Tradeoff Deep Dives

### QUIC (`443/UDP`) vs. TCP Fallback (`443/TCP`)
- Modern browsers (Chrome, Edge, Firefox, Safari) attempt HTTP/3 over **QUIC (`443/UDP`)** first.
- **If you allow `443/UDP`:** Slightly faster page loads on lossy Wi-Fi/cellular connections.
- **If you block `443/UDP`:** Browsers seamlessly fall back to standard **TLS over `443/TCP`** with virtually no user-visible impact. Security teams often block `443/UDP` on untrusted networks (Profile 2) to keep logging, connection state tracking, and TLS inspection clean and predictable.

### WebRTC & Video Calls (Zoom, Meet, Teams, FaceTime)
- Video conferencing apps prefer high-port UDP (`3478-3481`, `8801-8802`, `16384-16403`) for low-latency media.
- When UDP is blocked (Profile 2 strict travel mode), Zoom, Google Meet, and Microsoft Teams automatically tunnel media over **`443/TCP`**. Expect slightly higher latency on poor Wi-Fi, or route video calls through a WireGuard/IPSec VPN tunnel so only the single VPN UDP port is exposed to the local Wi-Fi network.

### Captive Portals on Hotels & Airports
- Captive portals often intercept **`80/TCP`** and **`53/UDP`** before granting internet access.
- If you are using **Profile 2 (Travel / Untrusted Wi-Fi)** and cannot get a hotel login page to load:
  1. Temporarily switch to **Profile 1** (or uncomment the captive-portal `80/TCP` rule in Profile 2),
  2. Complete the Wi-Fi login page,
  3. Connect your VPN, and switch back to **Profile 2**.
