#!/bin/sh

set -e

# Vendored under <product>/base/, NERVES_DEFCONFIG_DIR names the product dir,
# so this system's own files are located relative to this script.
BOARD_DIR=$(cd "$(dirname "$0")" && pwd)

"$BOARD_DIR"/scripts/check-env-config.sh "$BOARD_DIR"

# Create the fwup ops script for on-device firmware operations (revert,
# validate, factory-reset, status)
# NOTE: revert.fw is the previous, more limited version of this. ops.fw is
#       backwards compatible.
mkdir -p "$TARGET_DIR"/usr/share/fwup
# fwup-ops.conf finds the extlinux files through NERVES_DEFCONFIG_DIR.
NERVES_DEFCONFIG_DIR="$BOARD_DIR" "$HOST_DIR"/usr/bin/fwup -c -f "$BOARD_DIR"/fwup-ops.conf -o "$TARGET_DIR"/usr/share/fwup/ops.fw
ln -sf ops.fw "$TARGET_DIR"/usr/share/fwup/revert.fw

# Copy the fwup includes to the images dir
cp -rf "$BOARD_DIR"/fwup_include "$BINARIES_DIR"

# The loader images recomputer-bootloader compares the eMMC against and
# writes on request; U-Boot is a package, so it is built before post-build.
mkdir -p "$TARGET_DIR"/usr/share/recomputer
cp "$BINARIES_DIR"/idbloader.img "$BINARIES_DIR"/u-boot.itb "$TARGET_DIR"/usr/share/recomputer/
(cd "$TARGET_DIR"/usr/share/recomputer && sha256sum idbloader.img u-boot.itb >SHA256SUMS)
