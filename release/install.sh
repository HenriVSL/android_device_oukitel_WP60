#!/bin/bash
# Install or update LineageOS + Infinity X (unofficial) on the Oukitel WP60. Phone in the bootloader, USB cable in.
#   ./install.sh           first install: ERASES everything on the phone
#   ./install.sh update    update of the same version (gapps or vanilla), keeps data
cd "$(dirname "$0")" || exit 1
MODE=${1:-install}; F=(fastboot)
stop() { echo; echo "STOP: $*"; exit 1; }
case $MODE in install|update) ;; *) stop "use: ./install.sh [update]" ;; esac
command -v fastboot >/dev/null || stop "fastboot not found. Install Android platform tools."

echo "Checking the files (takes a moment)..."
if command -v sha256sum >/dev/null; then sha256sum -c SHA256SUMS; else shasum -a 256 -c SHA256SUMS; fi ||
    stop "a file is damaged or missing. Unpack or download again."

n=$(fastboot devices | grep -c .)
[ "$n" -ge 1 ] || stop "no phone in the bootloader. Run: adb reboot bootloader"
[ "$n" -eq 1 ] || stop "more than one phone connected. Leave only the WP60 connected."
var() { "${F[@]}" getvar "$1" 2>&1 | sed -n "s/^$1: *//p" | head -1 | tr -d '\r'; }
[ "$(var product)" = g3355vmq_v1_gj_yj_s168_qd_v ] || stop "this is not an Oukitel WP60."
[ "$(var is-userspace)" != yes ] || stop "wrong mode (fastbootd). Run: fastboot reboot bootloader"
[ "$(var unlocked)" = yes ] || stop "the bootloader is locked. See INSTALL.md, step 1."
[ "$(var current-slot)" = a ] || stop "the phone runs from slot B. Only slot A has been tried."
echo "Phone OK."

if [ "$MODE" = install ]; then
    echo; echo "This ERASES EVERYTHING on the phone."
    read -r -p "Type ERASE to go on: " a; [ "$a" = ERASE ] || stop "nothing was changed."
fi
run() { echo "+ fastboot $*"; "${F[@]}" "$@" || stop "'fastboot $*' failed. Don't restart the phone; run this script again."; }
for p in vbmeta vbmeta_system vbmeta_vendor; do run flash ${p}_a $p.img; done
run flash super super.img
if [ "$MODE" = install ]; then run erase userdata; run erase metadata; fi
run reboot
echo; echo "Done. The first start takes longer than usual."
