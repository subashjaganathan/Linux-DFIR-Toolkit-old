#!/bin/bash

# ==========================================
# Linux DFIR - Boot & Login Persistence
# Version : 1.0
# Author  : Subash J
# Purpose : Startup & login persistence detection
# ==========================================

set -o nounset
set -o pipefail

HOSTNAME=$(hostname)
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BASE_DIR="/var/tmp/dfir_collection"
OUT_DIR="${BASE_DIR}/bootlogin_${HOSTNAME}_${TIMESTAMP}"
LOG_FILE="${OUT_DIR}/execution.log"
SUMMARY_JSON="${OUT_DIR}/bootlogin_summary.json"
HASH_FILE="${OUT_DIR}/hashes.sha256"

mkdir -p "$OUT_DIR" 2>/dev/null

log() {
    echo "$(date -Iseconds) : $1" | tee -a "$LOG_FILE"
}

log "BootLoginScripts.sh v1.0 started"

# ---------- System-wide startup scripts ----------
log "Collecting system startup and profile scripts"

SYSTEM_FILES=(
    "/etc/rc.local"
    "/etc/profile"
    "/etc/bash.bashrc"
)

for f in "${SYSTEM_FILES[@]}"; do
    [ -f "$f" ] && cp -p "$f" "$OUT_DIR/"
done

# ---------- User startup scripts ----------
log "Collecting user login scripts"

while IFS=: read -r user _ uid _ _ home _; do
    if [ "$uid" -ge 1000 ] && [ -d "$home" ]; then
        for uf in ".bashrc" ".bash_profile" ".profile"; do
            [ -f "$home/$uf" ] && cp -p "$home/$uf" "$OUT_DIR/${user}_${uf}"
        done
    fi
done < /etc/passwd

# ---------- JSON Summary ----------
FILE_COUNT=$(find "$OUT_DIR" -type f | wc -l)

cat <<EOF > "$SUMMARY_JSON"
{
  "artifact": "BootLoginPersistence",
  "hostname": "$HOSTNAME",
  "collected_at": "$(date -Iseconds)",
  "tool_version": "1.0",
  "files_collected": $FILE_COUNT
}
EOF

# ---------- Hashing ----------
log "Generating SHA256 hashes"
find "$OUT_DIR" -type f ! -name "hashes.sha256" -exec sha256sum {} \; > "$HASH_FILE"

log "BootLoginScripts.sh completed"
echo "[+] Output Directory : $OUT_DIR"
echo "[+] Summary JSON     : $SUMMARY_JSON"
echo "[+] Hash File        : $HASH_FILE"
