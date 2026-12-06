#!/bin/sh
#
# linux/0002 is Rockchip's dev_lock_mutex fix for pcie-rkep, backported
# unchanged. This applies it, with no fuzz, to the pinned kernel's pristine
# pcie-rkep.c and checks the result is exactly the reviewed one, so a kernel
# bump that moves the file or an edit that drops a hunk fails here rather
# than as a silent race on a board with an RK1820.
#
# Usage: scripts/check-rkep-patch.sh [pristine pcie-rkep.c]
# Without an argument the file is fetched from the commit nerves_defconfig
# pins.

set -e

DIR=$(cd "$(dirname "$0")/.." && pwd)
PATCH=$DIR/linux/0002-pcie-rkep-reset-locking.patch
PRISTINE_SHA=f00d95caeaf6ce112afe9c779f1c1efdc9c53ec649a4b5e6f3860bad1df47b5a
PATCHED_SHA=c68c987c24b79bb393a34c7babf040f502123c7fcbfdbd7fbb805955d46a1ee7
# With the struct member and mutex_init, these make the 22 dev_lock_mutex
# lines of Rockchip's SDK copy (pcie-rkep 3.3.1).
LOCKS=9
UNLOCKS=11

fail() {
    echo "check-rkep-patch: $*" >&2
    exit 1
}

commit=$(sed -n 's|^BR2_LINUX_KERNEL_CUSTOM_TARBALL_LOCATION=".*/archive/\([0-9a-f]*\)\.tar\.gz"$|\1|p' "$DIR/nerves_defconfig")
[ -n "$commit" ] || fail "no kernel commit in BR2_LINUX_KERNEL_CUSTOM_TARBALL_LOCATION"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
src=$work/drivers/misc/rockchip/pcie-rkep.c
mkdir -p "$(dirname "$src")"

if [ -n "$1" ]; then
    cp "$1" "$src"
else
    curl -fsSL -o "$src" \
        "https://raw.githubusercontent.com/armbian/linux-rockchip/$commit/drivers/misc/rockchip/pcie-rkep.c" ||
        fail "download of pcie-rkep.c at $commit failed"
fi

sha() {
    sha256sum "$1" | cut -d' ' -f1
}

[ "$(sha "$src")" = "$PRISTINE_SHA" ] ||
    fail "pristine pcie-rkep.c at $commit is not the one the patch was reviewed against; re-review linux/0002 and update the pins"

out=$(patch -d "$work" -p1 -F0 --no-backup-if-mismatch <"$PATCH" 2>&1) ||
    fail "linux/0002 does not apply without fuzz: $out"

locks=$(grep -c 'mutex_lock(&pcie_rkep->dev_lock_mutex)' "$src" || true)
unlocks=$(grep -c 'mutex_unlock(&pcie_rkep->dev_lock_mutex)' "$src" || true)
if [ "$locks" -ne "$LOCKS" ] || [ "$unlocks" -ne "$UNLOCKS" ]; then
    fail "patched pcie-rkep.c has $locks dev_lock_mutex locks and $unlocks unlocks, expected $LOCKS and $UNLOCKS"
fi

[ "$(sha "$src")" = "$PATCHED_SHA" ] ||
    fail "patched pcie-rkep.c differs from the reviewed result"

echo "check-rkep-patch: OK ($locks locks, $unlocks unlocks)"
