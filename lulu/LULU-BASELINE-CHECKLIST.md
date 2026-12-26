# LuLu Outbound Firewall — Practical Everyday Baseline Checklist

[LuLu](https://objective-see.org/products/lulu.html) (by Objective-See) is a free, open-source **outbound application-layer firewall** for macOS. Pair it with **Murus / `pf`** (kernel network layer) and **macOS Built-in Firewall** (inbound app layer) for defense-in-depth.

> **Important Context:** LuLu runs as a user-space Network Extension (`NEFilterDataProvider`). Under severe RAM pressure, macOS can fail open on Network Extensions without warning — see [docs/WHY-LAYERING-MATTERS.md](../docs/WHY-LAYERING-MATTERS.md). Always pair LuLu with kernel `pf` (Murus).

---

## 1. Recommended First-Week Ramp-Up

1. **Install & approve the System Extension** in **System Settings → Privacy & Security** (within 30 minutes of installation).
2. **Days 1–2 (Passive Mode + "Allow Apple Programs" + "Allow Already Installed Programs" ON):**
   - Learn your Mac's normal outbound baseline without alert fatigue.
   - Review LuLu's **Rules** window to see which background updaters and telemetry helpers are already phoning home.
3. **Day 3+ (Switch to Interactive Mode):**
   - Every *new* or newly modified binary that initiates an outbound connection triggers an interactive prompt showing **Process Path**, **Code Signing Status**, **Remote Endpoint**, and **Port**.
   - Keep **Block DNS Traffic** unchecked (unless you intentionally funnel all DNS through a single encrypted proxy/resolver binary).
   - Keep **Allow Apple Programs** enabled for everyday stability (advanced users auditing Apple telemetry can disable it selectively, expecting extra prompts for iCloud, Software Update, and OCSP/CRLite).

---

## 2. Everyday Outbound Rule Checklist

### Usually Allow (Scoped Where Possible)

| App Category | Examples | Recommended LuLu Scope | Notes |
|---|---|---|---|
| **Web Browsers** | Safari, Firefox, Brave, Chrome | Allow (`*` or `443/TCP`, `80/TCP`) | Optionally block `443/UDP` (QUIC) in Murus/PF or LuLu if you prefer TCP/443 TLS fallback. |
| **Apple System Services** | Software Update, `trustd`, iCloud, App Store | Allow via *"Allow Apple Programs"* | Required for OS security updates, notarization/revocation checks, and NTP sync. |
| **DNS / Encrypted DNS Clients** | `mDNSResponder`, NextDNS / Control D / AdGuard / VPN DNS | Allow `53`, `853/TCP`, `443/TCP` | Blocking system DNS breaks all browsers. |
| **Communication & Video Calls** | Signal, Slack, Zoom, Teams, FaceTime | Allow (endpoint/app-level) | Video apps use `443/TCP` plus optional UDP media ports (`3478-3481`, `8801-8802`). |
| **Password Managers & Sync** | 1Password, Bitwarden, Proton Pass | Allow (`443/TCP`) | Verify code signature before clicking Allow. |
| **VPN Clients** | WireGuard, Mullvad, Tailscale, Proton VPN | Allow | Required for travel / untrusted Wi-Fi protection. |
| **Developer Tools** *(Profile 3)* | `git`, `ssh`, `brew`, `npm`, `pip`, `cargo`, `gh` | Allow (`443/TCP`, `22/TCP` for `ssh`/`git`) | Keep `curl`, `python3`, and `bash` set to **Ask / Temporary Allow** rather than permanent Allow All so malicious scripts cannot silently exfiltrate data. |

### Review Carefully — Frequently Block or Scope Tightly

| Process / Category | Why It Deserves Scrutiny | Recommended Action |
|---|---|---|
| **Unsigned binaries or binaries in `/tmp`, `/var/tmp`, `~/Downloads`** | Classic malware dropper / infostealer staging locations | **Block** immediately and investigate with Activity Monitor + `codesign -dvvv <path>` |
| **Adobe / Office / IDE / Printer Telemetry Helpers** | Background analytics agents that do not need continuous internet access | **Block** telemetry helper binaries while keeping the main app functional |
| **Scripting Interpreters (`curl`, `osascript`, `python3`, `nc`, `sh`)** | Commonly abused as living-off-the-land exfiltration tools | **Never permanently Allow All** — approve per-session or per-endpoint only |
| **Apps with no legitimate reason to be online** | Offline PDF editors, local media players, calculator/utility apps | **Block** completely |

---

## 3. Verifying a Suspicious LuLu Alert (30-Second Triage)

When LuLu pops up an unexpected alert:

1. **Click the process details chevron** in the LuLu alert to see the full executable path and signing authority.
2. **Cross-check in Activity Monitor → Network tab** (or Terminal):
   ```bash
   # Check code signature of the binary
   codesign -dvvv /path/to/binary

   # Check parent process and open connections (read-only)
   lsof -nP -i -a -p <PID>
   ```
3. **When in doubt, click Block (Once)** — you can always promote a rule to Allow later in **LuLu → Rules** if a legitimate feature breaks.

---

## 4. Safe Rollback / Troubleshooting

If an app stops working after creating a LuLu rule:

1. Click the **LuLu menu bar icon → Disable** briefly to confirm whether LuLu is the cause.
2. Re-enable LuLu, open **Rules**, locate the app, edit or delete the overly broad block rule, and restart the app.
3. For full multi-layer rollback instructions, see [docs/RECOVERY.md](../docs/RECOVERY.md).
