#!/usr/bin/env bash
set -euo pipefail
fail() { echo "FAIL: $*" >&2; exit 1; }

fstype=$(findmnt -nro FSTYPE --mountpoint /data) || fail "/data is not mounted"
[[ "$fstype" == xfs ]] || fail "/data is not XFS"
uuid=$(findmnt -nro UUID --mountpoint /data)
[[ -n "$uuid" ]] || fail "Missing filesystem UUID"
awk -v source="UUID=$uuid" '$2 == "/data" {count++; if ($1 == source && $3 == "xfs") match_uuid++} END {exit !(count == 1 && match_uuid == 1)}' /etc/fstab || fail "Expected one matching UUID entry for /data"
marker=/data/.storage-lab-boot-id
[[ -r "$marker" ]] || fail "Missing pre-reboot marker"
previous=$(cat "$marker")
[[ "$previous" =~ ^[[:xdigit:]]{8}(-[[:xdigit:]]{4}){3}-[[:xdigit:]]{12}$ ]] || fail "Invalid saved boot ID"
[[ "$previous" != "$(cat /proc/sys/kernel/random/boot_id)" ]] || fail "Reboot after writing the marker"
findmnt --mountpoint /data -o TARGET,SOURCE,FSTYPE,UUID
echo "PASS: XFS is mounted at /data with the configured UUID and the earlier boot marker is readable."
