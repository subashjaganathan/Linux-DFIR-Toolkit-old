#!/bin/bash

# ==========================================
# Linux DFIR - Kernel Module Integrity Check
# Version : 1.0
# Author  : Subash J
# Purpose : Kernel-level compromise detection
# ==========================================

set -o nounset
set -o pipefail

HOSTNAME=$(hostname)
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
KERNEL_VER=$(uname -r)
BASE_DIR="/var/tmp/dfir_collection"
OUT_DIR="${BASE_DIR}/kernelmodules_${HOSTNAME}_${TIMESTAMP}"
LOG_FILE="${OUT_DIR}/execution.log"
SUMMARY_JSON="${OUT_DIR}/kernel_modules.json"
HASH_FILE="${OUT_DIR}/hashes.sha256"

MODULE_DIR="/lib/modules/${KERNEL_VER}"

mkdir -p "$OUT_DIR" 2>/dev/null

log() {
    echo "$(date -Iseconds) : $1" | tee -a "$LOG_FILE"
}

log "KernelModuleCheck.sh v1.0 started"
log "Kernel version: $KERNEL_VER"

# ---------- Loaded Modules ----------
log "Collecting loaded kernel modules"
lsmod | awk '{print $1}' | tail -n +2 > "${OUT_DIR}/loaded_modules.txt"

# ---------- Disk Modules ----------
log "Scanning kernel module directory"

find "$MODULE_DIR" -type f -name "*.ko*" 2>/dev/null |
while read -r module; do
    SIGNED="unknown"
    if command -v modinfo >/dev/null 2>&1; then
        modinfo "$module" | grep -qi "signature" && SIGNED="yes" || SIGNED="no"
    fi

    STAT=$(stat -c '{"path":"%n","size":%s,"owner":"%U","perm":"%A","mtime":"%y","signed":"'"$SIGNED"'"}' "$module" 2>/dev/null)
    [ -n "$STAT" ] && echo "$STAT"
done | jq -s '.' > "$SUMMARY_JSON" 2>/dev/null

# ---------- Fallback ----------
if [ ! -s "$SUMMARY_JSON" ]; then
    log "jq not found, writing raw module listing"
    find "$MODULE_DIR" -type f -name "*.ko*" -ls > "${OUT_DIR}/kernel_modules_raw.txt"
fi

# ---------- Hashing ----------
log "Generating SHA256 hashes for evidence"
find "$OUT_DIR" -type f ! -name "hashes.sha256" -exec sha256sum {} \; > "$HASH_FILE"

log "KernelModuleCheck.sh completed"
echo "[+] Output Directory : $OUT_DIR"
echo "[+] JSON Output      : $SUMMARY_JSON"
echo "[+] Hash File        : $HASH_FILE"
