#!/usr/bin/env bash
#
# Prepare a synced LieppOS + Infinity X LineageOS 24.0 tree for a WP60 build.
# The WP60 counterpart of HenriVSL/lieppos-infx apply.sh, which hard-codes the
# Armor 29 device tree. Run from the Android tree top:
#
#   device/oukitel/WP60/tools/prepare-tree.sh <gapps|personal|semi|vanilla>
#
# LIEPPOS_INFX_DIR: a clone of HenriVSL/lieppos-infx (default
# ~/UlefoneArmor29LieppOS/lieppos-infx). Without it (plain LieppOS tree) only
# steps 1 and 2 run.
#
# 1. vendor/lieppos/tools/lieppos-prepare.sh <flavor>, with the Infinity X
#    versions of three LieppOS patches (lieppos-infx overrides/).
# 2. This device tree's patches (tools/apply-patches.sh).
# 3. lieppos-infx patches/<project>/ (*.patch and delete.list).
# Idempotent, like the scripts it runs.
#
set -euo pipefail
FLAVOR=${1:-}
case "$FLAVOR" in gapps|personal|semi|vanilla) ;; *)
    echo "usage: $0 <gapps|personal|semi|vanilla>" >&2; exit 2 ;;
esac
TOP=$(pwd)
[ -f "$TOP/vendor/lieppos/tools/lieppos-prepare.sh" ] || { echo "run from the Android tree top" >&2; exit 1; }
INFX=${LIEPPOS_INFX_DIR:-$HOME/UlefoneArmor29LieppOS/lieppos-infx}
if [ -d "$TOP/packages/apps/InfinitySuite" ]; then
    [ -x "$INFX/apply.sh" ] || { echo "Infinity X tree but no lieppos-infx at $INFX" >&2; exit 1; }
    export LIEPPOS_PATCH_OVERRIDES="$INFX/overrides"
else
    INFX=
fi

"$TOP/vendor/lieppos/tools/lieppos-prepare.sh" "$FLAVOR"
"$TOP/device/oukitel/WP60/tools/apply-patches.sh"

[ -n "$INFX" ] || { echo "WP60: plain LieppOS tree ready for $FLAVOR"; exit 0; }
for dir in "$INFX"/patches/*/; do
    project=$(basename "$dir" | tr _ /)
    [ -d "$TOP/$project" ] || { echo "patch target $project missing" >&2; exit 1; }
    if [ -f "$dir/delete.list" ]; then
        while read -r path; do
            [ -n "$path" ] || continue
            if [ -e "$TOP/$project/$path" ]; then
                rm -rf "${TOP:?}/$project/$path"; echo "delete   DONE     $project: $path"
            else
                echo "delete   done     $project: $path"
            fi
        done < "$dir/delete.list"
    fi
    for p in "$dir"*.patch; do
        [ -f "$p" ] || continue
        if git -C "$TOP/$project" apply --check -R "$p" 2>/dev/null; then
            echo "patch    applied  $project: $(basename "$p")"
        elif git -C "$TOP/$project" apply --check "$p" 2>/dev/null; then
            git -C "$TOP/$project" apply "$p"; echo "patch    APPLIED  $project: $(basename "$p")"
        else
            echo "patch    CONFLICT $project: $(basename "$p")" >&2; exit 1
        fi
    done
done
echo "WP60: LieppOS + Infinity X tree ready for $FLAVOR"
