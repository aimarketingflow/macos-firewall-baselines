#!/usr/bin/env bash
# =============================================================================
# AIMF Security — Read-Only macOS Firewall & Port-to-Process Diagnostic Audit
# =============================================================================
# Strictly READ-ONLY. Makes zero modifications to PF, Murus, LuLu, or macOS.
#
# Output is structured to help map open ports to exact macOS processes before
# configuring Murus (or analyzing sanitized logs with a local/secure AI).
#
# Usage:
#   bash scripts/verify-read-only.sh
#   sudo bash scripts/verify-read-only.sh   # (optional: shows root listeners & pfctl rules)
# =============================================================================
set -euo pipefail

echo "================================================================="
echo " macOS Firewall & Port-to-Process Audit (READ-ONLY)"
echo " Timestamp (UTC): $(date -u '+%Y-%m-%d %H:%M:%S UTC')"
echo "================================================================="
echo

echo "--- 1. macOS Built-in Application Firewall (ALF / socketfilterfw) ---"
if [ -x /usr/libexec/ApplicationFirewall/socketfilterfw ]; then
    /usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate || true
    /usr/libexec/ApplicationFirewall/socketfilterfw --getblockall || true
    /usr/libexec/ApplicationFirewall/socketfilterfw --getstealthmode || true
else
    echo "socketfilterfw not found."
fi
echo

echo "--- 2. Kernel PF (Packet Filter) Status ---"
if [ "$(id -u)" -eq 0 ]; then
    /sbin/pfctl -s info 2>&1 | head -n 12 || true
    echo
    echo "Active PF rules (first 40 lines):"
    /sbin/pfctl -sr 2>&1 | head -n 40 || true
else
    echo "Note: Run with sudo to inspect active kernel PF state (sudo pfctl -s info && sudo pfctl -sr)."
fi
echo

echo "--- 3. Listening TCP Sockets (Look for *:PORT vs 127.0.0.1:PORT) ---"
echo "Tip: Entries showing '*:<port>' are bound to 0.0.0.0 (all interfaces)."
lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null || echo "No listening TCP sockets visible for current user (run with sudo to include root daemons)."
echo

echo "--- 4. Active UDP Sockets (DNS 53, mDNS 5353, QUIC 443, VPN, WebRTC) ---"
lsof -nP -iUDP 2>/dev/null | head -n 40 || echo "No UDP sockets visible for current user."
echo

echo "--- 5. Active System Extensions (LuLu / Network Filters) ---"
if command -v systemextensionsctl >/dev/null 2>&1; then
    systemextensionsctl list 2>&1 | head -n 40 || true
else
    echo "systemextensionsctl not available."
fi
echo
echo "Audit complete (zero system changes made)."
echo "Reminder: Sanitize usernames/IPs before sharing diagnostics outside a local AI model."
