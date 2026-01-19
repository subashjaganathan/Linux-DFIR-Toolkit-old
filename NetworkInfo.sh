#!/bin/bash

# ==========================================
# Linux DFIR - Network Information Collection
# Version : 1.0
# Author  : Subash J
# Purpose : C2 & network activity detection
# ==========================================

set -o nounset
set -o pipefail

HOSTNAME=$(hostname)
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BASE_DIR="/var/tmp/dfir_collection"
OUT_DIR="${BASE_DIR}/networkinfo_${HOSTNAME}_${TIMESTAMP}"
LOG_FILE="${OUT_DIR}/execution.log"
SUMMARY_JSON="${OUT_DIR}/networkinfo.json"
HASH_FILE="${OUT_DIR}/hashes.sha256"

mkdir -p "$OUT_DIR" 2>/dev/null

log() {
    echo "$(date -Iseconds) : $1" | tee -a "$LOG_FILE"
}

log "NetworkInfo.sh v1.0 started"

# ---------- Interfaces & IPs ----------
log "Collecting network interfaces and IP addresses"
ip addr show > "${OUT_DIR}/interfaces.txt" 2>/dev/null

# ---------- Routing Table ----------
log "Collecting routing table"
ip route show > "${OUT_DIR}/routes.txt" 2>/dev/null

# ---------- Network Connections ----------
log "Collecting active network connections"

if command -v ss >/dev/null 2>&1; then
    ss -tunap > "${OUT_DIR}/connections_raw.txt"
else
    netstat -tunap > "${OUT_DIR}/connections_raw.txt"
fi

# ---------- JSON Conversion (if jq available) ----------
if command -v jq >/dev/null 2>&1; then
    ss -tunap | tail -n +2 | awk '
    {
        split($6,pidinfo,",");
        gsub("pid=","",pidinfo[1]);
        printf "{\"state\":\"%s\",\"local\":\"%s\",\"remote\":\"%s\",\"process\":\"%s\",\"pid\":\"%s\"}\n",
               $1,$5,$6,$7,pidinfo[1]
    }' | jq -s '.' > "$SUMMARY_JSON"
else
    log "jq not found, JSON summary not generated"
fi

# ---------- Hashing ----------
log "Generating SHA256 hashes"
find "$OUT_DIR" -type f ! -name "hashes.sha256" -exec sha256sum {} \; > "$HASH_FILE"

log "NetworkInfo.sh completed"
echo "[+] Output Directory : $OUT_DIR"
echo "[+] Hash File        : $HASH_FILE"
