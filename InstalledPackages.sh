#!/bin/bash

# ==========================================
# Linux DFIR - Installed Packages Collection
# Version : 1.0
# Author  : Subash J
# Purpose : Initial access & LOLBins detection
# ==========================================

set -o nounset
set -o pipefail

HOSTNAME=$(hostname)
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BASE_DIR="/var/tmp/dfir_collection"
OUT_DIR="${BASE_DIR}/packages_${HOSTNAME}_${TIMESTAMP}"
LOG_FILE="${OUT_DIR}/execution.log"
SUMMARY_JSON="${OUT_DIR}/packages_summary.json"
HASH_FILE="${OUT_DIR}/hashes.sha256"

mkdir -p "$OUT_DIR" 2>/dev/null

log() {
    echo "$(date -Iseconds) : $1" | tee -a "$LOG_FILE"
}

log "InstalledPackages.sh v1.0 started"

# ---------- Detect Package Manager ----------
PKG_MANAGER="unknown"

if command -v dpkg >/dev/null 2>&1; then
    PKG_MANAGER="dpkg"
elif command -v rpm >/dev/null 2>&1; then
    PKG_MANAGER="rpm"
fi

log "Detected package manager: $PKG_MANAGER"

# ---------- Collect Packages ----------
if [ "$PKG_MANAGER" = "dpkg" ]; then
    dpkg -l > "${OUT_DIR}/packages_dpkg.txt"
elif [ "$PKG_MANAGER" = "rpm" ]; then
    rpm -qa > "${OUT_DIR}/packages_rpm.txt"
else
    echo "No supported package manager found" > "${OUT_DIR}/packages_unknown.txt"
fi

# ---------- JSON Summary ----------
PKG_COUNT=$(find "$OUT_DIR" -type f -name "packages_*" -exec wc -l {} + | awk '{s+=$1} END {print s}')

cat <<EOF > "$SUMMARY_JSON"
{
  "artifact": "InstalledPackages",
  "hostname": "$HOSTNAME",
  "collected_at": "$(date -Iseconds)",
  "tool_version": "1.0",
  "package_manager": "$PKG_MANAGER",
  "package_count": $PKG_COUNT
}
EOF

# ---------- Hashing ----------
log "Generating SHA256 hashes"
find "$OUT_DIR" -type f ! -name "hashes.sha256" -exec sha256sum {} \; > "$HASH_FILE"

log "InstalledPackages.sh completed"
echo "[+] Output Directory : $OUT_DIR"
echo "[+] Summary JSON     : $SUMMARY_JSON"
echo "[+] Hash File        : $HASH_FILE"
