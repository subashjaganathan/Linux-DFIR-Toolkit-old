#!/bin/bash

# ==========================================
# Linux DFIR - Process Information Collection
# Version : 1.0
# Author  : Subash J
# Purpose : Execution & runtime analysis
# ==========================================

set -o nounset
set -o pipefail

# ---------- Variables ----------
HOSTNAME=$(hostname)
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BASE_DIR="/var/tmp/dfir_collection"
OUT_DIR="${BASE_DIR}/processinfo_${HOSTNAME}_${TIMESTAMP}"
LOG_FILE="${OUT_DIR}/execution.log"
SUMMARY_JSON="${OUT_DIR}/processinfo.json"
HASH_FILE="${OUT_DIR}/hashes.sha256"

mkdir -p "$OUT_DIR" 2>/dev/null

log() {
    echo "$(date -Iseconds) : $1" | tee -a "$LOG_FILE"
}

log "ProcessInfo.sh v1.0 started"

# ---------- Process Collection ----------
log "Collecting running process information"

ps -eo pid,ppid,user,lstart,%cpu,%mem,comm,args --no-headers |
while read -r PID PPID USER LSTART1 LSTART2 LSTART3 LSTART4 LSTART5 CPU MEM COMM ARGS; do

    EXE_PATH="unknown"
    [ -e "/proc/$PID/exe" ] && EXE_PATH=$(readlink -f /proc/$PID/exe 2>/dev/null)

    printf '{"pid":%s,"ppid":%s,"user":"%s","start_time":"%s %s %s %s %s","cpu":"%s","mem":"%s","exe":"%s","command":"%s"}\n' \
        "$PID" "$PPID" "$USER" \
        "$LSTART1" "$LSTART2" "$LSTART3" "$LSTART4" "$LSTART5" \
        "$CPU" "$MEM" "$EXE_PATH" \
        "$(echo "$COMM $ARGS" | sed 's/"/\\"/g')"

done | jq -s '.' > "$SUMMARY_JSON" 2>/dev/null

# ---------- Fallback if jq not present ----------
if [ ! -s "$SUMMARY_JSON" ]; then
    log "jq not found, writing raw process list"
    ps auxf > "${OUT_DIR}/processes_raw.txt"
fi

# ---------- Hashing ----------
log "Generating SHA256 hashes"
find "$OUT_DIR" -type f ! -name "hashes.sha256" -exec sha256sum {} \; > "$HASH_FILE"

log "ProcessInfo.sh completed"
echo "[+] Output Directory : $OUT_DIR"
echo "[+] Process JSON     : $SUMMARY_JSON"
echo "[+] Hash File        : $HASH_FILE"
