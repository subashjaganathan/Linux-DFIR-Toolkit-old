#!/bin/bash

# ==========================================
# Linux DFIR - Autoruns Style Persistence Summary
# Version : 1.0
# Author  : Subash J
# Purpose : Unified persistence correlation
# ==========================================

set -o nounset
set -o pipefail

HOSTNAME=$(hostname)
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BASE_DIR="/var/tmp/dfir_collection"
OUT_FILE="${BASE_DIR}/linux_autoruns_${HOSTNAME}_${TIMESTAMP}.json"

mkdir -p "$BASE_DIR" 2>/dev/null

echo "[" > "$OUT_FILE"

add_entry() {
    echo "$1," >> "$OUT_FILE"
}

# ---------- Cron ----------
for f in /etc/crontab /etc/cron.*/*; do
    [ -f "$f" ] && add_entry "{\"source\":\"cron\",\"path\":\"$f\"}"
done

# ---------- User Crontabs ----------
while IFS=: read -r user _ uid _ _ home _; do
    if [ "$uid" -ge 1000 ]; then
        crontab -l -u "$user" &>/dev/null && \
        add_entry "{\"source\":\"user_cron\",\"user\":\"$user\"}"
    fi
done < /etc/passwd

# ---------- systemd services ----------
systemctl list-unit-files --type=service --state=enabled 2>/dev/null |
awk '{print $1}' | tail -n +2 |
while read -r svc; do
    add_entry "{\"source\":\"systemd_service\",\"name\":\"$svc\"}"
done

# ---------- systemd timers ----------
systemctl list-timers --all 2>/dev/null |
awk '{print $1}' | tail -n +2 |
while read -r timer; do
    add_entry "{\"source\":\"systemd_timer\",\"name\":\"$timer\"}"
done

# ---------- Boot & login scripts ----------
for f in /etc/rc.local /etc/profile /etc/bash.bashrc; do
    [ -f "$f" ] && add_entry "{\"source\":\"boot_login\",\"path\":\"$f\"}"
done

# ---------- User shell persistence ----------
while IFS=: read -r user _ uid _ _ home _; do
    if [ "$uid" -ge 1000 ] && [ -d "$home" ]; then
        for sf in .bashrc .profile .bash_profile; do
            [ -f "$home/$sf" ] && \
            add_entry "{\"source\":\"user_shell\",\"user\":\"$user\",\"file\":\"$sf\"}"
        done
    fi
done < /etc/passwd

# ---------- SSH persistence ----------
while IFS=: read -r user _ uid _ _ home _; do
    if [ "$uid" -ge 1000 ] && [ -f "$home/.ssh/authorized_keys" ]; then
        add_entry "{\"source\":\"ssh_keys\",\"user\":\"$user\"}"
    fi
done < /etc/passwd

# ---------- Cleanup JSON ----------
sed -i '$ s/,$//' "$OUT_FILE"
echo "]" >> "$OUT_FILE"

echo "[+] Linux Autoruns persistence summary created:"
echo "[+] $OUT_FILE"
