# Emergency Rollback & Lockout Recovery Guide

Read this page **before** applying any new firewall policy. Every rule in this repository is designed to preserve everyday connectivity, but mistyped custom rules or strict travel rules on an unfamiliar network can block an app or captive portal.

---

## 1. Immediate Rollback for Kernel `pf` (Terminal)

Open **Terminal** locally on your Mac and run:

```bash
# 1. Disable PF immediately (restores normal network flow right away)
sudo pfctl -d

# 2. Reload macOS's stock default PF ruleset (keeps Apple's default anchors intact)
sudo pfctl -f /etc/pf.conf

# 3. Confirm PF status
sudo pfctl -s info | head -n 5
```

> **Note:** On macOS, `/etc/pf.conf` is the system default file containing Apple's `com.apple/*` anchors. Never overwrite `/etc/pf.conf` without keeping a backup copy (e.g., `sudo cp -p /etc/pf.conf /etc/pf.conf.stock.bak`).

You can also use the included helper script:

```bash
# Dry-run (prints commands only — makes zero changes):
bash scripts/emergency-reset.sh

# Execute safe reset (requires explicit --confirm flag and sudo):
sudo bash scripts/emergency-reset.sh --confirm
```

---

## 2. Reverting Murus Safely

If you applied rules through **Murus**:

1. Click the **Murus** icon in your menu bar (or open **Murus.app**).
2. Toggle the **PF Firewall** switch to **OFF** — this immediately stops enforcement.
3. To switch back to a less restrictive profile, open **Murus Configurator → Configuration Profiles** and load your saved baseline or a Murus default preset.
4. If Murus fails to start PF or you want a completely clean slate, use Murus's built-in **Stop PF / Reset to Default** option, then confirm with `sudo pfctl -s info`.
5. **Reboot safety check:** If you configured Murus to load PF at boot (`Murus Boot Scripts`) and a broken rule reloads on restart, disable the Murus boot script inside Murus Preferences (or disable PF via `sudo pfctl -d` after login) before adjusting the ruleset.

---

## 3. Reverting or Isolating LuLu Safely

If a specific application stops connecting and you are unsure whether **LuLu** or **`pf` / Murus** blocked it:

1. Click the **LuLu** icon in the macOS menu bar.
2. Select **Disable** (or switch temporarily to **Passive Mode** in LuLu Settings).
3. Retest the app:
   - **If it works now:** LuLu blocked it. Re-enable LuLu, open **Rules**, search for the application, and switch its rule to **Allow** (scoped to the needed port/endpoint if appropriate).
   - **If it is still blocked:** The block is coming from `pf` / Murus, macOS Built-in Firewall, a VPN kill switch, or DNS — not LuLu. Re-enable LuLu and inspect `pf` logs or temporarily disable `pf` to isolate.

---

## 4. Resetting macOS Built-in Firewall (ALF)

If an inbound local service you intentionally want (such as local printer sharing or screen sharing on a trusted home LAN) is blocked by macOS ALF:

- GUI: **System Settings → Network → Firewall → Options…** → uncheck *"Block all incoming connections"* temporarily, or add the specific trusted app.
- CLI check (read-only):
  ```bash
  /usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate --getblockall --getstealthmode
  ```

---

## 5. Golden Rules to Avoid Lockouts

1. **Always run `pfctl -nf <file>` first** — never load an untested `pf.conf`.
2. **Never test strict `pf` rules over an SSH-only session** without physical console access or an auto-reverting timer.
3. **Never remove `set skip on lo0`** — blocking loopback breaks macOS system services and local IPC.
4. **Change one layer at a time** — test `pf` / Murus changes with LuLu in a known-good state, and vice versa, so troubleshooting takes seconds.
