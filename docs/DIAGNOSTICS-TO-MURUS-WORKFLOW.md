# Using macOS System Diagnostics + Local/Secure AI to Build Your Murus Port Rules

Before locking down ports in **Murus**, you should know **which apps and services are actually listening on or using ports on your specific Mac**. Guessing leads to either leaving risky ports open (like a local database or Screen Sharing bound to `0.0.0.0`) or accidentally breaking a legitimate tool you rely on daily.

This workflow shows how to collect **read-only** macOS diagnostic snapshots, sanitize them, and use a **local or secure AI system** to turn raw port logs into an exact Murus configuration.

---

## Step 1: Collect Read-Only Port & Process Diagnostics

None of these commands change your system — they only read current network state.

```bash
# 1. All listening TCP sockets (maps exact process name + PID to port + bind address)
lsof -nP -iTCP -sTCP:LISTEN

# 2. Active outbound/established TCP connections (shows what your apps talk to during everyday use)
lsof -nP -iTCP -sTCP:ESTABLISHED

# 3. Listening & active UDP sockets (DNS, mDNS 5353, QUIC 443, VPN, WebRTC)
lsof -nP -iUDP

# 4. Full macOS socket table with process IDs
netstat -anv -p tcp | head -n 80
netstat -anv -p udp | head -n 80

# 5. Inspect any unfamiliar PID's full executable path and code signature
ps -p <PID> -o pid,ppid,user,comm,args
codesign -dvvv /path/to/binary
```

### Optional: Deeper Diagnostics via `sysdiagnose` & Murus PF Logs
- **`sudo sysdiagnose`** generates a comprehensive macOS diagnostic bundle in `/var/tmp/`. Inside the extracted archive, the **`lsof.txt`**, **`netstat.txt`**, and **`pf`** files capture a full point-in-time picture of every socket and daemon across the entire OS — including root-owned LaunchDaemons that unprivileged `lsof` hides.
- **Murus PF Log Reader** (included with Murus Pro) or `sudo tcpdump -n -e -ttt -i pflog0` lets you see which exact ports PF is dropping while you browse normally, making it easy to tune rules without guesswork.

---

## Step 2: Privacy Rule — Use a Local or Secure AI (Sanitize First!)

Raw `sysdiagnose` archives and `lsof` outputs can contain **private IP addresses, usernames, hostnames, MAC addresses, Wi-Fi SSIDs, and active cloud endpoints**.

1. **Preferred:** Run analysis on a **100% local AI model** running on your own Mac (for example, Ollama, LM Studio, or MLX on Apple Silicon) so zero device telemetry ever leaves your machine.
2. **Alternative:** Use an **enterprise / zero-data-retention (ZDR) secure AI workspace** where prompts and logs are not stored or used for model training.
3. **Never** upload a full raw `sysdiagnose` tarball or unredacted PF logs to a free consumer AI chat that trains on user data.
4. **Sanitize before pasting** (even with secure cloud AI):
   - Replace your local username with `user`
   - Replace real private IPs with RFC 5737 placeholders (`198.51.100.x`, `203.0.113.x`)
   - Omit serial numbers, MAC addresses, and Wi-Fi SSIDs — the AI only needs **process name, binary path, protocol (`TCP`/`UDP`), local/remote port, and bind scope (`127.0.0.1` vs `*:PORT`)**.

---

## Step 3: Ready-to-Use AI Analysis Prompt

Paste your sanitized `lsof` / `netstat` / PF log output beneath this prompt in your local or secure AI tool:

```text
You are a macOS network security engineer helping me configure Murus (macOS PF firewall)
for everyday internet use with least-privilege port lockdown.

Below is sanitized read-only port and process diagnostic output from my Mac
(from `lsof -nP -iTCP -sTCP:LISTEN`, `lsof -nP -iUDP`, and/or Murus PF logs).

Please produce:
1. A table mapping EVERY observed port to:
   - Process name & likely macOS app/daemon
   - Protocol (TCP/UDP) & direction (Inbound Listener vs. Outbound Client)
   - Bind scope (`127.0.0.1` localhost-only vs. `*:PORT` exposed to LAN/Wi-Fi)
   - Everyday Internet Necessity: [KEEP] | [LOCALHOST-ONLY] | [BLOCK IN MURUS + DISABLE SERVICE]
   - Plain-English explanation of what breaks if blocked

2. A list of specific high-risk listeners exposed on `*:PORT` (`0.0.0.0`) that I should
   both block inbound in Murus AND disable/rebind in macOS System Settings or app config
   (especially SSH 22, SMB 137-139/445, AFP 548, VNC 5900, ARD 3283, AirPlay 5000/7000,
   mDNS 5353, and local databases/dev servers like 3306, 5432, 6379, 8080).

3. Exact Murus UI Inbound & Outbound rules to add to my baseline profile
   (Everyday Internet, Travel/Untrusted Wi-Fi, or Developer/Localhost-Safe),
   flagging any ambiguous process I should inspect with `codesign -dvvv` before deciding.

--- BEGIN SANITIZED DIAGNOSTIC OUTPUT ---
[PASTE SANITIZED lsof / netstat / PF LOG LINES HERE]
--- END SANITIZED DIAGNOSTIC OUTPUT ---
```

---

## Step 4: Translate AI Findings into Your Murus Profile

1. **Close unneeded services at the source first:** If diagnostics show VNC (`5900`), AirPlay (`5000`/`7000`), or SSH (`22`) listening on `*:PORT`, disable them in **System Settings → General → Sharing** / **AirDrop & Handoff** *before* relying only on Murus.
2. **Rebind local dev/DB tools to `127.0.0.1`:** For databases (`3306`, `5432`, `6379`) or dev servers (`3000`, `8080`), bind them to `127.0.0.1` and keep `lo0` skipped in Murus so they stay fast locally while completely unreachable from Wi-Fi.
3. **Apply the matching baseline profile:** Start with [Profile 01 (Everyday Internet)](../profiles/01-everyday-internet/MURUS-UI-CHECKLIST.md), [Profile 02 (Travel / Untrusted Wi-Fi)](../profiles/02-travel-untrusted-wifi/MURUS-UI-CHECKLIST.md), or [Profile 03 (Developer / Localhost-Safe)](../profiles/03-developer-localhost-safe/MURUS-UI-CHECKLIST.md), then verify with `bash scripts/verify-read-only.sh`.
