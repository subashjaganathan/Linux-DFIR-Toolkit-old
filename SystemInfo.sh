#!/bin/bash

# ==========================================
# Linux DFIR - System Information Collection
# Version : 1.0
# Author  : Subash J
# Purpose : DFIR triage & host context
# ==========================================

set -o nounset
set -o pipefail

# ---------- Variables ----------
HOSTNAME=$(hostname)
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BASE_DIR="/var/tmp/dfir_collection"
OUT_DIR="${BASE_DIR}/systeminfo_${HOSTNAME}_${TIMESTAMP}"
LOG_FILE="${OUT_DIR}/execution.log"
SUMMARY_JSON="${OUT_DIR}/systeminfo_summary.json"
HASH_FILE="${OUT_DIR}/hashes.sha256"

# ---------- Create directory ----------
mkdir -p "$OUT_DIR" 2>/dev/null

# ---------- Logging ----------
log() {
    echo "$(date -Iseconds) : $1" | tee -a "$LOG_FILE"
}

log "SystemInfo.sh v1.0 started"
log "Hostname: $HOSTNAME"

# ---------- System Information ----------
log "Collecting OS and kernel information"

{
    echo "Hostname      : $HOSTNAME"
    echo "OS Release    :"
    cat /etc/os-release 2>/dev/null
    echo
    echo "Kernel Version:"
    uname -a
    echo
    echo "Uptime:"
    uptime
    echo
    echo "Architecture:"
    uname -m
} > "${OUT_DIR}/system_overview.txt"

# ---------- Kernel Modules ----------
log "Collecting loaded kernel modules"

cat /proc/modules 2>/dev/null > "${OUT_DIR}/kernel_modules.txt"

# ---------- dmesg ----------
log "Collecting dmesg output"

if dmesg >/dev/null 2>&1; then
    dmesg -T > "${OUT_DIR}/dmesg.txt"
else
    echo "dmesg access restricted" > "${OUT_DIR}/dmesg.txt"
fi

# ---------- Sudo Configuration ----------
log "Collecting sudo configuration"

{
    echo "===== /etc/sudoers ====="
    cat /etc/sudoers 2>/dev/null
    echo
    echo "===== /etc/sudoers.d ====="
    ls -l /etc/sudoers.d 2>/dev/null
    echo
    for f in /etc/sudoers.d/*; do
        [ -f "$f" ] && {
            echo "----- $f -----"
            cat "$f"
            echo
        }
    done
} > "${OUT_DIR}/sudo_configuration.txt"

# ---------- JSON Summary ----------
log "Creating JSON summary"

cat <<EOF > "$SUMMARY_JSON"
{
  "artifact": "SystemInfo",
  "hostname": "$HOSTNAME",
  "collected_at": "$(date -Iseconds)",
  "tool_version": "1.0",
  "data": {
    "kernel": "$(uname -r)",
    "architecture": "$(uname -m)",
    "uptime": "$(uptime -p 2>/dev/null)",
    "os_release": "$(grep PRETTY_NAME /etc/os-release 2>/dev/null | cut -d= -f2 | tr -d '"')"
  }
}
EOF

# ---------- Hashing ----------
log "Generating SHA256 hashes"

find "$OUT_DIR" -type f ! -name "hashes.sha256" -exec sha256sum {} \; > "$HASH_FILE"

# ---------- Completion ----------
log "SystemInfo.sh completed successfully"
echo "[+] Output Directory : $OUT_DIR"
echo "[+] Summary JSON     : $SUMMARY_JSON"
echo "[+] Hash File        : $HASH_FILE"
