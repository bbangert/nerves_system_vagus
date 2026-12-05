#!/bin/sh

set -e

# See post-build.sh: NERVES_DEFCONFIG_DIR is the product dir when vendored.
BOARD_DIR=$(cd "$(dirname "$0")" && pwd)

FWUP_CONFIG="$BOARD_DIR"/fwup.conf
FWUP_COMMON="$BOARD_DIR"/fwup_include/fwup-common.conf
FRAGMENT="$BOARD_DIR"/uboot/emmc.fragment
UBOOT_CONFIG="$BUILD_DIR"/uboot-custom/.config

fail() {
    echo "post-createfs: $*" >&2
    exit 1
}

fwup_define() {
    v=$(sed -n "s/^define!($1, *\([0-9][0-9]*\)).*/\1/p" "$FWUP_COMMON")
    [ -n "$v" ] || fail "no numeric define!($1, ...) in $FWUP_COMMON"
    echo "$v"
}

# The loader images are written raw between the GPT, the env block (LBA
# 2048) and bootfs (LBA 32768): an oversized one would overwrite the next
# region on the first flash.
check_fits() {
    size=$(wc -c <"$BINARIES_DIR/$1")
    max=$(($(fwup_define "$2") * 512))
    [ "$size" -le "$max" ] || fail "$1 is $size bytes; it must fit in $max ($2)"
}
check_fits idbloader.img IDBLOADER_MAX_COUNT
check_fits u-boot.itb UBOOT_ITB_MAX_COUNT

# Kconfig silently drops a fragment symbol whose dependencies are unmet or
# whose name changed upstream; the env location would then fall back to a
# default nobody else agrees on.
[ -f "$UBOOT_CONFIG" ] || fail "no U-Boot .config at $UBOOT_CONFIG"
grep -E '^(CONFIG_[A-Z0-9_]+=|# CONFIG_[A-Z0-9_]+ is not set)' "$FRAGMENT" | while IFS= read -r line; do
    grep -qxF "$line" "$UBOOT_CONFIG" || fail "'$line' from $FRAGMENT is not in $UBOOT_CONFIG"
done

# SPL loads the FIT from this sector; fwup must write it there.
spl_sector=$(sed -n 's/^CONFIG_SYS_MMCSD_RAW_MODE_U_BOOT_SECTOR=//p' "$UBOOT_CONFIG")
[ -n "$spl_sector" ] || fail "no CONFIG_SYS_MMCSD_RAW_MODE_U_BOOT_SECTOR in $UBOOT_CONFIG"
[ "$(printf '%d' "$spl_sector")" -eq "$(fwup_define UBOOT_ITB_OFFSET)" ] ||
    fail "SPL reads u-boot.itb at sector $spl_sector, fwup writes it at UBOOT_ITB_OFFSET"

# Run the common post-image processing for nerves
"$BR2_EXTERNAL_NERVES_PATH"/board/nerves-common/post-createfs.sh "$TARGET_DIR" "$FWUP_CONFIG"
