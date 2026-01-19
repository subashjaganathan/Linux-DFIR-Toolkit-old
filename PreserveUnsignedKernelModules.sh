#!/bin/bash

# ==========================================
# Linux DFIR - Unsigned Kernel Module Preservation
# Version : 1.0
# Author  : Subash J
# Purpose : Evidence preservation & handover
# ==========================================

set -o nounset
set -o pipefail

HOSTNAME=$(hostname)
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
KERNEL_VER=$(uname -r)
BASE_DIR="/var/tmp/dfir_collection"
WORK_DIR="${BASE_DIR}/kernel_evidence_${HOSTNAME}_${TIMESTAMP}"
LOG_FILE="${WORK_DIR}/execution.log"
MANIFEST_JSON="${WORK_DIR}/evidence_manifest.json"
HASH_FILE="${WORK_DIR}/hashes.sha256"
ARCHIVE="${WORK_DIR}.tar.gz"

MODULE_DIR="/lib/modules/${KERNEL_VER}"

mkdir -p "$WORK_DIR" 2>/dev/null

log() {
    echo "$(date -Iseconds) : $1" | tee -a "$LOG_FILE"
}

log "PreserveUnsignedKernelModules.sh v1.0 started"
log "Kernel version: $KERNEL_VER"

# ---------- Identify unsigned modules ----------
log "Identifying unsigned kernel modules"

MODULE_COUNT=0
echo "[" > "$MANIFEST_JSON"

find "$MODULE_DIR" -type f -name "*.ko*" 2>/dev/null |
while read -r module; do
    SIGNED="unknown"
    if command -v modinfo >/dev/null 2>&1; then
        modinfo "$module" | grep -qi "signature" && SIGNED="yes" || SIGNED="no"
    fi

    if [ "$SIGNED" = "no" ]; then
        DEST="${WORK_DIR}/$(basename "$module")"
        cp -p "$module" "$DEST" 2>/dev/null

        STAT=$(stat -c '{"original_path":"%n","size":%s,"owner":"%U","perm":"%A","mtime":"%y"}' "$module")
        echo "$STAT," >> "$MANIFEST_JSON"
        MODULE_COUNT=$((MODULE_COUNT + 1))
        log "Preserved unsigned module: $module"
    fi
done

# ---------- Finalize JSON ----------
sed -i '$ s/,$//' "$MANIFEST_JSON"
echo "]" >> "$MANIFEST_JSON"

log "Total unsigned modules preserved: $MODULE_COUNT"

# ---------- Hashing ----------
log "Generating SHA256 hashes"
find "$WORK_DIR" -type f ! -name "hashes.sha256" -exec sha256sum {} \; > "$HASH_FILE"

# ---------- Compress Evidence ----------
log "Creating compressed evidence archive"
tar -czpf "$ARCHIVE" -C "$BASE_DIR" "$(basename "$WORK_DIR")"

log "Evidence archive created: $ARCHIVE"
echo "[+] Evidence Archive : $ARCHIVE"
