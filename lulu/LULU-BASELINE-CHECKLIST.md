# LuLu Outbound Firewall — Practical Usage, Allow vs. Block, Open Wi-Fi & VPN Checklist

[LuLu](https://objective-see.org/products/lulu.html) (by Objective-See) is a free, open-source **outbound application-layer firewall** for macOS. Pair LuLu with **macOS Built-in Firewall + Stealth Mode** (for inbound protection). We recommend choosing **either LuLu *or* Murus** as your primary third-party firewall rather than stacking both.

---

## 1. Recommended First-Week Ramp-Up

1. **Install & approve the System Extension** in **System Settings → Privacy & Security** within 30 minutes of installation.
2. **Days 1–2 (Passive Mode):** Enable **Allow Apple Programs** and **Allow Already Installed Programs** initially so you can observe your normal baseline in the Rules window without getting buried in popups.
3. **Day 3+ (Interactive Mode):** Switch to Interactive Mode so every *new* or newly modified binary that tries to connect out prompts you first.

---

## 2. When a LuLu Alert Pops Up: 5-Question Allow vs. Block Framework

Never click "Allow" on reflex. Before answering any LuLu popup, check these five details inside the alert window:

1. **Did I just open or trigger this app?**
   - If you just clicked Check for Updates in Firefox and Firefox prompts, that is expected.
   - If an unfamiliar helper wakes up while your Mac is idle, pause and inspect.
2. **Where does the binary live?** (Click the process chevron to see the full path.)
   - **Expected:** `/Applications/<App>.app/...`, `/System/...`, `/usr/libexec/...`, `/opt/homebrew/bin/...`
   - **Red flag → Block immediately:** `/tmp/...`, `/var/tmp/...`, `~/Downloads/...`, hidden dot-directories, or random-string names.
3. **Is it code-signed by the vendor you expect?**
   - Verify the signing authority / Team ID matches the app's real developer. Unsigned or ad-hoc signed binaries requesting internet access deserve **Block** until verified (`codesign -dvvv /path/to/binary`).
4. **Where is it connecting, and on what port?**
   - Expected vendor domain on `443/TCP` (HTTPS) is normal.
   - Raw IP addresses, non-standard high ports, or analytics/telemetry subdomains (`telemetry.*`, `metrics.*`, `crashlytics.*`) are strong candidates to **Block** (or scope tightly).
5. **Which rule scope should I choose?**
   - **Allow (Until Quit / Temporary):** Best default whenever you are unsure, testing a new tool, or signing into a captive portal.
   - **Allow (Process → Specific Endpoint/Port):** Best for utilities that only need one server (e.g., an updater or VPN client).
   - **Allow (Process → Any):** Reserve for trusted browsers, chat apps, and core sync clients.
   - **Block (Process):** Best for offline apps, telemetry helpers, and suspicious or unsigned binaries.

---

## 3. Everyday Allow vs. Block Cheat Sheet

| Category | Typical Processes / Apps | Recommended LuLu Action | Notes |
|---|---|---|---|
| **Web Browsers** | Safari, Firefox, Brave, Chrome | **Allow** (Process) | Normal browsing (`443/TCP`, `80/TCP`). |
| **Apple System Services** | Software Update, `trustd`, iCloud, NTP | **Allow Apple Programs** (ON) | Keeps OS security updates, revocation checks, and clock sync working. |
| **DNS Resolvers** | `mDNSResponder`, NextDNS / Control D / AdGuard | **Allow** (`53`, `853/TCP`, `443/TCP`) | **Allow DNS Traffic** (`53/UDP`) is unchecked by default so LuLu monitors per-app DNS; developers on LuLu 4.5+ can also check **Allow Localhost Traffic** for `127.0.0.1` dev tools. |
| **Communication & Video** | Signal, Slack, Zoom, Teams, FaceTime | **Allow** (signed app) | Uses `443/TCP` + WebRTC UDP media ports. |
| **VPN Clients** | WireGuard, Mullvad, Proton VPN, Tailscale | **Allow** (VPN app + helper daemon) | Required so your VPN tunnel stays connected (see Section 5 below). |
| **Scripting / CLI Binaries** | `curl`, `python3`, `osascript`, `nc`, `bash`, `sh` | **Ask / Temporary Allow Only** | **Never permanently Allow All** — prime living-off-the-land exfiltration tools. |
| **Telemetry & Offline Apps** | Adobe/Office/printer analytics agents, offline PDF/media viewers | **Block** | Main apps still work with telemetry helpers blocked. |
| **Unsigned / Staging Binaries** | Anything in `/tmp`, `/var/tmp`, `~/Downloads` | **Block** & investigate | Inspect with Activity Monitor + `codesign -dvvv`. |

---

## 4. Best Practices on Open / Public Wi-Fi

When connecting at airports, hotels, coffee shops, or conferences:

- **Use Interactive Mode:** Ensure LuLu is actively prompting for new binaries before joining public Wi-Fi.
- **Keep macOS Built-in Firewall + Stealth Mode ON:** LuLu controls *outbound* traffic only; macOS ALF handles inbound protection.
- **Handle Captive Portals Temporarily:** Hotel/airport sign-in pages trigger `CaptiveNetworkAssistant` or your browser on `80/TCP` / `53/UDP`. Click **Allow Temporarily (Until Quit)** rather than creating permanent rules for hotel login domains.
- **Default to "Block (Until Quit)" for Surprises:** If a background updater or sync daemon you don't need right now pops up on open Wi-Fi, block it temporarily until you are back on a trusted network or inside your VPN.
- **Watch RAM Pressure:** Because LuLu runs as a user-space Network Extension, avoid letting heavy apps exhaust RAM on 8 GB Macs (Apple's NE Framework can silently fail open under extreme memory pressure — see [docs/WHY-LAYERING-MATTERS.md](../docs/WHY-LAYERING-MATTERS.md)).

---

## 5. Best Practices with VPN Connections

LuLu works smoothly alongside WireGuard, Mullvad, Proton VPN, IPSec/IKEv2, and OpenVPN when you follow four habits:

1. **Allow the VPN app *and* its privileged helper daemon:** Most macOS VPNs use a separate helper binary (under `/Library/PrivilegedHelperTools/` or inside the `.app` bundle) to establish the tunnel (`51820/UDP`, `500/4500/UDP`, `1194`, or `443/TCP`). Verify its code signature and **Allow** it — blocking the helper causes silent tunnel drops or kill-switch lockouts.
2. **Understand filter order:** LuLu inspects the originating macOS process *before* traffic is wrapped into the VPN tunnel. That means blocking a telemetry helper in LuLu still stops it even when your VPN is connected!
3. **Watch for DNS or background leaks outside the tunnel:** If you see third-party updaters or `mDNSResponder` attempting direct connections while your VPN is reconnecting, keep your VPN's **kill switch** enabled and verify DNS is routed through the VPN resolver.
4. **Test after VPN app updates:** When a VPN client updates its binary, macOS code-signing hashes can change and trigger a fresh LuLu prompt — re-verify the signature and approve so your tunnel reconnects cleanly.

---

## 6. Safe Rollback & Isolation

If an app stops working after blocking a popup:
1. Click the **LuLu menu bar icon → Disable** briefly to verify whether LuLu caused the block.
2. Re-enable LuLu, open **Rules**, search for the app, edit or delete the overbroad block rule, and restart the app.
3. Full recovery steps: [docs/RECOVERY.md](../docs/RECOVERY.md).
