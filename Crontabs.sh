#!/bin/bash

# ==========================================
# Linux DFIR - Cron Persistence Collection
# Version : 1.0
# Author  : Subash J
# Purpose : Persistence detection
# ==========================================

set -o nounset
set -o pipefail

HOSTNAME=$(hostname)
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BASE_DIR="/var/tmp/dfir_collection"
OUT_DIR="${BASE_DIR}/cron_${HOSTNAME}_${TIMESTAMP}"
LOG_FILE="${OUT_DIR}/execution.log"
SUMMARY_JSON="${OUT_DIR}/cron_summary.json"
HASH_FILE="${OUT_DIR}/hashes.sha256"

mkdir -p "$OUT_DIR" 2>/dev/null

log() {
    echo "$(date -Iseconds) : $1" | tee -a "$LOG_FILE"
}

log "Crontabs.sh v1.0 started"

# ---------- System Crontab ----------
log "Collecting system crontab"
[ -f /etc/crontab ] && cp -p /etc/crontab "${OUT_DIR}/etc_crontab.txt"

# ---------- /etc/cron.* ----------
log "Collecting /etc/cron.* directories"

for d in /etc/cron.hourly /etc/cron.daily /etc/cron.weekly /etc/cron.monthly /etc/cron.d; do
    [ -d "$d" ] && cp -pr "$d" "${OUT_DIR}/"
done

# ---------- User Crontabs ----------
log "Collecting user crontabs"

while IFS=: read -r user _ uid _ _ home _; do
    if [ "$uid" -ge 1000 ] && [ -d "$home" ]; then
        crontab -l -u "$user" > "${OUT_DIR}/crontab_${user}.txt" 2>/dev/null
    fi
done < /etc/passwd

# ---------- JSON Summary ----------
CRON_COUNT=$(find "$OUT_DIR" -type f | wc -l)

cat <<EOF > "$SUMMARY_JSON"
{
  "artifact": "CronPersistence",
  "hostname": "$HOSTNAME",
  "collected_at": "$(date -Iseconds)",
  "tool_version": "1.0",
  "files_collected": $CRON_COUNT
}
EOF

# ---------- Hashing ----------
log "Generating SHA256 hashes"
find "$OUT_DIR" -type f ! -name "hashes.sha256" -exec sha256sum {} \; > "$HASH_FILE"

log "Crontabs.sh completed"
echo "[+] Output Directory : $OUT_DIR"
echo "[+] Summary JSON     : $SUMMARY_JSON"
echo "[+] Hash File        : $HASH_FILE"
