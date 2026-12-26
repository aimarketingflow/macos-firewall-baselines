#!/usr/bin/env bash
# =============================================================================
# AIMF Security — Offline PF Ruleset Syntax Validator (Parse-Only)
# =============================================================================
# Runs `pfctl -nf` against every profile pf.conf in this repository.
# The `-n` flag parses and validates rules ONLY — it NEVER loads rules or
# modifies the live macOS PF firewall.
#
# Usage:
#   bash scripts/syntax-check.sh
# =============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

if [ ! -x /sbin/pfctl ]; then
    echo "ERROR: /sbin/pfctl not found. Run this on macOS." >&2
    exit 1
fi

PASS_COUNT=0
FAIL_COUNT=0

echo "Validating PF profile templates (parse-only: pfctl -nf)..."
echo

for conf in "${REPO_ROOT}"/profiles/*/pf.conf; do
    rel="${conf#"${REPO_ROOT}/"}"
    printf "  Checking %-48s ... " "$rel"
    if output=$(/sbin/pfctl -nf "$conf" 2>&1); then
        echo "OK"
        PASS_COUNT=$((PASS_COUNT + 1))
    else
        echo "FAILED"
        echo "$output" | sed 's/^/    /'
        FAIL_COUNT=$((FAIL_COUNT + 1))
    fi
done

echo
echo "Summary: ${PASS_COUNT} passed, ${FAIL_COUNT} failed."

if [ "$FAIL_COUNT" -ne 0 ]; then
    exit 1
fi
