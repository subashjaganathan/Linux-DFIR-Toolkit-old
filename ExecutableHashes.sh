#!/bin/bash

# ==========================================
# Linux DFIR - Executable File Hashing
# Version : 1.0
# Author  : Subash J
# Purpose : Malware & unauthorized binary detection
# ==========================================

set -o nounset
set -o pipefail

HOSTNAME=$(hostname)
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BASE_DIR="/var/tmp/dfir_collection"
OUT_DIR="${BASE_DIR}/exechashes_${HOSTNAME}_${TIMESTAMP}"
LOG_FILE="${OUT_DIR}/execution.log"
SUMMARY_JSON="${OUT_DIR}/executable_hashes.json"
HASH_FILE="${OUT_DIR}/hashes.sha256"

mkdir -p "$OUT_DIR" 2>/dev/null

log() {
    echo "$(date -Iseconds) : $1" | tee -a "$LOG_FILE"
}

log "ExecutableHashes.sh v1.0 started"

# ---------- High-risk directories ----------
SEARCH_DIRS=(
    "/tmp"
    "/var/tmp"
    "/dev/shm"
    "/usr/local/bin"
    "/usr/local/sbin"
    "/home"
)

log "Hashing executables in high-risk directories"

RESULTS=()

for dir in "${SEARCH_DIRS[@]}"; do
    [ -d "$dir" ] || continue
    find "$dir" -type f -perm /111 2>/dev/null | while read -r file; do
        HASH=$(sha256sum "$file" 2>/dev/null | awk '{print $1}')
        [ -n "$HASH" ] && echo "{\"path\":\"$file\",\"sha256\":\"$HASH\"}"
    done
done | jq -s '.' > "$SUMMARY_JSON" 2>/dev/null

# ---------- Fallback if jq missing ----------
if [ ! -s "$SUMMARY_JSON" ]; then
    log "jq not found, writing raw hash list"
    for dir in "${SEARCH_DIRS[@]}"; do
        find "$dir" -type f -perm /111 -exec sha256sum {} \; 2>/dev/null
    done > "${OUT_DIR}/executable_hashes_raw.txt"
fi

# ---------- Hashing evidence ----------
log "Generating SHA256 hashes for evidence"
find "$OUT_DIR" -type f ! -name "hashes.sha256" -exec sha256sum {} \; > "$HASH_FILE"

log "ExecutableHashes.sh completed"
echo "[+] Output Directory : $OUT_DIR"
echo "[+] JSON Output      : $SUMMARY_JSON"
echo "[+] Hash File        : $HASH_FILE"
