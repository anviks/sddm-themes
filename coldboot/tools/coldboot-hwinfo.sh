#!/bin/sh
# Collect the facts the Cold Boot login screen puts on its POST screen.
#
# Writes a small JSON file (default /run/coldboot/hwinfo.json) that the greeter
# reads at startup. Run it once at boot, before the display manager; on NixOS
# the flow module wires up coldboot-hwinfo.service to do exactly that.
#
# Everything is best effort: any probe that fails is left out, and the theme
# falls back to what the greeter itself can see.
#
# Needs: jq. Uses, if present: lscpu, lsblk, lspci, findmnt.

set -eu

# Sizes and dates come out of the tools below; keep them in one language.
export LC_ALL=C

out=${1:-/run/coldboot/hwinfo.json}
dir=$(dirname "$out")
mkdir -p "$dir"

have() { command -v "$1" >/dev/null 2>&1; }
first() { head -n1; }
trim() { sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'; }

if ! have jq; then
    echo "coldboot-hwinfo: jq is required" >&2
    exit 1
fi

# --- the system it is ------------------------------------------------------
brand=""
host=$(cat /proc/sys/kernel/hostname 2>/dev/null || echo localhost)
kernel=$(uname -r)
arch=$(uname -m)

os=""
osver=""
if [ -r /etc/os-release ]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    os=${PRETTY_NAME:-${NAME:-}}
    osver=${VERSION_ID:-}
    brand=${NAME:-}
fi

# --- board and firmware ----------------------------------------------------
dmi() { [ -r "/sys/class/dmi/id/$1" ] && cat "/sys/class/dmi/id/$1" 2>/dev/null || true; }
board=$(printf '%s %s' "$(dmi board_vendor)" "$(dmi board_name)" | trim)
[ -n "$(printf '%s' "$board" | tr -d ' ')" ] || board=$(printf '%s %s' "$(dmi sys_vendor)" "$(dmi product_name)" | trim)

bios_vendor=$(dmi bios_vendor)
bios_version=$(dmi bios_version)
bios_date=$(dmi bios_date)
if [ -d /sys/firmware/efi ]; then kind="UEFI"; else kind="Legacy BIOS"; fi
firmware=$(printf '%s %s %s %s' "$kind" "$bios_vendor" "$bios_version" "$bios_date" | trim)

# --- processor -------------------------------------------------------------
cpu=$(grep -m1 '^model name' /proc/cpuinfo 2>/dev/null | cut -d: -f2- | trim || true)
[ -n "$cpu" ] || cpu=$(grep -m1 '^Model' /proc/cpuinfo 2>/dev/null | cut -d: -f2- | trim || true)
threads=$(grep -c '^processor' /proc/cpuinfo 2>/dev/null || echo 0)
cores=$threads
if have lscpu; then
    c=$(lscpu -p=CORE 2>/dev/null | grep -vc '^#' || true)
    [ -n "$c" ] && [ "$c" -gt 0 ] 2>/dev/null && cores=$(lscpu -p=CORE 2>/dev/null | grep -v '^#' | sort -u | wc -l)
fi

mhz=0
if [ -r /sys/devices/system/cpu/cpu0/cpufreq/cpuinfo_max_freq ]; then
    mhz=$(( $(cat /sys/devices/system/cpu/cpu0/cpufreq/cpuinfo_max_freq) / 1000 ))
else
    mhz=$(grep -m1 '^cpu MHz' /proc/cpuinfo 2>/dev/null | cut -d: -f2- | trim | cut -d. -f1 || echo 0)
fi
[ -n "$mhz" ] || mhz=0

# --- memory ----------------------------------------------------------------
memkb=$(awk '/^MemTotal:/ {print $2; exit}' /proc/meminfo 2>/dev/null || echo 0)
swapmb=$(awk '/^SwapTotal:/ {print int($2/1024); exit}' /proc/meminfo 2>/dev/null || echo 0)

# --- disks -----------------------------------------------------------------
disks='[]'
if have lsblk; then
    disks=$(lsblk -J -d -o NAME,MODEL,SIZE,TYPE 2>/dev/null |
        jq -c '[.blockdevices[]? | select(.type == "disk")
                | {name: .name,
                   model: ((.model // "") | if . == "" then "unknown device" else . end),
                   size: (.size // "")}]' 2>/dev/null || echo '[]')
fi

# --- display adapters ------------------------------------------------------
gpus='[]'
if have lspci; then
    gpus=$(lspci -mm 2>/dev/null |
        awk -F'"' '$2 ~ /VGA compatible controller|3D controller|Display controller/ {print $4 " " $6}' |
        sed -e 's/Advanced Micro Devices, Inc\. \[AMD\/ATI\]/AMD/' \
            -e 's/NVIDIA Corporation/NVIDIA/' \
            -e 's/Intel Corporation/Intel/' \
            -e 's/  */ /g' |
        jq -R -s -c 'split("\n") | map(select(length > 0))' 2>/dev/null || echo '[]')
fi

# --- network ---------------------------------------------------------------
nics='[]'
if [ -d /sys/class/net ]; then
    nics=$(for n in /sys/class/net/*; do
        name=$(basename "$n")
        [ "$name" = "lo" ] && continue
        [ -e "$n/device" ] || continue
        state=$(cat "$n/operstate" 2>/dev/null || echo unknown)
        if [ -d "$n/wireless" ] || [ -d "$n/phy80211" ]; then
            speed="802.11"
        else
            speed=$(cat "$n/speed" 2>/dev/null || echo "")
            case "$speed" in
                ''|-*|*[!0-9]*) speed="no link" ;;
                *) speed="${speed}Mb/s" ;;
            esac
        fi
        printf '%s\t%s\t%s\n' "$name" "$speed" "$state"
    done | jq -R -s -c 'split("\n") | map(select(length > 0) | split("\t")
            | {name: .[0], speed: .[1], state: .[2]})' 2>/dev/null || echo '[]')
fi

# --- odds and ends ---------------------------------------------------------
usb=""
if [ -d /sys/bus/usb/devices ]; then
    ctrl=$(find /sys/bus/usb/devices -maxdepth 1 -name 'usb*' 2>/dev/null | wc -l)
    devs=$(find /sys/bus/usb/devices -maxdepth 1 -name '*-*' 2>/dev/null | wc -l)
    usb="$ctrl controllers, $devs devices"
fi

root=""
if have findmnt; then
    src=$(findmnt -n -o SOURCE / 2>/dev/null | first || true)
    fstype=$(findmnt -n -o FSTYPE / 2>/dev/null | first || true)
    # A LUKS mapper name is mostly UUID: keep enough to recognise it, not all 36.
    case "$src" in
        /dev/mapper/luks-*) src="$(printf '%s' "$src" | cut -c1-26).." ;;
    esac
    [ -n "$src" ] && root="$src ($fstype)"
fi

generation=""
if [ -L /nix/var/nix/profiles/system ]; then
    generation=$(readlink /nix/var/nix/profiles/system | sed -e 's/.*system-//' -e 's/-link//')
fi

bootorder="DISK / USB / NETWORK"
firstdisk=$(printf '%s' "$disks" | jq -r '.[0].name // ""' 2>/dev/null || echo "")
[ -n "$firstdisk" ] && bootorder=$(printf '%s / USB / NETWORK' "$firstdisk" | tr '[:lower:]' '[:upper:]')

# --- write it out ----------------------------------------------------------
tmp="$out.tmp.$$"
jq -n \
    --arg host "$host" \
    --arg brand "$brand" \
    --arg os "$os" \
    --arg biosVersion "$osver" \
    --arg kernel "$kernel" \
    --arg arch "$arch" \
    --arg board "$board" \
    --arg firmware "$firmware" \
    --arg cpu "$cpu" \
    --argjson cores "${cores:-0}" \
    --argjson threads "${threads:-0}" \
    --argjson mhz "${mhz:-0}" \
    --argjson memKb "${memkb:-0}" \
    --argjson swapMb "${swapmb:-0}" \
    --argjson disks "$disks" \
    --argjson gpus "$gpus" \
    --argjson nics "$nics" \
    --arg usb "$usb" \
    --arg root "$root" \
    --arg generation "$generation" \
    --arg bootOrder "$bootorder" \
    '$ARGS.named' > "$tmp"

chmod 0444 "$tmp"
mv -f "$tmp" "$out"

# The same facts again, as a QML object. Qt 6 refuses to read a local file over
# XMLHttpRequest unless QML_XHR_ALLOW_FILE_READ is set in the greeter's
# environment, but it will always load a component from a file, so this is the
# shape the theme reaches for first.
qml="${out%.json}.qml"
tmpq="$qml.tmp.$$"
{
    printf 'import QtQml\n'
    printf 'QtObject { property var data: ('
    cat "$out"
    printf ') }\n'
} > "$tmpq"
chmod 0444 "$tmpq"
mv -f "$tmpq" "$qml"
