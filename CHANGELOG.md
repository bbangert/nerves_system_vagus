# Changelog

## 0.1.0 (unreleased)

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
- Documented the measured hardware status and the MaskROM `db` settle wait.

Not yet run on the board: the `eth0` MAC hook and the `bcmdhd` removal.
