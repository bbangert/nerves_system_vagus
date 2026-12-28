# Changelog

## 0.3.1

- Kernel pin moved from the `armbian/linux-rockchip` `rk-6.12-rkr1.1` tip of
  2026-11-11 (`996d724`) to the tip of 2026-12-25 (`5997adef`), still kernel
  6.12.81.
- U-Boot v2026.04, the DDR v1.18 and BL31 v1.43 blobs and the U-Boot patches
  are unchanged: a bump to U-Boot v2026.10 with newer DDR and BL31 blobs was
  tried and reverted, because BL31 v1.45 and later move FIT segments that
  `uboot/stock-fit-contract.txt` does not allow and this FIT is meant to match
  the one Home Assistant OS builds.
- `softprops/action-gh-release` 3.0.5 -> 3.1.1 in the release job.
- CI ran a full Buildroot build of the dependency-update branch (VERSION was
  still 0.3.0), not of the tagged release.
- Validated: firmware built locally from `main` (the merged dependency
  update) through the nerves_system_vagus product layer and the vagus
  application, installed by OTA (`fwup` upgrade over SSH) onto one Home
  Assistant Green (eMMC). The board was back 42 s after the upload finished,
  on the new slot; the slot was validated and four containers ran, Home
  Assistant Core among them. A before/after inventory (sound cards, devfreq,
  RTC, watchdog, thermal zones, network interfaces, block devices, DRM, PCI,
  USB, hwmon, Bluetooth, loaded modules) was identical apart from USB
  enumeration order, the kernel log had no new error lines, and Ethernet was
  up. The board still ran U-Boot 2026.04, as expected since the bootloader is
  unchanged in this release.
- Not tested: a fresh install (SD installer or `green-install-emmc`).

## 0.3.0

- Built against nerves_system_br 1.36.1 (Buildroot 2026.11, Erlang/OTP 29.2),
  up from 1.35.5 (Buildroot 2026.08.2, OTP 29.1.3). CI and `.tool-versions`
  use OTP 29.2 and Elixir 1.20.5. The full system builds without changes:
  kernel 6.12.81, U-Boot 2026.04, busybox 1.38.0, OpenSSL 3.5.10, OTP 29.2
  (erts 17.1.3) and linux-firmware 20261019.
- No change to the U-Boot tarball, patches, config or blobs, the kernel
  tarball, `fwup.conf`, `fwup_include` or the partition layout; `fwup.conf` and
  `fwup_include` are byte-identical to 0.2.0, and the firmware's upgrade tasks
  match the previous release's after normalising versions and resource hashes.
  `nerves_defconfig` resolves under 2026.11 with no renamed or removed symbol
  and the same package set, plus the new default-on
  `BR2_PACKAGE_LIBOPENSSL_ENABLE_TLS_DEPRECATED_EC`. Buildroot's U-Boot
  package, its host tools and the `rockchip-rkbin` package (not used here;
  the committed blobs are) change nothing that selects different U-Boot code.
- A U-Boot-only Buildroot build of the same sources under 2026.08.2 is
  byte-identical to the 0.2.0 `u-boot.itb`. Under 2026.11 it differs in 45
  bytes: Buildroot's reproducible-build timestamp (the FIT header time, the
  build date in the version banner) and the one FIT hash that covers that
  banner. `scripts/check-fit.sh` accepts both. The `u-boot.itb` of the full
  2026.11 system build (1,127,936 bytes, sha256
  `16049f5fba6226ae36d44807772cd4d95bde469d96bed883b42e949dd98a3fdc`) is
  byte-identical to the U-Boot-only 2026.11 build, so it has the same 45-byte
  difference from 0.2.0's.
- Host-side changes in the U-Boot build are pyelftools 0.33, pylibfdt
  1.7.2.post2, setuptools 84.2.1 and PyYAML 6.0.4; OpenSSL goes from 3.6.5 to
  3.5.10 (a downgrade to the 3.5 series), including on the target.

Measured on 2026-12-13, through the nerves_system_vagus product layer built
from this system (vagus 0.18.0), on a Home Assistant Green with the system
installed on the eMMC, updated by OTA:

- Build checks: `scripts/check-fit.sh`, `scripts/check-no-loader-binaries.sh`
  and `scripts/check-kernel-config.sh` pass on the build;
  `scripts/check-loader-area.sh` passes on the resulting firmware (upgrade,
  install and provision traces write nothing below 8 MiB); `scripts/test-guards.sh`
  behaved as expected on all 256 checks, with 1 skipped (the `io_uring_setup`
  strace row, which the build container refuses with EPERM).
- The OTA wrote nothing to the bootloader regions: the sha256 of eMMC LBA
  0-63, LBA 64-16383, LBA 16384-32767 and both eMMC boot partitions was
  identical before the OTA, after it, and after a 10-minute soak.
- After the OTA the firmware validated and the board ran kernel 6.12.81 with
  the `performance` cpufreq governor and the PCF8563 as the only RTC. OpenSSL
  3.5.10 made verified TLS 1.3 HTTPS requests, with curve, cipher and hash
  counts identical to the previous build. The dmesg error/warning set
  (57 lines) and the loaded modules were identical to the previous build.
- Not tested: booting the rebuilt `u-boot.itb`. The OTA does not write it, so
  the board still ran the U-Boot it already had; the new image reaches a board
  only through a fresh install. Also not exercised: WiFi and Bluetooth (the
  board was on Ethernet, with no hci controller attached), and anything past
  the 10-minute soak.

## 0.2.0

- Kernel moved from the vendor 6.1 line (`rk-6.1-rkr7.2`, 6.1.172) to the
  vendor 6.12 line (`armbian/linux-rockchip` `rk-6.12-rkr1.1`, 6.12.81). The
  NPU (`rknpu` 0.9.8), Mali (`kbase` g29p1), MPP and RGA2 (1.3.13) drivers are
  the same versions as on 6.1, so the userspace libraries stay paired. Booted
  on a Green from the eMMC by A/B OTA from the 6.1.172 build and validated
  (about 45 s boot, same platform devices and `/dev` nodes, `performance`
  governor at 1.8 GHz); the camera pipeline on the NPU measured p50 87.1 ms
  against 87.75 ms on 6.1. New boot messages, unexplained: RKNPU `-EBUSY: can't
  request region` and sdhci-dwcmshc `failed to set PD rpm always on`. Not
  re-measured: HDMI, audio, USB, fresh-flash install, rollback after two
  failed boots, long soak.
- The device tree no longer disables the mainline Hantro VPU node, which the
  6.12 vendor device tree does not have. The pm-domains patch is ported to the
  6.12 driver, whose power-up path ignored the helpers' results.
- Kernel config: the squashfs per-CPU decompressor and the pstore no-compression
  settings use their 6.12 symbol names (`SQUASHFS_COMPILE_DECOMP_MULTI_PERCPU`,
  `PSTORE_COMPRESS`); the old names were silently dropped.
- Built against nerves_system_br 1.35.5.

## 0.1.1

- The kernel's default cpufreq governor is `performance` and the RK809's own
  RTC driver is not built, matching the settings Home Assistant OS defines for
  this board. The CPU now holds its top frequency instead of following
  `schedutil`; the other governors remain selectable through sysfs. The
  PCF8563 is the only RTC (`rtc0`), so the unused `rtc1` alias is gone from the
  device tree. Run on one Home Assistant Green: the CPU stays at 1800 MHz, idle
  SoC temperature is unchanged within the sensor's 0.6 C step (about 33 C), and
  10 minutes of 4-core load held 44.4 C without throttling. Idle power was not
  measured.
- Documentation only: the NPU, Mali GPU, MPP codecs and RGA2 are recorded as
  verified from an app container (`rockchip_probe`), replacing "probe only".
  The RGA2 driver refused the tested user-memory buffers (it requires user
  memory to map as a single contiguous segment, which ordinary page-backed
  allocations do not) and accepted dma-bufs. The SoC's device tree must be
  visible to userspace for MPP and the RKNN runtime to initialise.

## 0.1.0

Initial system for the Home Assistant Green (RK3566). Run on one Home
Assistant Green (4 GiB RAM, 32 GB eMMC), from an SD card and installed to the
eMMC.

Verified on that unit:

- Boot chain: the unchanged factory first-stage loader takes `u-boot.itb`
  from the SD card when it carries our image, else from the eMMC; with our
  image on both, the card boots (rescue path).
- `green-install-emmc`: the loader area (LBA 64-16383) hash is identical
  before and after and equal to the factory value, the FIT window equals the
  source's, and fwup leaves the tool's GPT unchanged. The installer
  sizes the data partition to the whole disk; the first eMMC boot formats it,
  and the eMMC runs HS200.
- A/B on SD and eMMC: upgrade, validate, and revert of an unvalidated slot.
  A zeroed state block boots slot A on defaults and writes nothing back (SD).
- Restarts: `reboot`, kernel panic, watchdog reset and cold boot, each
  verified on SD and on eMMC; ten consecutive warm reboots all came back from
  the eMMC.
- Ethernet, both USB-A ports, RTC, hardware watchdog (`nerves_heart`), LEDs,
  CPU frequency scaling and thermal sensors, HDMI video with hot-unplug
  detection, and the board id from the EEPROM serial.
- Driver probe only, nothing run on them: NPU, Mali GPU, MPP video codecs,
  RGA, HDMI audio, DMA heaps.
- Not exercised: audio playback, a failed first power-up of a power domain,
  and a card without our image in the slot (covered only by the boot-script
  test matrix).

- Vendor kernel 6.1 (`rk-6.1-rkr7.2`) with a device tree for the Green and
  drivers for the NPU, Mali GPU, MPP video codecs, RGA and the PCF8563 RTC.
  Rockchip vendor storage, the SFC controller and SPI-NOR support are
  disabled, as are `/dev/mem` and the MMC test driver, so no driver can write
  the stock loader.
- The NPU's power domain is powered only after the RK809 has raised
  `vdd_npu` to 900 mV; the first SD boot panicked when the NPU's IOMMU
  probed with the rail still off. A power domain that fails its first
  power-up now fails the attaching device's probe instead of panicking the
  kernel.
- The SD card runs at 3.3 V high speed instead of UHS-I SDR104, with its
  supply and I/O rail always on. A `reboot` from SDR104 brought the unit up
  in stock Home Assistant OS: the card's shutdown had switched both rails
  off, the restart does not reset the PMIC, and the stock SPL skipped the
  card. A panic or watchdog reset would have left the card and its I/O
  rail at 1.8 V, a state that SPL is not built to boot from.
- All RAM above 4 GiB (256 MiB on a 4 GiB unit) is reserved `no-map` in the
  device tree and never used. The RGA2 core has no IOMMU and addresses only
  the first 4 GiB, and that RAM was the kernel's whole Normal zone, so
  ordinary dma-bufs landed there first and would have failed an RGA job.
  Every buffer is now addressable. The Rockchip dma-heap CMA, which sat in
  that RAM, is placed below 4 GiB. Measured on the unit: `/proc/iomem` lists
  System RAM as `00200000-efffffff` only, with `1f0000000-1ffffffff`
  reserved. The kernel uses the 3.75 GiB below 4 GiB; `MemTotal` is 3751128
  kB (about 3.58 GiB, was 4012756 kB) because of the kernel's own
  reservations. Both CMA pools are below 4 GiB: the default 128 MiB pool and
  the 32 MiB Rockchip dma-heap pool. GPU, NPU, MPP codecs and RGA2 probe as
  before, with the same device nodes. A/B upgrade and validate, `reboot`, and
  a kernel panic (crash log read from pstore) all passed on the eMMC with
  this map. No RGA job has been run, so RGA scaling itself is unproven. The
  hardware statements above predate this change.
- Soft lockups and RCU stalls panic, and so reboot, leaving a ramoops
  record; hung tasks are only logged.
- The board id, and so the hostname (`nerves-` plus the last four characters
  of the serial), is a provisioned `nerves_serial_number` or `serial_number`
  if set, else the EEPROM serial that U-Boot puts in the device tree, then
  the same serial from the U-Boot environment, then the SoC and MAC
  fallbacks. It was derived from the SoC ID because no U-Boot variable
  the config read exists.
- The SD card-detect pin is muxed as a plain GPIO rather than the
  `sdmmc0_det` function, which made the GPIO request warn at every boot.
- The unused legacy Mali-4xx driver and the RK817 battery and charger
  drivers (the Green has no battery) are no longer built.
- U-Boot v2026.04 with Home Assistant OS's Green patches, built as a FIT
  (`u-boot.itb`) only. The board's stock first-stage loader loads it from
  LBA 16384 of the SD card, else the eMMC. A compiled-in boot script picks
  the boot disk, handles the A/B state block, and shows its progress on the
  user LED and in breadcrumb files on the SD card's boot FAT.
- Disk layout and fwup tasks that never write eMMC LBA 64-16383 or the SPI
  NOR. `green-install-emmc` refuses unless the eMMC looks like a stock Green,
  writes the eMMC's partition table itself (fwup would rewrite LBA 0-255 with
  it), runs `fwup -t install`, and verifies that the loader area is unchanged
  and the FIT matches the SD card's. `expand-data` is SD-only; the eMMC's
  table is final at install.
- Build guards (`scripts/`) for the loader area, the FIT against the stock
  SPL's contract, the kernel config, env/layout consistency, GUID lookups
  and loader binaries, each with a failing test in `scripts/test-guards.sh`.
