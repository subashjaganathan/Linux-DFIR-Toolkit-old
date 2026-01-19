#!/bin/bash

# ==========================================
# Linux DFIR - Hidden Files in Home Directories
# Version : 1.0
# Author  : Subash J
# Purpose : User-level stealth persistence detection
# ==========================================

set -o nounset
set -o pipefail

HOSTNAME=$(hostname)
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BASE_DIR="/var/tmp/dfir_collection"
OUT_DIR="${BASE_DIR}/hiddenfiles_${HOSTNAME}_${TIMESTAMP}"
LOG_FILE="${OUT_DIR}/execution.log"
SUMMARY_JSON="${OUT_DIR}/hiddenfiles.json"
HASH_FILE="${OUT_DIR}/hashes.sha256"

mkdir -p "$OUT_DIR" 2>/dev/null

log() {
    echo "$(date -Iseconds) : $1" | tee -a "$LOG_FILE"
}

log "HiddenFilesHome.sh v1.0 started"

# ---------- Common benign dotfiles to exclude ----------
EXCLUDES="\.bashrc|\.profile|\.bash_profile|\.bash_history|\.ssh|\.cache|\.config|\.local|\.gnupg"

RESULTS=()

log "Scanning user home directories for hidden files"

while IFS=: read -r user _ uid _ _ home _; do
    if [ "$uid" -ge 1000 ] && [ -d "$home" ]; then
        find "$home" -maxdepth 2 -name ".*" \
            ! -regex ".*/\($EXCLUDES\).*" 2>/dev/null |
        while read -r file; do
            STAT=$(stat -c '{"path":"%n","size":%s,"perm":"%A","mtime":"%y"}' "$file" 2>/dev/null)
            [ -n "$STAT" ] && echo "$STAT"
        done
    fi
done | jq -s '.' > "$SUMMARY_JSON" 2>/dev/null

# ---------- Fallback if jq missing ----------
if [ ! -s "$SUMMARY_JSON" ]; then
    log "jq not found, writing raw listing"
    find /home -name ".*" -ls > "${OUT_DIR}/hiddenfiles_raw.txt" 2>/dev/null
fi

# ---------- Hashing ----------
log "Generating SHA256 hashes"
find "$OUT_DIR" -type f ! -name "hashes.sha256" -exec sha256sum {} \; > "$HASH_FILE"

log "HiddenFilesHome.sh completed"
echo "[+] Output Directory : $OUT_DIR"
echo "[+] JSON Output      : $SUMMARY_JSON"
echo "[+] Hash File        : $HASH_FILE"
