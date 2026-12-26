# Murus Editions & Why This Repo Uses Plain `pf.conf` + UI Checklists

## 1. Murus Developer & Edition Overview (Verified Against `murusfirewall.com`)

**Developer:** Murus is developed by **The Murus Team (`murus.it`)** — *not* Objective Development (the makers of Little Snitch).

Murus is a GUI frontend for macOS's built-in **PF (Packet Filter)** kernel firewall. It is available in three standalone editions plus a Pro Bundle:

| Edition | Licensing | Inbound PF Filtering & Logging | Outbound PF Filtering & Logging | Custom / Raw PF Rules | Best Match in This Repo |
|---|---|---|---|---|---|
| **Murus Lite** | **Free** (non-commercial) | Yes | No | No | Inbound port protection from **Profile 1** & **Profile 3** (paired with **LuLu** for outbound control) |
| **Murus Basic** | **$10** single ($15 family) | Yes | Yes | Basic presets & adaptive firewall | **Profile 1**, **Profile 2**, and **Profile 3** via Murus UI checklists |
| **Murus Pro** | **$25** single | Yes | Yes | Yes (Custom rules, fully customized PF rulesets, NAT, PF Log Reader) | Full `pf.conf` custom rules + all three profiles + realtime PF Log Reader |
| **Pro Bundle** | **$40** single ($55 family) | Yes | Yes | Yes + bundles **Vallum** (app firewall), **VallumES**, **Snail**, **Adsorb** | Power users who want Murus Pro + Vallum instead of or alongside LuLu |

> **Note on Application Filtering:** Murus itself controls **network-layer PF** (interfaces, IPs, ports, protocols). Application-level outbound filtering is provided by **LuLu** (free, open-source, from Objective-See) or **Vallum** (paid app-layer firewall from The Murus Team).

---

## 2. Why We Do Not Ship `.murus2Preset` Files in This Repo

Murus saves profiles in `/Library/Application Support/Murus/Profiles/*.murus2Preset`. Under the hood, each `.murus2Preset` file is an XML property list containing a base64-encoded binary **`NSKeyedArchiver`** object graph stamped with:

- `MurusVersion` (e.g., `2.7` vs. `3.0.1`)
- `murusBuild` (e.g., `501` in Murus 2.7 vs. `77` in Murus 3.0.1)
- `murusMode` (tied to the edition/mode active when saved)

Because of that binary serialization format:

1. **Cross-version breakage:** Profiles exported from Murus 2.7 can be rejected as unsupported after upgrading to Murus 3.0+.
2. **Edition mismatches:** A preset created in Murus Pro can fail or behave unexpectedly when loaded into Murus Lite or Murus Basic.
3. **Poor auditability:** Security baselines should be plain-text, diffable, and human-auditable — never opaque binary blobs downloaded from the internet.

**Our approach:** Every profile in `profiles/` ships two human-readable artifacts:

1. **`pf.conf`** — Commented, macOS `pfctl -nf` validated ruleset that works directly with macOS `pf` or Murus Pro custom rules.
2. **`MURUS-UI-CHECKLIST.md`** — Exact step-by-step settings so Murus Lite, Basic, and Pro users can build the same profile cleanly inside the current Murus Configurator UI in minutes.
