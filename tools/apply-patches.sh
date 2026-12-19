#!/usr/bin/env bash
#
# Apply this device tree's platform patches (patches/<project>/*.patch) to a
# LineageOS 24.0 checkout. Run from the top of the Android tree, after
# vendor/lieppos/tools/lieppos-prepare.sh (tools/prepare-tree.sh does both):
#
#   device/oukitel/WP60/tools/apply-patches.sh
#
# The directory name is the project path with '/' written as '_'
# (hardware_interfaces -> hardware/interfaces). Idempotent: a patch that is
# already applied is skipped, one that applies cleanly is applied, anything
# else stops the script. Copied from the Ulefone Armor 29 tree.
# If LIEPPOS_PATCH_OVERRIDES is set and holds WP60/<project>/<same name>,
# that file is used instead.
#
set -euo pipefail

TOP=$(pwd)
PATCHES="$TOP/device/oukitel/WP60/patches"
[ -d "$PATCHES" ] || { echo "run from the Android tree top" >&2; exit 1; }

for dir in "$PATCHES"/*/; do
    project=$(basename "$dir" | tr _ /)
    [ -d "$TOP/$project" ] || { echo "patch target $project missing" >&2; exit 1; }
    for p in "$dir"*.patch; do
        [ -f "$p" ] || continue
        ov="${LIEPPOS_PATCH_OVERRIDES:-}/WP60/$(basename "$dir")/$(basename "$p")"
        if [ -n "${LIEPPOS_PATCH_OVERRIDES:-}" ] && [ -f "$ov" ]; then
            echo "patch    override $project: $(basename "$p")"
            p=$ov
        fi
        if git -C "$TOP/$project" apply --check -R "$p" 2>/dev/null; then
            echo "patch    applied  $project: $(basename "$p")"
        elif git -C "$TOP/$project" apply --check "$p" 2>/dev/null; then
            git -C "$TOP/$project" apply "$p"
            echo "patch    APPLIED  $project: $(basename "$p")"
        else
            echo "patch    CONFLICT $project: $(basename "$p")" >&2
            exit 1
        fi
    done
done
