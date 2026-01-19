#!/bin/bash

# ==========================================
# Linux DFIR - Log Collection & Triage
# Version : 1.0
# Author  : Subash J
# Purpose : Authentication & timeline evidence
# ==========================================

set -o nounset
set -o pipefail

HOSTNAME=$(hostname)
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BASE_DIR="/var/tmp/dfir_collection"
OUT_DIR="${BASE_DIR}/logs_${HOSTNAME}_${TIMESTAMP}"
LOG_FILE="${OUT_DIR}/execution.log"
SUMMARY_JSON="${OUT_DIR}/log_summary.json"
HASH_FILE="${OUT_DIR}/hashes.sha256"

mkdir -p "$OUT_DIR" 2>/dev/null

log() {
    echo "$(date -Iseconds) : $1" | tee -a "$LOG_FILE"
}

log "Logs.sh v1.0 started"

# ---------- Detect OS ----------
AUTH_LOG=""
SYS_LOG=""

if [ -f /var/log/auth.log ]; then
    AUTH_LOG="/var/log/auth.log"
    SYS_LOG="/var/log/syslog"
elif [ -f /var/log/secure ]; then
    AUTH_LOG="/var/log/secure"
    SYS_LOG="/var/log/messages"
fi

# ---------- Copy Raw Logs ----------
log "Copying raw log files"

[ -f "$AUTH_LOG" ] && cp -p "$AUTH_LOG" "${OUT_DIR}/auth.log"
[ -f "$SYS_LOG" ] && cp -p "$SYS_LOG" "${OUT_DIR}/system.log"

# ---------- Log Triage ----------
log "Extracting authentication events"

SSH_SUCCESS=$(grep -i "Accepted" "$AUTH_LOG" 2>/dev/null | wc -l)
SSH_FAILED=$(grep -i "Failed password" "$AUTH_LOG" 2>/dev/null | wc -l)
SUDO_USAGE=$(grep -i "sudo:" "$AUTH_LOG" 2>/dev/null | wc -l)

# ---------- JSON Summary ----------
cat <<EOF > "$SUMMARY_JSON"
{
  "artifact": "Logs",
  "hostname": "$HOSTNAME",
  "collected_at": "$(date -Iseconds)",
  "tool_version": "1.0",
  "summary": {
    "ssh_success_count": $SSH_SUCCESS,
    "ssh_failed_count": $SSH_FAILED,
    "sudo_usage_count": $SUDO_USAGE,
    "auth_log_path": "$AUTH_LOG",
    "system_log_path": "$SYS_LOG"
  }
}
EOF

# ---------- Hashing ----------
log "Generating SHA256 hashes"
find "$OUT_DIR" -type f ! -name "hashes.sha256" -exec sha256sum {} \; > "$HASH_FILE"

log "Logs.sh completed"
echo "[+] Output Directory : $OUT_DIR"
echo "[+] Summary JSON     : $SUMMARY_JSON"
echo "[+] Hash File        : $HASH_FILE"
