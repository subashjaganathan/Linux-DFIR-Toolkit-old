#!/bin/bash

# ==========================================
# Linux DFIR - Log Tampering Detection
# Version : 1.0
# Author  : Subash J
# Purpose : Anti-forensics & defense evasion detection
# ==========================================

set -o nounset
set -o pipefail

HOSTNAME=$(hostname)
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BASE_DIR="/var/tmp/dfir_collection"
OUT_DIR="${BASE_DIR}/tainted_logs_${HOSTNAME}_${TIMESTAMP}"
LOG_FILE="${OUT_DIR}/execution.log"
SUMMARY_JSON="${OUT_DIR}/tainted_logs.json"
HASH_FILE="${OUT_DIR}/hashes.sha256"

mkdir -p "$OUT_DIR" 2>/dev/null

log() {
    echo "$(date -Iseconds) : $1" | tee -a "$LOG_FILE"
}

log "DetectTaintedLogs.sh v1.0 started"

# ---------- Critical log files ----------
LOG_FILES=(
    "/var/log/auth.log"
    "/var/log/secure"
    "/var/log/syslog"
    "/var/log/messages"
    "/var/log/wtmp"
    "/var/log/btmp"
    "/var/log/lastlog"
)

RESULTS=()

log "Checking integrity of critical log files"

for f in "${LOG_FILES[@]}"; do
    if [ -e "$f" ]; then
        STAT=$(stat -c '{"path":"%n","exists":true,"size":%s,"owner":"%U","perm":"%A","mtime":"%y"}' "$f" 2>/dev/null)
        echo "$STAT"
    else
        echo "{\"path\":\"$f\",\"exists\":false}"
    fi
done | jq -s '.' > "$SUMMARY_JSON" 2>/dev/null

# ---------- Fallback if jq missing ----------
if [ ! -s "$SUMMARY_JSON" ]; then
    log "jq not found, writing raw log status"
    for f in "${LOG_FILES[@]}"; do
        ls -l "$f" 2>/dev/null || echo "$f : missing"
    done > "${OUT_DIR}/tainted_logs_raw.txt"
fi

# ---------- Hashing ----------
log "Generating SHA256 hashes for evidence"
find "$OUT_DIR" -type f ! -name "hashes.sha256" -exec sha256sum {} \; > "$HASH_FILE"

log "DetectTaintedLogs.sh completed"
echo "[+] Output Directory : $OUT_DIR"
echo "[+] JSON Output      : $SUMMARY_JSON"
echo "[+] Hash File        : $HASH_FILE"
