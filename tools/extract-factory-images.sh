#!/usr/bin/env bash
#
# Extract the stock payload this tree builds against from the official Oukitel
# stock pack OUKITEL_WP60_EEA_V14_202611061846-003.zip into
# vendor/oukitel/WP60/factory/ (gitignored). Run from the Android tree top:
#
#   device/oukitel/WP60/tools/extract-factory-images.sh <V14 zip> [host tools dir]
#
# Host tools: simg2img and lpdump. Default: out/host/linux-x86/bin, then PATH.
# Writes vendor.img, vendor_dlkm.img, odm_dlkm.img (raw ext4, slot a of the stock
# super), kernel (gzip Image), dtb/, dtbo.img and vintf/ (the stock vendor
# manifest, a build input for the VINTF check), then checks everything against
# tools/factory-images.sha256.
#
set -euo pipefail
ZIP=$(readlink -f "$1")
TOP=$(pwd)
HERE="$TOP/device/oukitel/WP60"
[ -d "$HERE" ] || { echo "run from the Android tree top" >&2; exit 1; }
HB=${2:-$TOP/out/host/linux-x86/bin}
tool() { if [ -x "$HB/$1" ]; then echo "$HB/$1"; else command -v "$1"; fi; }
SIMG2IMG=$(tool simg2img); LPDUMP=$(tool lpdump); UNPACK=$(tool unpack_bootimg)
[ -n "$SIMG2IMG" ] && [ -n "$LPDUMP" ] && [ -n "$UNPACK" ] || { echo "need simg2img, lpdump, unpack_bootimg" >&2; exit 1; }
[ -d "$HB/../lib64" ] && export LD_LIBRARY_PATH="$HB/../lib64:$HB/lib64:${LD_LIBRARY_PATH:-}"

OUT="$TOP/vendor/oukitel/WP60/factory"
# Temporary files go under out/: the raw super is 12 GiB (sparse), too big for a tmpfs /tmp.
mkdir -p "$TOP/out"
T=$(mktemp -d -p "$TOP/out" wp60-factory.XXXX)
trap 'rm -rf "$T"' EXIT
mkdir -p "$OUT/dtb" "$OUT/vintf"

unzip -q -o "$ZIP" super.img boot.img vendor_boot.img dtbo.img -d "$T"
"$SIMG2IMG" "$T/super.img" "$T/super.raw"; rm "$T/super.img"
# lpdump layout lines: "super: <start> .. <end>: <name> (<sectors> sectors)"
"$LPDUMP" "$T/super.raw" 2>/dev/null | sed -n '/^Super partition layout/,/^Block device table/p' |
  awk '/^super: /{gsub(/\(/,"",$6); print $5, $2, $6}' |
while read -r name start sectors; do
  case "$name" in vendor_a|vendor_dlkm_a|odm_dlkm_a) ;; *) continue ;; esac
  dd if="$T/super.raw" of="$OUT/${name%_a}.img" bs=4M iflag=skip_bytes,count_bytes \
     skip=$((start * 512)) count=$((sectors * 512)) status=none
  echo "extracted ${name%_a}.img"
done
rm "$T/super.raw"

"$UNPACK" --boot_img "$T/boot.img" --out "$T/boot" >/dev/null
cp "$T/boot/kernel" "$OUT/kernel"
"$UNPACK" --boot_img "$T/vendor_boot.img" --out "$T/vboot" >/dev/null
cp "$T/vboot/dtb" "$OUT/dtb/mt6855.dtb"
cp "$T/dtbo.img" "$OUT/dtbo.img"

# Stock vendor VINTF manifest, read out of the vendor image without mounting it.
DEBUGFS=$(tool debugfs_static || tool debugfs) || true
if [ -n "${DEBUGFS:-}" ]; then
  "$DEBUGFS" -R "dump /etc/vintf/manifest.xml $OUT/vintf/manifest.xml" "$OUT/vendor.img" >/dev/null 2>&1
else
  echo "warning: no debugfs; copy /etc/vintf/manifest.xml from vendor.img to $OUT/vintf/ yourself" >&2
fi

cd "$OUT" && sha256sum -c --quiet "$HERE/tools/factory-images.sha256" && echo "factory payload OK (stock V14)"
