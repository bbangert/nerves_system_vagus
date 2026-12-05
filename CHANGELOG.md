# Changelog

## 0.1.0

Seeded from nerves_system_rock_4d v0.2.5.

- The Broadcom `bcmdhd` WiFi driver is no longer built; its SDIO alias
  wildcard made it autoload on every boot.
- `eth0` takes its MAC address from the SoM EEPROM (offset 32) instead of
  U-Boot's cpuid-derived one, falling back to U-Boot's when the EEPROM
  value is missing or invalid.
- The erlinit `--pre-run-exec` hook is now `/usr/sbin/recomputer-pre-run`,
  which calls `wq9201s-load`. A product layer overriding the hook must call
  it.
- Added `memtester`.
- Added the `expand-data` task to `fwup-ops.conf`: it rewrites the GPT to
  the real disk size so the data partition fills the eMMC after a raw image
  write. The `gpt` definition moved to `fwup_include/fwup-common.conf`.
  `complete` records the partition starts in the env as `nerves_fw_layout`,
  and `expand-data` refuses a disk whose value differs from the layout its
  `ops.fw` was built with (a product overriding the partition sizes).
- Documented the measured hardware status and the MaskROM `db` settle wait.
