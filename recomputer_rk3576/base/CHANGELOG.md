# Changelog

## 0.2.0

- Kernel moved from the vendor 6.1 line (`rk-6.1-rkr7.2`, 6.1.172) to the
  vendor 6.12 line (`armbian/linux-rockchip` `rk-6.12-rkr1.1`, 6.12.81). The
  NPU (`rknpu` 0.9.8), Mali (`kbase` g29p1), MPP and RGA2 (1.3.13) drivers are
  the same versions as on 6.1, so the userspace libraries stay paired. Every
  hardware table row in the README was measured on 6.1 unless it says 6.12; the
  6.12 observations are in "6.12 trial results".
- A first trial boot of 6.12 showed the ES8311 card missing and the GPU
  without devfreq. New board dts patches fix them; firmware built from this
  branch was booted on the board (A/B OTA, validated in about 40 s) and the
  card registers, GPU devfreq scales 300-900 MHz and the RTC WARNING is
  gone. Playback/capture quality was not checked:
  - `linux/0002` drops Seeed's GPU OPP override, which strips
    `opp-supported-hw` from every OPP while the table asks for bin matching,
    so all OPPs were rejected (on 6.1 too). With the 6.12 SoC table the GPU
    scales 300-900 MHz, as on the ROCK 4D.
  - `linux/0003`: 6.12 builds the mainline ES8311 codec driver, whose pins
    are `OUT` and `MIC1`; the old `DIFFERENTIAL OUT`/`AMIC` routes failed
    and the card did not register.
  - `linux/0004` drops `wakeup-source` from the PCF85063 RTC, which made the
    i2c core and the driver both attach the wake IRQ and WARN at every boot
    (on 6.1 too).
- Expected 6.12 boot-log errors: OP-TEE "api uid mismatch" (no BL32 in the
  loader), video encoder and DMC "failed to add opp table" (no usable OPP
  table in the SoC dtsi), all three failing on 6.1 as well; and
  "failed to get cpu0 clk", a cpufreq probe deferral until SCMI is up.
- The old `linux/0002` (pcie-rkep reset locking) is dropped: 6.12 carries
  the fix.
  `scripts/check-rkep-patch.sh` became `scripts/check-rkep-locking.sh`, which
  asserts the pinned kernel's `pcie-rkep.c` has the `dev_lock_mutex` locking.
- `linux/0001` is regenerated for 6.12 and also keeps the GPU rail
  (`vdd_gpu_s0`) always on, as the 6.1 tree does in the SoM dtsi since 0.1.2;
  the 6.12 tree lacks it.
- Device tree: the only difference is the combo PHY, now one usbdp PHY node
  with `#phy-cells = <1>` instead of separate u3/dp sub-nodes, so USB3 and
  DisplayPort over the Type-C port need a hardware check.
- Behaviour changes to check on hardware: `pcie-rkep` now disables L0s on the
  RK1820 link; the SDHCI controller no longer uses the host software queue
  (`MMC_HSQ`); the Rockchip scheduler tweak `ROCKCHIP_PERFORMANCE` does not
  exist in 6.12; `BT_HCIBTUSB` and its helpers are modules instead of built
  in.
- Kernel config: the squashfs per-CPU decompressor uses its 6.12 symbol name
  (`SQUASHFS_COMPILE_DECOMP_MULTI_PERCPU`; the old one was silently dropped),
  and the newly default-on `ROCKCHIP_RKNPU3` (RK3572 NPU) is disabled.

## 0.1.2

- nerves_system_br 1.35.3 -> 1.35.5 (Buildroot 2026.08.1 -> 2026.08.2,
  Erlang/OTP 29.1.3, fwup 1.17.2). CI and `.tool-versions` use the matching
  host OTP 29.1.3.
- Kernel: `armbian/linux-rockchip` `rk-6.1-rkr7.2` moves from 85855096 to
  a0e08036 (still 6.1.172; 14 commits). The newest, "keep vdd_gpu_s0 always on", adds
  `regulator-always-on` to the SOM device tree the module-devkit includes, so
  the GPU rail is no longer dropped when idle (a late GPU attach after the
  drop panicked in the power-domain handshake). `linux/0001` and `0002` and
  the resolved kernel config are unchanged.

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
