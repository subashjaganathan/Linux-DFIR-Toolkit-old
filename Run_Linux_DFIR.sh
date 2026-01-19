#!/bin/bash

# ==========================================
# Linux DFIR - One Click Incident Response Runner
# Version : 1.0
# Author  : Subash J
# Purpose : Automated DFIR collection
# ==========================================

set +e
set -o pipefail

# ---------- Root Check ----------
if [ "$EUID" -ne 0 ]; then
    echo "[!] Please run this script as root"
    exit 1
fi

HOSTNAME=$(hostname)
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BASE_DIR="/var/tmp/dfir_collection"
CASE_DIR="${BASE_DIR}/IR_RUN_${HOSTNAME}_${TIMESTAMP}"
LOG_FILE="${CASE_DIR}/ir_runner.log"

mkdir -p "$CASE_DIR"

log() {
    echo "$(date -Iseconds) : $1" | tee -a "$LOG_FILE"
}

log "=========================================="
log "Linux DFIR One-Click IR Runner Started"
log "Hostname : $HOSTNAME"
log "Case Dir : $CASE_DIR"
log "=========================================="

# ---------- Script Execution Function ----------
run_script() {
    SCRIPT_PATH="$1"
    SCRIPT_NAME=$(basename "$SCRIPT_PATH")

    if [ -x "$SCRIPT_PATH" ]; then
        log "[+] Running $SCRIPT_NAME"
        "$SCRIPT_PATH" >> "$LOG_FILE" 2>&1
        log "[✓] Completed $SCRIPT_NAME"
    else
        log "[!] Skipped $SCRIPT_NAME (not executable or missing)"
    fi
}

# ---------- Host ----------
run_script "./scripts/host/SystemInfo.sh"

# ---------- Execution ----------
run_script "./scripts/execution/ProcessInfo.sh"
run_script "./scripts/execution/NetworkInfo.sh"

# ---------- Persistence ----------
run_script "./scripts/persistence/Crontabs.sh"
run_script "./scripts/persistence/BootLoginScripts.sh"
run_script "./scripts/persistence/HiddenFilesHome.sh"
run_script "./scripts/persistence/LinuxAutorunsSummary.sh"

# ---------- Credentials ----------
run_script "./scripts/credentials/CollectSSHArtifacts.sh"

# ---------- Logs ----------
run_script "./scripts/logs/Logs.sh"
run_script "./scripts/logs/DetectTaintedLogs.sh"

# ---------- Malware ----------
run_script "./scripts/malware/ExecutableHashes.sh"
run_script "./scripts/malware/WebshellHashes.sh"

# ---------- Kernel ----------
run_script "./scripts/kernel/KernelModuleCheck.sh"
run_script "./scripts/kernel/PreserveUnsignedKernelModules.sh"

log "=========================================="
log "Linux DFIR IR Runner Completed"
log "Evidence stored under: $BASE_DIR"
log "=========================================="

echo
echo "[✓] DFIR collection completed successfully"
echo "[✓] Review logs: $LOG_FILE"
