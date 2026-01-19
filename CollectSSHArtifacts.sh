#!/bin/bash

# ==========================================
# Linux DFIR - SSH Artifact Collection
# Version : 1.0
# Author  : Subash J
# Purpose : Credential access & lateral movement
# ==========================================

set -o nounset
set -o pipefail

HOSTNAME=$(hostname)
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BASE_DIR="/var/tmp/dfir_collection"
OUT_DIR="${BASE_DIR}/ssh_${HOSTNAME}_${TIMESTAMP}"
LOG_FILE="${OUT_DIR}/execution.log"
SUMMARY_JSON="${OUT_DIR}/ssh_summary.json"
HASH_FILE="${OUT_DIR}/hashes.sha256"

mkdir -p "$OUT_DIR" 2>/dev/null

log() {
    echo "$(date -Iseconds) : $1" | tee -a "$LOG_FILE"
}

log "CollectSSHArtifacts.sh v1.0 started"

# ---------- Collect SSH directories ----------
log "Collecting .ssh directories"

FILE_COUNT=0

while IFS=: read -r user _ uid _ _ home _; do
    if [ "$uid" -ge 1000 ] && [ -d "$home/.ssh" ]; then
        DEST="${OUT_DIR}/${user}_ssh"
        mkdir -p "$DEST"
        cp -pr "$home/.ssh"/* "$DEST/" 2>/dev/null
        COUNT=$(find "$DEST" -type f | wc -l)
        FILE_COUNT=$((FILE_COUNT + COUNT))
        log "Collected $COUNT SSH files for user $user"
    fi
done < /etc/passwd

# ---------- JSON Summary ----------
cat <<EOF > "$SUMMARY_JSON"
{
  "artifact": "SSHArtifacts",
  "hostname": "$HOSTNAME",
  "collected_at": "$(date -Iseconds)",
  "tool_version": "1.0",
  "ssh_file_count": $FILE_COUNT
}
EOF

# ---------- Hashing ----------
log "Generating SHA256 hashes"
find "$OUT_DIR" -type f ! -name "hashes.sha256" -exec sha256sum {} \; > "$HASH_FILE"

log "CollectSSHArtifacts.sh completed"
echo "[+] Output Directory : $OUT_DIR"
echo "[+] Summary JSON     : $SUMMARY_JSON"
echo "[+] Hash File        : $HASH_FILE"
