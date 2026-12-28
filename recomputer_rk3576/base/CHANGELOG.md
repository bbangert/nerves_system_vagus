# Changelog

## 0.3.1

- Linux: armbian/linux-rockchip `rk-6.12-rkr1.1` 996d7248 (2026-11-11) ->
  5997adef (2026-12-25), still 6.12.81. 55 commits, mostly a reComputer dtsi
  reorganisation (new `rk3576-recomputer-common.dtsi`), plus an ES8311 codec
  fix, an HDMI/VOP2 colour-format fix and camera/panel drivers this system
  does not use.
- `linux/0003` (ES8311 routes) is dropped: the tree now carries the same
  routes. `linux/0001` loses its `vdd_gpu_s0` always-on node, now in the
  tree's common dtsi. `linux/0002` now removes the GPU OPP override from
  `rk3576-recomputer-common.dtsi`, where the tree moved it. `linux/0004` is
  re-based onto the new file layout.
- U-Boot v2027.01-rc3 -> v2027.01-rc5 (v2027.01 is not released yet) and
  rkbin BL31 v1.24 -> v1.25. Nothing under RK3576, Rockchip or binman changed
  between rc3 and rc5 (the generic-rk3576 defconfig and `rk3576_common.h`
  are identical), and `uboot/emmc.fragment` needs no change. The DDR TPL
  stays v1.08.
- Only a fresh flash (the fwup `complete` task, MaskROM or
  `recomputer-bootloader update`) writes U-Boot and BL31; an OTA does not.
  The rebuilt U-Boot and BL31 have not been booted: the tested board still
  runs U-Boot v2027.01-rc3 from the eMMC loader area, and
  `recomputer-bootloader status` reports both `idbloader.img` and
  `u-boot.itb` differ from the shipped images. They reach a board only
  through a fresh flash or `recomputer-bootloader update --yes`.
- CI ran a full Buildroot build of the dependency-update branch (VERSION was
  still 0.3.0), not of the tagged release. The new kernel with the reworked
  board patches was tested on one reComputer RK3576 (module devkit, eMMC) by
  OTA (`fwup` upgrade over SSH), with firmware built locally from `main`
  (the merged dependency update) through the nerves_system_vagus product
  layer and the vagus application (vagus `main`, Home Assistant Core
  2026.12.3 supported). The board came back on the new slot 32 s after the
  upload finished, the slot was validated and the containers started (Home
  Assistant Core among them). A before/after inventory (sound cards,
  devfreq, RTC, watchdog, thermal zones, network interfaces, block devices,
  DRM, PCI, USB, hwmon, Bluetooth, loaded modules) and the kernel log were
  compared: the ES8311 sound card (card 0, playback and capture PCMs), the
  HDMI and DP sound cards, NPU/GPU/VOP devfreq, the PCF85063 RTC, the
  watchdog, Ethernet, Bluetooth hci0 and the wlan0 device are present,
  and the RK1820 PCIe card (1d87:182a) enumerated, took its firmware and
  reported Online. There are no new kernel-log error lines.
- Not tested: audio playback or capture (the sound cards and PCMs
  enumerate), onboard WiFi association (wlan0 exists, but the board is on
  Ethernet) and a fresh flash.
- Visible on the board, from the upstream device-tree reorganisation:
  - The camera pipeline (rkcif, rkisp, rkvpss, MIPI CSI) is no longer in the
    board device tree. Upstream moved it to overlays
    (`recomputer-rk3576-devkit-cam{0,1}-rpi-v{2,3}.dtso`), which this system
    does not install or apply, so `/sys/class/video4linux` is empty where
    0.3.0 listed the ISP/CIF nodes. No sensor was attached in either case.
  - ALSA card order changed: DP is now card 1 and HDMI card 2 (previously
    HDMI 1, DP 2). ES8311 stays card 0.
  - The device-tree model string is now "Seeed Studio reComputer RK3576
    Module DevKit" (was "Seeed Studio ReComputer RK3576 Module Dev Kit").

## 0.3.0

- nerves_system_br 1.35.5 -> 1.36.1 (Buildroot 2026.08.2 -> 2026.11,
  Erlang/OTP 29.1.3 -> 29.2). CI and `.tool-versions` use the matching host
  OTP 29.2 and Elixir 1.20.5. The kernel, U-Boot and bootloader pins and the
  partition layout are unchanged.
- Every `nerves_defconfig` symbol still exists in Buildroot 2026.11 and
  keeps its value (none is legacy), so the U-Boot, binman and rkbin options
  need no change; the Nerves patch set applies; this system carries no
  Buildroot package patches. Buildroot's `libopenssl` goes back from 3.6.5 to
  3.5.10, host and target.
- librknnrt 2.3.2 -> 2.5.0. The RKNPU driver stays 0.9.8, which is what the
  2.5.0 documentation recommends (2.3.2 recommended 0.9.2). `rknn_api.h`
  gains `rknn_init_extend.user_key` (an 8-byte-larger struct) and three
  encryption error codes, so application code that calls `rknn_init` with
  `rknn_init_extend` must be rebuilt against it and zero the struct. Rockchip
  asks for the toolkit and runtime to be updated together. Same library
  dependencies and glibc symbol version (2.17) as 2.3.2.
- Not moved: the WQ9201S driver pin is already the tip of Seeed's
  `deb_source` branch, and libmali g29p1 is already the newest G52 blob in
  `libmali-next`.

### 0.3.0 build and validation

Measured 2026-12-13 through the nerves_system_vagus product layer built from
this branch (vagus 0.18.0), on the module devkit with an RK1820 card, updated
by OTA.

Built, full Buildroot 2026.11 build, first time and with no fixes: kernel
6.12.81, U-Boot 2027.01-rc3, busybox 1.38.0, OpenSSL 3.5.10, Erlang/OTP 29.2
(erts 17.1.3), eudev 3.2.15, BlueZ 5.87 (was 5.86), linux-firmware 20261019.
librknnrt reports 2.5.0 (74ea630ce8@2026-09-30). The WQ9201S firmware and
libmali g29p1 file lists are identical to 0.2.0.

Bootloader images: `idbloader.img` (192,512 bytes) and `u-boot.itb`
(1,031,680 bytes) keep their sizes and differ from 0.2.0's in 73 and 45 bytes
respectively: two 32-byte runs plus a few scattered bytes each, consistent
with the build-date banner (Nov 17 to Dec 03) and digests over it. That cause
is inferred; the hashes were not reproduced. `uboot-env.bin`, the dtb, the
extlinux configs, `fwup.conf` and `fwup_include` are byte-identical to 0.2.0.
Only the `complete` task writes `idbloader.img` and `u-boot.itb`; the upgrade
tasks do not, so an OTA leaves a board's bootloader alone. The rebuilt
bootloader images have not been booted (no fresh flash was done).

On the board after the OTA:

- Firmware validated; kernel 6.12.81. OpenSSL 3.5.10 with verified TLS 1.3
  HTTPS working and curve, cipher and hash counts identical to the previous
  build.
- The dmesg error and warning set is unchanged (118 lines against 119); the
  one line that is gone is a Bluetooth opcode failure that had appeared
  minutes after the old boot.
- `/dev` permissions for input, snd, dri, dma_heap, net, and the tty, rtc,
  watchdog, i2c and mmcblk nodes are snapshot-identical before and after
  (eudev's larger rule set changed nothing observed). The same three sound
  cards are present (`es8311`, `hdmi0`, `dp0`).
- WQ9201S: `wlan0` is present and `hci0` is up via `btattach`; driver
  2.2.3.94. WiFi association was not tested (no network was configured).
- RK1820 card: PCI `1d87:182a` at 5.0 GT/s x1 before, after and across a
  10-minute soak. Its own RKNN3 stack, shipped with the card's app and not
  this system's librknnrt, runs a MobileNetV2 test with the same timings
  before and after.
- `rknpu` driver 0.9.8 is unchanged.

Not tested: nothing loaded the host `librknnrt.so` 2.5.0, so no `rknn_init`
or inference was run and whether models converted with 2.3.x still load is
unchecked. The soak was 10 minutes only. HDMI and GPU rendering were not
exercised. The bootloader images were not booted from a fresh flash.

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
