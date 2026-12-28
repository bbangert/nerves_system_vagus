# Changelog

## v0.4.1

Dependency refresh. CI ran a full Buildroot build of the dependency-update
branch (VERSION was still 0.4.0), not of the tagged release. The kernel pin
was tested on one ROCK 4D (UFS module) by OTA (`fwup` upgrade over SSH), with
firmware built locally from `main` (the merged dependency update) through the
nerves_system_vagus product layer and the vagus application (vagus `main`,
Home Assistant Core 2026.12.3 supported):

- The board came back on the new slot, the slot was validated and the
  containers started (Home Assistant Core among them). It was back 33 s after
  the upload finished.
- A before/after inventory (sound cards, devfreq, RTC, watchdog, thermal
  zones, network interfaces, block devices, DRM, PCI, USB, hwmon, Bluetooth,
  loaded modules) is identical to the previous system's, and the kernel log
  has no new error lines.
- With aic8800 `d0b8883` the onboard WiFi associated and got a lease,
  Bluetooth hci0 is present, and Ethernet is up.
- Not booted: U-Boot v2027.01-rc5 and BL31 v1.25. The board still runs
  U-Boot v2027.01-rc1 from its SPI NOR, and `rock4d-bootloader status`
  reports that the shipped loader differs from the NOR. A fresh flash was
  not tested either.

- Kernel `armbian/linux-rockchip` `rk-6.12-rkr1.1` `996d724` -> `5997adef4f9ed1b3ecff983c841c9d19689999b7`
  (2026-12-25, still 6.12.81). The three board patches apply unchanged. The
  range touches this board only through the shared HDMI/VOP2 colour-format
  sync fix (`dw-hdmi-qp.c`, `rockchip_drm_vop2.c`); the rest is reComputer and
  DshanPi device trees, camera/touch/audio drivers and the pcf8563 RTC.
- U-Boot v2027.01-rc1 -> v2027.01-rc5 (v2027.01 is not tagged yet). The only
  RK3576 change is the clock driver probing after bind in SPL.
- rkbin BL31 v1.24 -> v1.25. DDR v1.13 is still the latest.
- aic8800 `5a7b23b5` -> `d0b8883` (packaging-only upstream changes).
- `mix.lock`: earmark_parser 1.4.46 -> 1.4.49.
- U-Boot v2027.01-rc5 and BL31 v1.25 reach a board only through a fresh flash
  or `rock4d-bootloader update`, not OTA, and have not been booted.

## v0.4.0

- nerves_system_br 1.35.5 -> 1.36.1 (Buildroot 2026.08.2 -> 2026.11,
  Erlang/OTP 29.1.3 -> 29.2). CI and `.tool-versions` use the matching host
  OTP 29.2 and Elixir 1.20.5. Checked against the 2026.11 sources: every
  `BR2_` symbol in `nerves_defconfig` still exists, none is in
  `Config.in.legacy`, and the defconfig resolves to the same options, so it
  needs no change. The kernel and U-Boot pins, the rkbin make options and the
  external toolchain (15.3.1) are unchanged. Host tools U-Boot's build uses
  move: swig 4.1.1 -> 4.5.1 (U-Boot v2027.01-rc1's pylibfdt already has the
  fix for swig 4.5 dropping the Python 2 macros), setuptools 80.9.0 -> 84.2.1
  (no `pkg_resources` in v2027.01-rc1, so the new binman workaround option is
  not needed), pyelftools 0.32 -> 0.33. libopenssl goes 3.6.5 -> 3.5.10
  (Buildroot returned to the 3.5 series).
- librknnrt 2.3.2 -> 2.5.0. The library needs the same shared libraries
  and glibc/libstdc++ symbol versions as 2.3.2. The SDK recommends RKNPU
  driver >= 0.9.8, the version the vendor kernel ships. `rknn_init_extend`
  gains a `user_key` pointer (for encrypted models) taken from `reserved`, so
  the struct grows by 8 bytes: applications must be rebuilt against the new
  header and zero the struct. The SDK's version table lets a runtime load
  models up to its own version, so models converted with toolkit 2.3.x should
  still load, while models converted with toolkit 2.5.0 need this runtime.
  The README NPU numbers were measured on 2.3.2.
- aic8800 driver `e9e43ed` -> `5a7b23b5` (radxa-pkg main, 2026-12-09). New
  upstream patches: a 6.12 build guard (the `set_monitor_channel` signature
  changed in 6.12.101; this kernel is 6.12.81 and keeps the old one), more USB
  IDs, an AIC8800DC fix (not this board's chip), a 7.4 build guard and a
  firmware open through init's filesystem (only on kernels that have
  `scoped_with_init_fs`). Patches are renumbered to the new upstream order;
  the fork-local ones are now 0035-0037. `0037` removes the one live
  `trace_printk` in `aic8800_fdrv`: its `__trace_printk_fmt` section is what
  makes the kernel print the "DEBUG kernel" notice at module load.

Built and measured 2026-12-13 through the Vagus product layer on this system
(vagus 0.18.0), with the ROCK 4D updated by OTA:

- Build: the full Buildroot 2026.11 build succeeded first time with no
  fixes. U-Boot v2027.01-rc1 builds with swig 4.5.1, setuptools 84.2.1,
  pyelftools 0.33 and Python 3.14.10. Built versions: kernel 6.12.81,
  busybox 1.38.0, OpenSSL 3.5.10, OTP 29.2 (erts 17.1.3), linux-firmware
  20261019. The 37-patch aic8800 series applies; the three modules have
  vermagic 6.12.81 and no `trace_printk` section. `scripts/check-env-config.sh`
  passes.
- Board after OTA: firmware validated, kernel 6.12.81, OpenSSL 3.5.10;
  verified TLS 1.3 HTTPS works; the curve, cipher and hash counts are
  identical to the previous build.
- Kernel log: the "NOTICE ... DEBUG kernel" banner from `trace_printk` is
  gone (22 fewer err-level lines); the rest of the err/warn set is
  unchanged. No "rx eapol" lines before or after.
- aic8800: modules load, no firmware-load failures, `wlan0` present, scans
  return access points, `hci0` up.
- NPU: the rknpu driver 0.9.8 initialises and librknnrt reports 2.5.0
  (74ea630ce8).
- libmali and the GPU device nodes are present; 39-42 °C with the fan idle
  over a 10-minute soak.
- Bootloader: `u-boot-rockchip-spi.bin` is the same size (1,632,256 bytes)
  as v0.3.0's and differs in 118 bytes: the SPL and U-Boot build-date
  banners, a FIT timestamp, and the hashes derived from them (two
  idbloader-region SHA-256s were reproduced by hashing; one FIT hash was not
  independently reproduced). No fwup task writes a bootloader; it reaches the
  SPI NOR only through `rock4d-bootloader update`, which was not run, so the
  rebuilt image has not been booted. On a board flashed with the earlier
  image `rock4d-bootloader status` reports `differ`.

Not tested: WiFi association (the bench board's `wlan0` was not associated
before the update either) and the Bluetooth data path; `rknn_init` and
inference (no model or consumer on the bench board), so whether models
converted with toolkit 2.3.x load on librknnrt 2.5.0 is untried; the rebuilt
SPI bootloader; any soak longer than 10 minutes.

## v0.3.0

- Kernel moved from the vendor 6.1 line (`rk-6.1-rkr7.2`, 6.1.172) to the
  vendor 6.12 line (`armbian/linux-rockchip` `rk-6.12-rkr1.1`, 6.12.81). The
  RKNPU (0.9.8), Mali kbase (g29p1), MPP and RGA (1.3.13) drivers are the same
  versions as on 6.1, so libmali and librknnrt stay paired. The results in
  the README hardware table were measured on 6.1.
- A 6.12 trial build (same kernel and device tree as this branch; the branch
  itself was not re-flashed) booted from UFS via A/B OTA and was validated
  on the board: Home Assistant, Matter and aic8800 WiFi/BT firmware work,
  every platform device bound on 6.1 is bound, cpufreq spans 408-2016 /
  408-2208 MHz. The video/NPU benchmark matches the reComputer RK3576's 6.12
  numbers within about 1%; there is no 6.1 reference on this board. Not
  re-measured on 6.12: HDMI above 1080p and HDMI audio, ES8388, USB3/Type-C
  DP, fans under load, WPA3, video encode, fresh-flash UFS image, rollback,
  long soak. Mali now gets devfreq (`simple_ondemand`, 300-900 MHz): the
  6.12 SoC dtsi tags its GPU OPPs with `opp-supported-hw`, where 6.1 rejected them all. Expected 6.12 boot-log errors: OP-TEE "api
  uid mismatch" (no BL32 in the loader), video encoder and DMC "failed to
  add opp table" (no usable OPP table in the SoC dtsi), PCIe "failed to
  initialize host" with no device fitted, all failing on 6.1 as well; and
  "failed to get cpu0 clk", a cpufreq probe deferral until SCMI is up.
- The board device-tree patches apply unchanged apart from line offsets
  (rewritten). The only device-tree difference from 6.1 is the USB3/DP PHY
  (`usbdp`), whose separate USB and DP sub-nodes became one multi-lane PHY.
- Kernel config: `SQUASHFS_DECOMP_MULTI_PERCPU` is now
  `SQUASHFS_COMPILE_DECOMP_MULTI_PERCPU`; the old name was silently dropped and
  squashfs would have fallen back to a single decompressor. `ROCKCHIP_RKNPU3`
  (the RK3572 NPU driver, on in the 6.12 vendor defconfig) is disabled.

## v0.2.6

- nerves_system_br 1.35.3 -> 1.35.5 (Buildroot 2026.08.1 -> 2026.08.2,
  Erlang/OTP 29.1.3, fwup 1.17.2). CI and `.tool-versions` use the matching
  host OTP 29.1.3.
- Kernel: `armbian/linux-rockchip` `rk-6.1-rkr7.2` moves from 85855096 to
  a0e08036 (still 6.1.172; 14 commits). None touch the RK3576 ROCK 4D device tree or its patches; the
  resolved kernel config is unchanged.

## v0.2.5

- Both fans are now driven from the SoC temperature: the board's own fan
  header and the Radxa 25W PoE+ HAT fan (header pin 33, inverted PWM; off
  at state 0). The kernel gains `SENSORS_PWM_FAN`, which was not built
  before, so neither fan was ever controlled. Four active trips (60, 68,
  76, 84 °C) give 25, 50, 75 and 100 % duty. step_wise ignores trip
  hysteresis, so a level is released as soon as the temperature falls
  below its trip, one level per falling sample.
- The default thermal governor changes from power_allocator to step_wise.
  power_allocator never sets a state on a pwm-fan. CPU and GPU throttling
  now follow step_wise at the 85 °C trip instead of the power budget.
- Header pin 33 is claimed as the HAT fan PWM output on every board.
- Verified on a ROCK 4D (4 GB) with the 25W PoE+ HAT: both fan devices
  bind, every thermal zone uses step_wise, and the HAT fan is off at idle
  and runs under load, so the inverted polarity is right for this HAT.
  Under 150 s of full load on all 8 cores the fan reached 25 % at 61 °C,
  50 % at 74 °C and 75 % at about 77 °C, where the temperature levelled
  off; the 84 °C trip and CPU throttling were not reached. After the load
  it dropped to 50 % at 66 °C and off at 55 °C. Not verified: a fan on the
  board's own fan header (only its driver state was read), sustained light
  load near 60 °C (possible on/off cycling), behaviour above 84 °C, the
  6 GB board, and other HAT revisions.
- The aic8800 driver's "rx eapol" print now goes through the driver's debug
  level instead of the console, so it no longer appears in the kernel log
  or on the HDMI console during WPA association (a fork-local patch,
  `0031`). Verified on hardware.

## v0.2.4

- The application data partition (p5) is now ext4 mounted at `/data`,
  matching the other Vagus boards, instead of f2fs at `/root`. The image
  carries e2fsprogs with `resize2fs` in place of f2fs-tools, and the kernel
  drops f2fs.
- Upgrading an existing board reformats p5: the new firmware's f2fs-less
  mount fails on the old filesystem, so nerves_runtime formats the
  partition as ext4 on first boot and its data is lost.

## v0.2.3

- Tagged releases attach `u-boot-rockchip-spi.bin`,
  `rk3576_spl_loader_v1.09.108.bin` and their `SHA256SUMS` next to the
  system artifact, for maskrom flashing.
- The rootfs carries its release's SPI image (`/usr/share/rock4d/`, with a
  sha256) and `rock4d-bootloader`: `status` compares the NOR against it
  (sha256 and DDR `fwver`), `update --yes` writes it with `flashcp` and
  verifies by read-back. Opt-in only; nothing runs it. busybox gains
  `cmp`, `stat` (with `-c` formats) and `strings` for it. `status` and the
  refusal without `--yes` are verified on hardware; the `update --yes` write
  path has not been run on hardware.

## v0.2.2

- U-Boot's fallback boot path (`extlinux/extlinux.conf`) now always names
  the last validated slot. Upgrades no longer rewrite it; the ops.fw
  `validate` task (now `validate.a`/`validate.b`) writes it for the slot it
  validates, alongside `complete` and `revert`. Before, an upgrade pointed it
  at the new slot, so after U-Boot rolled back an unvalidated slot, a torn or
  corrupt env would fall back into the rejected firmware.
- An upgrade first repoints the fallback at the running (validated) slot,
  then trims and writes the target, which repairs a fallback left stale by
  a v0.2.1 rollback. The extlinux resources now come first in the archive
  for that.
- `upgrade.*` and `validate.*` require `/` to be the slot the env names.
  After an extlinux fallback the two can disagree, and validating would
  then bless the slot that failed to boot, or an upgrade would clear the
  running rootfs.
- `prevent-revert.*` runs only from a validated running slot, and points the
  fallback at it before deleting the other slot's kernel, DTB and rootfs.
- Fix the 6 GB LPDDR5 SKUs (row_3_4, second chip-select high): DDR init blob
  v1.12 → v1.13 (rkbin 14ece058), which adds "adaptation to 2 cs ddr if cs
  at high position and row_3_4 is enabled". On v1.12 a 6 GB ROCK 4D ran
  U-Boot but its kernel never started unless limited to the low 2.75 GB
  (`mem=2816M`). On v1.13 it boots with all 6 GB (System RAM
  0x4020_0000–0x1_BFFF_FFFF) and passes memtester over 4 GB with no reset.
  Firmware upgrades never touch SPI NOR, so existing boards need
  `u-boot-rockchip-spi.bin` reflashed: from Linux with `flashcp` to the
  `loader` mtd, or over maskrom with the UFS module removed (see
  `uboot/README.md`). A 6 GB board still on v1.12 reaches Linux only with
  `mem=2816M` in the U-Boot env `cmdline`.
- Docs: remove the UFS module before a maskrom NOR flash. The loader
  re-provisions and erases a seated module.

## v0.2.1

Makes the system vendorable as `<product>/base/` (nerves_system_vagus).
No change to the board support.

- `external.mk`, `post-build.sh` and `post-createfs.sh` locate this
  system's files relative to themselves. Vendored, `NERVES_DEFCONFIG_DIR`
  names the product dir. `fwup-ops.conf` is compiled with
  `NERVES_DEFCONFIG_DIR` pointing at this system, for the extlinux files.
- `erlinit.config` no longer mounts the cgroup v1 tmpfs and `cpu`
  hierarchy. Nothing here used them, and a mounted v1 hierarchy keeps its
  controllers out of the cgroup2 hierarchy a container engine needs.

## v0.2.0

This fork moves boot from the SD card to a Radxa UFS module (the ROCK 4D
BootROM boots SPI NOR, then UFS, then USB, never SD); SD boot is replaced
rather than kept alongside.

Verified on hardware 2026-11-08 with a 128 GB YMTC UFS module and an XMC
XM25QU128C SPI NOR: U-Boot loads its env from SCSI and boots the slot,
A/B upgrade and validation, revert on reboot and on a power cycle, three
cold boots, Ethernet, WiFi station mode (WPA2), `hci0`, RTC, watchdog,
NPU inference (rknn-toolkit2 v2.3.2 examples), GPU rendering (`kmscube` on
HDMI at 4K), and thermals under load. Still untested: booting with no
module fitted.

UFS boot:

- Mainline U-Boot v2027.01-rc1 is built inside Buildroot
  (`images/u-boot-rockchip-spi.bin`, `uboot/ufs.fragment`), with the DDR
  TPL and BL31 blobs committed under `uboot/rkbin/`. Flashed once to the
  SPI NOR over maskrom; about 14.4 MiB of the NOR stays free.
- The U-Boot env is the first 128 KiB of GPT p1 (`env`), found by p1's
  unique GUID (`CONFIG_ENV_IS_IN_SCSI`), and the kernel loads use the SCSI
  device whose p1 has that GUID rather than assuming `scsi 0`.
  `scripts/check-env-config.sh` fails the build if fwup, the U-Boot
  fragment, `uboot.env`, the env image size and `fw_env.config` disagree on
  the env's GUID, size or offset. Single env copy: a torn
  `saveenv` falls back to the default env and an extlinux boot.
- New layout for the 4096-byte-sector module: env, bootfs (FAT), rootfs-a,
  rootfs-b, data (f2fs). `/mnt/boot` is gone; Linux never mounts the
  512-byte-BPB FAT bootfs.
- fwup's GPT writer is 512-only, so modules are written with
  `scripts/flash-ufs.sh` (`fwup -d file.img`, `tools/mk_ufs_image.py`, dd).
  Do not `fwup -d`/`mix burn` straight to the module. `expand-data` is
  unavailable; the image tool sizes `data` to the module. On-device OTA is
  unchanged.
- The global `nerves_fw_validated` is the only validation flag. U-Boot
  reverts on it and fwup-ops `validate` sets it. `complete` no longer writes
  `a.nerves_fw_validated`, and upgrade tasks clear both slots' per-slot copies.
  nerves_runtime reads a per-slot flag before the global one, so with a mix of
  the two, `firmware_valid?/0` could disagree with what U-Boot reverts on.
- The SD slot is unused. The `mmc0` alias half of the dts patch is now
  legacy (harmless); the watchdog half is still required.
- `fw_env.config` reads the env through `/dev/rootdisk0` at 1 MiB, the
  device fwup writes it through, so the two never see different page
  caches.
- Removed the committed v0.1.x `uboot/u-boot-rockchip-spi.bin` (env on SD,
  unable to find the UFS env, and named like the Buildroot-built image) and
  its `scripts/build-uboot.sh`; both remain at tag v0.1.1.
- HDMI EDID now reads: `linux/0002` sets the DDC SDA falling delay
  (`rockchip,sda-falling-delay-ns = <360>`). Without it EDID reads
  corrupted and only fallback modes up to 1080p were offered.
- The README no longer claims USB gadget ethernet: both dwc3 controllers
  are host-only in this device tree. The maskrom port is the upper USB 3.0
  Type-A port.
- CI: `.github/workflows/ci.yml` lints `nerves_defconfig`, shellchecks the
  scripts and runs the image-tool tests on every push and PR. A `v*` tag
  builds the system and attaches the artifact to the release.

Pin bumps:

- nerves_system_br 1.34.0 -> 1.35.3 (Buildroot 2026.05.x -> 2026.08.1),
  toolchain 15.3.0 -> 15.3.1, OTP 29.0.3 -> 29.1.2.
- Kernel: armbian `rk-6.1-rkr5.1` (6.1.115) -> `rk-6.1-rkr7.2` (6.1.172).
  rkr7.2 dropped `CONFIG_MALI_BIFROST` from `rockchip_linux_defconfig`, so
  `linux/rk3576.config` is now the only thing enabling Mali. Board dts
  patch is unchanged.
- libmali: g24p0-gbm -> `libmali-bifrost-g52-g29p1-gles.so` (JeffyCN/mirrors
  `libmali-next`), which matches the kernel's kbase DDK (g29p1-12eac0).
- aic8800: radxa-pkg release -7 -> -10; patch series grew from 25 to 29.
- librknnrt stays at 2.3.2: the rknpu driver is still 0.9.8, the proven pair.

## v0.1.1

Firmware validation fixes found during hardware testing:

- The ops.fw `validate` task no longer writes `upgrade_available`/
  `bootcount` (U-Boot bootcount-feature variables this system doesn't
  use). nerves_runtime's `firmware_validation_status/0` consults
  `upgrade_available` before `nerves_fw_validated`, so a stale value
  made unvalidated firmware self-report as validated while U-Boot's
  revert logic (which reads `nerves_fw_validated`) would still revert
  it.
- Upgrade and validate tasks now unset those variables, so boards that
  ran the v0.1.0 ops.fw self-heal on their next upgrade.
- Docs: clarified SD-vs-SPI boot roles, the RTC battery connector, and
  added a pointer to the experimental mainline-kernel branch.

## v0.1.0

Initial release. Verified on hardware 2026-07-26: full boot on the factory
(Radxa) SPI bootloader via the extlinux path, all subsystem checks passing
(ethernet, onboard WiFi/BT, GPU, HDMI, watchdog, RTC, audio, app
partition, env).

Hardware support at release:

- Boot: mainline U-Boot v2026.01 (`rock-4d-rk3576_defconfig` + rkbin DDR
  init/BL31) in the onboard SPI NOR — the ROCK 4D boot ROM cannot boot from
  SD, so the SPI flash step is one-time provisioning (see `uboot/README.md`).
  Nerves U-Boot-environment A/B slots on the SD card with automatic revert,
  delta firmware updates (fwup >= 1.12.0 on device), extlinux fallback path.
- Kernel: armbian/linux-rockchip `rk-6.1-rkr5.1` pinned by commit SHA,
  in-tree `rk3576-rock-4d-spi` device tree, `rockchip_linux_defconfig` +
  Nerves fragment. One board dts patch
  (`linux/0001`): enable the watchdog for nerves_heart, and alias `mmc0`
  to the SD card so it enumerates as `/dev/mmcblk0` (the vendor dtsi
  aliases mmc0 to the disabled eMMC).
- Ethernet: GbE on gmac0 with RTL8211F PHY (`CONFIG_REALTEK_PHY` added on
  top of the vendor defconfig, which lacks it).
- Display: HDMI on VOP with the framebuffer console enabled; Mali G52 MC3
  via vendor kmod + libmali (EGL/GLES/GBM), kmscube smoke test. No UI
  toolkit ships in the system — the application brings its own DRM/KMS
  stack; eudev + libinput for USB input.
- Audio: ES8388 codec (headphone jack) and HDMI audio via ALSA.
- SPI NOR exposed as the `loader` mtd + flashcp for on-device bootloader
  updates.
- Watchdog-backed heart, HYM8563 RTC, USB3/USB2 hosts, USB gadget ethernet,
  f2fs application partition.

- WiFi/BT: onboard Quectel FCU760K (AIC8800D80, USB) via the out-of-tree
  radxa-pkg/aic8800 driver + firmware (`package/aic8800`, Radxa's full
  patch series applied); wlan0 + BlueZ hci0, modalias-autoloaded.

- NPU: librknnrt 2.3.2 runtime and C headers matching the in-kernel
  RKNPU driver (0.9.8); models are built on the host with rknn-toolkit2.

Not yet supported: PCIe/NVMe (untested), UFS modules, MIPI DSI/CSI.
