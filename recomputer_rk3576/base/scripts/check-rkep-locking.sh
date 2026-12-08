#!/bin/sh
#
# The RK1820 runtime needs Rockchip's dev_lock_mutex fix for pcie-rkep (the
# vendor 6.1 tree lacked it and carried it as a patch; 6.12 has it). This
# asserts the pinned kernel still has it, so a kernel bump to a tree without
# it fails here rather than as a silent race on a board with an RK1820.
#
# Usage: scripts/check-rkep-locking.sh [pcie-rkep.c]
# Without an argument the file is fetched from the commit nerves_defconfig
# pins.

set -e

DIR=$(cd "$(dirname "$0")/.." && pwd)
# Counts in Rockchip's SDK copy (pcie-rkep 3.3.1); with the struct member and
# mutex_init they make its 22 dev_lock_mutex lines.
LOCKS=9
UNLOCKS=11

fail() {
    echo "check-rkep-locking: $*" >&2
    exit 1
}

if [ -n "$1" ]; then
    src=$1
else
    commit=$(sed -n 's|^BR2_LINUX_KERNEL_CUSTOM_TARBALL_LOCATION=".*/archive/\([0-9a-f]*\)\.tar\.gz"$|\1|p' "$DIR/nerves_defconfig")
    [ -n "$commit" ] || fail "no kernel commit in BR2_LINUX_KERNEL_CUSTOM_TARBALL_LOCATION"
    work=$(mktemp -d)
    trap 'rm -rf "$work"' EXIT
    src=$work/pcie-rkep.c
    curl -fsSL -o "$src" \
        "https://raw.githubusercontent.com/armbian/linux-rockchip/$commit/drivers/misc/rockchip/pcie-rkep.c" ||
        fail "download of pcie-rkep.c at $commit failed"
fi

grep -q 'struct mutex dev_lock_mutex;' "$src" || fail "no dev_lock_mutex member"
grep -q 'mutex_init(&pcie_rkep->dev_lock_mutex)' "$src" || fail "dev_lock_mutex is never initialised"

locks=$(grep -c 'mutex_lock(&pcie_rkep->dev_lock_mutex)' "$src" || true)
unlocks=$(grep -c 'mutex_unlock(&pcie_rkep->dev_lock_mutex)' "$src" || true)
if [ "$locks" -ne "$LOCKS" ] || [ "$unlocks" -ne "$UNLOCKS" ]; then
    fail "pcie-rkep.c has $locks dev_lock_mutex locks and $unlocks unlocks, expected $LOCKS and $UNLOCKS"
fi

echo "check-rkep-locking: OK ($locks locks, $unlocks unlocks)"
