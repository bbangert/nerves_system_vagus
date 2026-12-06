# Changelog

## 0.1.1

- `pcie-rkep` now loads at boot when the RK1820 card (`1d87:182a`) is
  present: `recomputer-pre-run` calls the new `rk1820-load`. Boards without
  the card load nothing.
- The kernel carries Rockchip's pcie-rkep reset-locking commit (`4c915dd9`,
  `linux/0002`), which the RK1820 runtime expects.
- README: added the board picture; recorded the GPU, NPU, RGA and video
  codecs as working, with measurements; PCIe M.2 M-key works (the RK1820's
  2-pin lead is the card's power supply); documented the RK1820 status.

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
