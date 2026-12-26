# Murus UI Checklist — Profile 02: Travel / Untrusted Wi-Fi Hardened

Use this checklist for coffee shops, hotels, airports, conferences, and any shared or untrusted Wi-Fi network.

---

## Compatible Murus Editions

- **Murus Basic ($10) & Murus Pro ($25):** Required for outbound PF default-deny filtering.
- *(Murus Lite users)*: Apply all **Inbound** blocks in Murus Lite, enable macOS Built-in Firewall Stealth Mode, switch **LuLu** to **Interactive Mode**, and route traffic over a trusted VPN.

---

## Step 1: PF Base Options

- **Block Policy:** `drop` (stealth)
- **Skip Interface:** Keep `lo0` skipped
- **Apple Anchors:** Keep `com.apple/*` enabled
- **Default Inbound Policy:** **Block & Log**
- **Default Outbound Policy:** **Block & Log** (strict allowlist mode)

---

## Step 2: Inbound Rules

- Leave **all** inbound service rules blocked (zero inbound exceptions).
- Ensure **AirDrop** is set to *Receiving Off*, **AirPlay Receiver** is *Off*, and all **Sharing** services (File Sharing, Screen Sharing, Remote Login, Remote Management) are *Off* in macOS System Settings.

---

## Step 3: Outbound Allowlist Rules (Only Essentials)

Add explicit **Pass (stateful)** outbound rules for ONLY the services below:

| Service | Protocol | Port(s) | Action | Purpose |
|---|---|---|---|---|
| HTTPS / Web / DoH | TCP | `443` | **Pass** | Encrypted web browsing, webmail, Apple updates, DoH |
| DNS over TLS (DoT) | TCP | `853` | **Pass** | Encrypted system DNS |
| DNS (Standard) | UDP & TCP | `53` | **Pass** | Required for local router DNS & Wi-Fi captive portals |
| DHCP (IPv4) | UDP | `67`, `68` | **Pass** | Required to obtain/renew Wi-Fi IP leases |
| DHCPv6 | UDP | `546`, `547` | **Pass** | Required on IPv6 Wi-Fi networks |
| NTP | UDP | `123` | **Pass** | Keeps system clock accurate so TLS certificates do not break |
| *(Optional)* Your VPN | UDP | `51820` (WireGuard) or `500, 4500` (IKEv2) | **Pass** | Uncomment/add only the VPN protocol you use |
| *(Temporary)* Captive Portal | TCP | `80` | **Pass (Temporary)** | Enable only while signing into hotel/airport Wi-Fi, then disable |

**Explicitly left blocked outbound:**
- `5353/UDP` (mDNS / Bonjour hostname broadcast)
- `1900/UDP` (SSDP / UPnP)
- `137-139`, `445`, `548` (SMB / NetBIOS / AFP)
- `443/UDP` (QUIC — browsers cleanly fall back to `443/TCP`)
- `22/TCP` (SSH), `23/TCP` (Telnet), `3389/TCP` (RDP)

---

## Step 4: Captive Portal Workflow & Recovery

1. Save this profile in Murus as **`Travel-Untrusted-WiFi`**.
2. If a hotel or airport login page does not appear:
   - Temporarily toggle `80/TCP` outbound ON (or switch to `Everyday-Internet` for 60 seconds),
   - Complete the Wi-Fi portal sign-in,
   - Connect your VPN and switch back to **`Travel-Untrusted-WiFi`**.
3. If you lose connectivity completely, toggle Murus **OFF** or follow [docs/RECOVERY.md](../../docs/RECOVERY.md).
