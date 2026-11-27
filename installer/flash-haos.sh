#!/usr/bin/env bash
# Writes Home Assistant OS to a mini PC's internal disk. Run from an Ubuntu "Try Ubuntu" USB stick:
#   sudo bash flash-haos.sh
# ERASES the disk you choose. Secure Boot must be off and the BIOS in UEFI mode.
set -euo pipefail
die(){ echo "STOP: $*" >&2; exit 1; }
[ "$(id -u)" = 0 ] || die "run with sudo"
[ -d /sys/firmware/efi ] || die "not booted in UEFI mode"
grep -qE 'boot=casper' /proc/cmdline || die "boot from the Ubuntu USB stick and choose 'Try Ubuntu'"
command -v mokutil >/dev/null && mokutil --sb-state 2>/dev/null | grep -qi 'enabled' && die "turn Secure Boot off in the BIOS"
cd /tmp
echo "Finding the latest Home Assistant OS..."
fetch(){ if command -v curl >/dev/null; then curl -fL --retry 3 "$1" -o "$2"; elif command -v wget >/dev/null; then wget --tries=3 -O "$2" "$1"; else die "neither curl nor wget is available"; fi; }
fetch https://api.github.com/repos/home-assistant/operating-system/releases/latest rel.json
read -r URL SUM < <(python3 -I - <<'PY'
import json,re
for a in json.load(open('/tmp/rel.json'))['assets']:
    if re.fullmatch(r'haos_generic-x86-64-[0-9.]+\.img\.xz',a['name']):
        print(a['browser_download_url'],(a.get('digest') or '-').replace('sha256:',''));break
PY
) || true
[[ "${URL:-}" == https://github.com/home-assistant/operating-system/releases/download/* ]] || die "no x86-64 image found"
IMG=${URL##*/}
fetch "$URL" "$IMG"
if [ "$SUM" != "-" ]; then echo "$SUM  $IMG" | sha256sum -c - || die "checksum mismatch"; else echo "No checksum published: testing the file instead"; fi
xz -t "$IMG" || die "downloaded file is damaged"
mapfile -t DISKS < <(lsblk -dnbo NAME,TYPE,RM,TRAN | awk '$2=="disk" && $3==0 && $4!="usb" {print "/dev/"$1}' | grep -vE '/dev/(loop|zram|ram)')
[ ${#DISKS[@]} -gt 0 ] || die "no internal disk found"
echo; echo "Internal disks:"; for d in "${DISKS[@]}"; do lsblk -dno NAME,SIZE,MODEL "$d"; done
echo; read -rp "Type the full disk to ERASE (example ${DISKS[0]}): " T
printf '%s\n' "${DISKS[@]}" | grep -qxF -- "$T" || die "that is not one of the internal disks"
[ "$(lsblk -dnbo LOG-SEC "$T" | tr -d ' ')" = 512 ] || die "$T does not use 512-byte sectors; Home Assistant OS needs them"
[ -z "$(lsblk -nro MOUNTPOINTS "$T" | tr -d '[:space:]')" ] || die "$T is in use (unmount it, or run: sudo swapoff -a)"
read -rp "Everything on $T will be lost. Type ERASE to continue: " C
[ "$C" = ERASE ] || die "cancelled"
xzcat "$IMG" | dd of="$T" bs=4M conv=fsync status=progress
sync
echo "Done. Shut down, remove the USB stick, plug in Ethernet and power on."
echo "After a few minutes open http://homeassistant.local (if it does not load, add :8123)"
