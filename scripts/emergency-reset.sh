#!/usr/bin/env bash
# =============================================================================
# AIMF Security — Safe PF Emergency Reset Helper
# =============================================================================
# DRY-RUN BY DEFAULT. Will NOT modify PF unless you pass `--confirm` explicitly
# AND run with root privileges (sudo).
#
# Usage:
#   bash scripts/emergency-reset.sh              # Dry-run preview only
#   sudo bash scripts/emergency-reset.sh --confirm  # Disable PF & reload stock /etc/pf.conf
# =============================================================================
set -euo pipefail

CONFIRM=0
for arg in "$@"; do
    if [ "$arg" = "--confirm" ]; then
        CONFIRM=1
    fi
done

if [ "$CONFIRM" -ne 1 ]; then
    cat <<'EOF'
[DRY-RUN] No changes made.

If you locked yourself out of network access after testing PF rules, run:

  sudo pfctl -d
  sudo pfctl -f /etc/pf.conf

Or re-run this script with explicit confirmation:

  sudo bash scripts/emergency-reset.sh --confirm

Additional GUI rollback steps:
  - Murus: Open Murus -> toggle PF Firewall OFF.
  - LuLu:  Click LuLu menu bar icon -> Disable (or switch to Passive Mode).
  - Full guide: docs/RECOVERY.md
EOF
    exit 0
fi

if [ "$(id -u)" -ne 0 ]; then
    echo "ERROR: --confirm requires root privileges. Run: sudo bash scripts/emergency-reset.sh --confirm" >&2
    exit 1
fi

echo "Step 1/3: Disabling PF..."
/sbin/pfctl -d || true

echo "Step 2/3: Loading stock macOS /etc/pf.conf (without re-enabling PF)..."
if [ -f /etc/pf.conf ]; then
    /sbin/pfctl -f /etc/pf.conf
else
    echo "WARNING: /etc/pf.conf not found; PF remains disabled." >&2
fi

echo "Step 3/3: Current PF status:"
/sbin/pfctl -s info | head -n 6 || true
echo
echo "PF reset complete. If using Murus, also verify Murus's UI toggle is OFF before editing rules."
