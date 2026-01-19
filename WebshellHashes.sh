#!/bin/bash

# ==========================================
# Linux DFIR - Potential Webshell Hashing
# Version : 1.0
# Author  : Subash J
# Purpose : Web server compromise detection
# ==========================================

set -o nounset
set -o pipefail

HOSTNAME=$(hostname)
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BASE_DIR="/var/tmp/dfir_collection"
OUT_DIR="${BASE_DIR}/webshells_${HOSTNAME}_${TIMESTAMP}"
LOG_FILE="${OUT_DIR}/execution.log"
SUMMARY_JSON="${OUT_DIR}/webshells.json"
HASH_FILE="${OUT_DIR}/hashes.sha256"

mkdir -p "$OUT_DIR" 2>/dev/null

log() {
    echo "$(date -Iseconds) : $1" | tee -a "$LOG_FILE"
}

log "WebshellHashes.sh v1.0 started"

# ---------- Common web root directories ----------
WEB_ROOTS=(
    "/var/www"
    "/usr/share/nginx/html"
    "/srv/www"
)

# ---------- Webshell extensions ----------
EXTENSIONS="php|jsp|jspx|asp|aspx|pl|py|cgi|sh"

log "Scanning web roots for potential webshells"

find "${WEB_ROOTS[@]}" -type f 2>/dev/null | grep -Ei "\.($EXTENSIONS)$" |
while read -r file; do
    HASH=$(sha256sum "$file" 2>/dev/null | awk '{print $1}')
    STAT=$(stat -c '{"path":"%n","owner":"%U","size":%s,"mtime":"%y","sha256":"'"$HASH"'"}' "$file" 2>/dev/null)
    [ -n "$STAT" ] && echo "$STAT"
done | jq -s '.' > "$SUMMARY_JSON" 2>/dev/null

# ---------- Fallback if jq missing ----------
if [ ! -s "$SUMMARY_JSON" ]; then
    log "jq not found, writing raw webshell hash list"
    find "${WEB_ROOTS[@]}" -type f 2>/dev/null | grep -Ei "\.($EXTENSIONS)$" |
    xargs -I{} sha256sum {} > "${OUT_DIR}/webshells_raw.txt"
fi

# ---------- Hashing evidence ----------
log "Generating SHA256 hashes for evidence"
find "$OUT_DIR" -type f ! -name "hashes.sha256" -exec sha256sum {} \; > "$HASH_FILE"

log "WebshellHashes.sh completed"
echo "[+] Output Directory : $OUT_DIR"
echo "[+] JSON Output      : $SUMMARY_JSON"
echo "[+] Hash File        : $HASH_FILE"
