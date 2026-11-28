#!/usr/bin/env bash
# Quick little progress bar for a Sedona TV build.
# live-build has no percentage, so we infer the phase from its log markers.
#
#   ./scripts/build-progress.sh            # one-shot, reads out/build.log
#   ./scripts/build-progress.sh --watch    # redraw until the ISO exists
#   ./scripts/build-progress.sh <logfile> [--watch]
#
# Runs fine in its own terminal window while the build goes in another.
set -euo pipefail
cd "$(dirname "$0")/.."

LOG="out/build.log"
WATCH=""
for a in "$@"; do
    case "$a" in
        --watch) WATCH="1" ;;
        *) LOG="$a" ;;
    esac
done

ESC=$'\033'; BLINK="${ESC}[5m"; RESET="${ESC}[0m"

pct_for() {
    local log="$1" pct=2 label="starting"
    [ -f "$log" ] || { echo "0|waiting for log ($log)"; return; }
    grep -q "Pulling from library/debian" "$log" 2>/dev/null && { pct=8;  label="pulling Debian base"; }
    grep -q "Installing live-build"        "$log" 2>/dev/null && { pct=12; label="installing live-build"; }
    grep -q ">> lb config"                 "$log" 2>/dev/null && { pct=18; label="configuring image"; }
    grep -q "P: Begin bootstrapping"       "$log" 2>/dev/null && { pct=28; label="bootstrapping Debian"; }
    grep -q "P: Begin installing packages" "$log" 2>/dev/null && { pct=48; label="installing packages"; }
    grep -q "update-initramfs: Generating" "$log" 2>/dev/null && { pct=66; label="building initramfs"; }
    grep -q "P: Begin building root filesystem image" "$log" 2>/dev/null && { pct=82; label="compressing filesystem (slow)"; }
    grep -qE "xorriso|P: Begin building bootloader|iso-hybrid" "$log" 2>/dev/null && { pct=93; label="packing ISO"; }
    ls out/sedona-tv-*.iso >/dev/null 2>&1 && { pct=100; label="done"; }
    echo "$pct|$label"
}

draw() {
    local pct="$1" label="$2" width=30
    local filled=$(( pct * width / 100 ))
    local solid="" dashes="" frontier="" i
    for ((i=0; i<filled-1; i++)); do solid+="#"; done
    if (( filled > 0 && pct < 100 )); then
        frontier="${BLINK}#${RESET}"              # leading edge blinks while working
    elif (( filled > 0 )); then
        solid+="#"
    fi
    for ((i=filled; i<width; i++)); do dashes+="-"; done
    printf "\r  SEDONA TV build  [%s%s%s] %3d%%  %-32s" "$solid" "$frontier" "$dashes" "$pct" "$label"
}

if [ -n "$WATCH" ]; then
    trap 'echo' EXIT
    while true; do
        IFS='|' read -r pct label < <(pct_for "$LOG")
        draw "$pct" "$label"
        [ "$pct" = "100" ] && { echo; echo "  -> $(ls out/sedona-tv-*.iso)"; break; }
        sleep 5
    done
else
    IFS='|' read -r pct label < <(pct_for "$LOG")
    draw "$pct" "$label"; echo
fi
