# Changelog

## v0.3.1

Dependency refresh. CI ran a full Buildroot build of the dependency-update
branch (VERSION was still 0.3.0), not of the tagged release. Linux 7.3.11
booted on one NVMe Q6A by OTA (see "Validated" below).

* Linux 7.3.8 → 7.3.11. The four `patches/linux` patches apply at
  `--fuzz=0` with no offsets, and none of the files they touch changed
  between the two tarballs.
* `aic8800` and `aic8800-firmware` → radxa-pkg/aic8800 `d0b8883`, the commit
  of deb release `-12`. Nothing under `src/` or `debian/patches/` changed
  from `5a7b23b`; the commits only add the release changelog, a man-page
  step in the Makefile, a `dh_dkms` version override in `debian/rules` and CI
  files.
* `dragon-q6a-firmware` → hexagon-dsp-binaries `f37e223`. The CDSP
  `c3-00134` and ADSP `c9-00028` directories this recipe installs and the
  three license files are byte-identical to `2113cae`; only other boards'
  files and tooling changed, and the tarball grew to about 860 MB.
* `earmark_parser` 1.4.46 → 1.4.49 (docs-only transitive dependency) and
  `softprops/action-gh-release` 3.0.5 → 3.1.1 in the release job.

Validated: firmware built locally from `main` (the merged dependency update)
through the nerves_system_vagus product layer and the vagus application, then
installed by OTA (`fwup` upgrade over SSH) from a 7.3.8 system onto one NVMe
Q6A on 2026-12-28. The board came back on the new slot, the slot was
validated and the containers started, Home Assistant Core among them.

* A before/after inventory (sound cards, devfreq, RTC, watchdog, thermal
  zones, network interfaces, block devices, DRM, PCI, USB, hwmon, Bluetooth,
  loaded modules) was identical to the 7.3.8 system's. Ethernet was up. With
  aic8800 `d0b8883` the `wlan0` device and Bluetooth `hci0` were present and
  the aic8800 modules loaded.
* The kernel log had one line not in the 7.3.8 capture:
  `Bluetooth: hci0: Opcode 0x2013 failed: -38`.
* `fastrpc_test -a v68` (fastrpc 1.0.10) passed 3/3 on the CDSP under 7.3.11
  (2026-12-28).

Not re-run on 7.3.11: the A/B revert, the watchdog gate, a UFS-module boot,
the Venus decode smoke test, the QAIRT HTP run, WiFi STA association (the
bench board is on Ethernet), off-board BLE advertising, the BLE
scan/advertise/WiFi coexistence soak, and a fresh flash. Their proofs in
docs/validation.md stay dated on the kernel they were last run on, and this
release changes no row of that file, the fastrpc one (v1.0.8, last run on
7.2.10) included. GRUB is not replaced by an OTA.

## v0.3.0

Built in full and booted on one NVMe Q6A by OTA, through the
nerves_system_vagus product layer (vagus 0.18.0); measurements are under
"Measured" below and in docs/validation.md. GRUB 2.16 is shipped but not
boot-tested.

* `nerves_system_br` 1.35.5 → 1.36.1: Buildroot 2026.08.2 → 2026.11 and
  Erlang/OTP 29.1.3 → 29.2 (erts 17.1.3). Against the Nerves-patched 2026.11 tree every
  `BR2_` symbol in `nerves_defconfig` exists, none is in `Config.in.legacy`,
  and the defconfig resolves with every requested value kept. The resolved
  config differs from 2026.08.2's only by symbols that default on
  (`LIBOPENSSL_ENABLE_TLS_DEPRECATED_EC`, two `*_ARCH_SUPPORTS` helpers).
  `BR2_aarch64=y` is now Buildroot's default architecture and stays set
  explicitly. The external toolchain is still declared GCC 15 / headers
  6.0; 2026.11 adds GCC 16 and 7.2/7.3 headers as choices, none selected.
  CI and `.tool-versions` move to OTP 29.2 and Elixir 1.20.5.
* Enabled packages that change version in Buildroot 2026.11: GRUB 2.14 →
  2.16, linux-firmware 20260810 → 20261019, libopenssl 3.6.5 → 3.5.10
  (Buildroot moved back to the 3.5 series), libp11 0.4.18 → 0.4.20 and
  libconfuse 3.3 → 3.4. Nothing else this system enables changes version
  (busybox 1.38.0, wpa_supplicant 2.12, e2fsprogs, alsa-utils, fwup 1.17.2
  and the Nerves packages are as before).
  * GRUB: every module in `BR2_TARGET_GRUB2_BUILTIN_MODULES_EFI` still
    exists in 2.16. The native NVMe disk driver 2.16 adds is not built for
    arm64-efi. Buildroot reverts 2.16's 4 GB limit on arm64 EFI allocations,
    so allocation behaves as in 2.14. `grub.cfg` is unchanged.
  * linux-firmware: every file `dragon-q6a-firmware` installs, including the
    two license files its `legal-info` hook copies, exists at the same path
    and is byte-identical in 20261019, so the CDSP matched-pair check is
    unaffected. The RTL87XX BT set gains the rtl8761cu files.
  * The busybox modalias patch applies at `--fuzz=0` after Buildroot's own
    busybox patches, and busybox master still truncates modalias names at the
    first dot, so the patch stays.
* `fastrpc` 1.0.8 → 1.0.10. 1.0.9 and 1.0.10 add dynamic domain discovery
  (a watcher thread and `/dev/fastrpc-*` scan), per-domain hash tables
  instead of fixed session arrays, validation of DSP-supplied buffer lengths,
  and `dspqueue.h` as an installed header. `dsprpcd` now exits without
  restarting on `EBUSY` or an unsupported domain, so the supervising app sees
  the exit ([docs/dsp-supervision.md](docs/dsp-supervision.md)). The legacy
  `cdsp` domain still opens `/dev/fastrpc-cdsp-secure` first, the library is
  still `libcdsprpc.so`, the search-path patch still applies, and the new
  sources have no new dependency; the changed C files pass a `gcc` syntax
  check on the host.
* `aic8800` and `aic8800-firmware` → radxa-pkg/aic8800 `5a7b23b`, from the
  untagged commit after deb release `-11`. The newest release lacks
  `fix-linux-7.3-usb-firmware-init-fs.patch`: Linux 7.3 roots kernel threads
  at nullfs, so the vendor loader's `filp_open("/lib/firmware/...")` fails
  when the probe runs in a kthread, and `d13d079` carries no fix. That would
  leave `wlan0` and Bluetooth without firmware on 7.3.x; it is read from the
  source and the 7.3.8 tree and has not been observed on hardware. All 32
  replayed patches apply at `--fuzz=0`; the series gained six (a 6.12 and a
  7.4 build fix, the sprintf overlap fix, device IDs, an AIC8800DC variant fix
  and the init-fs fix). The new patch cannot apply to the CRLF
  `aicbluetooth.c`, so that one file is converted to LF before the replay;
  the two skipped patches are unchanged and stay skipped. In the full build
  against the 7.3.8 tree the three modules link with vermagic 7.3.8, `aic_btusb` still registers a BlueZ HCI
  (`CONFIG_BLUEDROID` 0), and `aic_load_fw` and `aic8800_fdrv` reference
  `userspace_init_fs` where the `d13d079` modules do not. The firmware
  directory is unchanged. On the board every firmware file uploads without
  failure; see "Measured".
* `dragon-q6a-firmware` stays at hexagon-dsp-binaries `2113cae`. Between it
  and the current head the CDSP and ADSP directories this recipe installs
  and the three license files are byte-identical; only other boards' files
  changed, and the tarball grew by about 170 MB.

### Measured

On 2026-12-13, one Dragon Q6A booted from NVMe, updated by OTA to a build of
this branch with the vagus 0.18.0 product layer. The full Buildroot 2026.11
build succeeded on the first attempt with no fixes.

* Built: kernel 7.3.8, GRUB 2.16 (`bootaa64.efi`, 892,928 bytes),
  linux-firmware 20261019, fastrpc 1.0.10, busybox 1.38.0, OpenSSL 3.5.10,
  OTP 29.2 (erts 17.1.3), wpa_supplicant 2.12, fwup 1.17.2. `aic8800_fdrv.ko`
  and `aic_load_fw.ko` reference `userspace_init_fs`, which the kernel
  exports GPL.
* Booted: firmware validated, kernel 7.3.8. `:crypto.info_lib()` reports
  OpenSSL 3.5.10, verified TLS 1.3 HTTPS requests succeed, and the supported
  curve, cipher and hash counts (87/51/19) match the previous build.
* WiFi/BT: all aic8800 firmware files upload without failure, `wlan0` and
  `hci0` are present, and a scan returns 11 access points including WPA2 and
  WPA3-SAE networks. The kernel err/warn messages in dmesg are the same set
  as on the previous build, including the existing
  `aic_load_fw ... probe ... failed with error -1` lines.
* DSP: the adsp and cdsp remoteprocs run; `/dev/fastrpc-adsp`, `-cdsp` and
  `-cdsp-secure` and the unsuffixed `libcdsprpc.so` are present;
  `fastrpc_test` reports all applicable tests passed (run on the new build
  only, with no baseline run on the old one).
* GPU: `/dev/dri/renderD128` is present.

Not tested:

* **GRUB 2.16 booting.** An OTA does not rewrite `bootaa64.efi` (only the
  `complete` task does) and no fresh flash was done, so the board booted
  through the GRUB already on its disk. 2.16 is shipped on that basis
  by decision of the maintainer.
* WiFi association (no network was configured on the board) and Bluetooth
  beyond the controller being present.
* The fastrpc daemons. None runs on the idle board, so 1.0.10's
  exit-instead-of-retry behaviour was not exercised, and no QNN workload
  was run.
* Rendering on the GPU.
* Anything beyond a 10-minute soak.

## v0.2.0

* Linux 7.3.8 and nerves_system_br 1.35.5 booted on an NVMe Q6A by A/B OTA
  from 7.2.10 and validated; revert to the 7.2.10 slot and back both worked.
  Only `1dfa000.crypto` (QCE) lost its driver. NPU benchmark p50 41.8-42.7 ms
  against 42.7-43.2 ms on 7.2.10. Not re-measured: hardware video decode, GPU,
  WiFi association, UFS boot. Details in docs/validation.md.
* Kernel config: drop the dead legacy-iptables requests (`IP_NF_*`,
  `IP6_NF_*`) and `CMA_SIZE_MBYTES`. The product is nftables-only and this
  board has never run with CMA or the legacy iptables tables, so none of
  them took effect. `NETFILTER_XTABLES` is now set explicitly (the legacy
  `IP_NF_IPTABLES` select used to supply it) so the existing xt match
  modules still build, and `NETFILTER_XT_TARGET_CHECKSUM` (hidden without
  `IP_NF_MANGLE` or `NFT_COMPAT`) is dropped. The only resolved-config
  change is the bare `IP_NF_IPTABLES`/`IP6_NF_IPTABLES` frontends and
  `NF_LOG_IPV6` turning off.
* `nerves_system_br` 1.35.3 → 1.35.5: Buildroot 2026.08.1 → 2026.08.2,
  Erlang/OTP 29.1.2 → 29.1.3 and fwup 1.17.2. No package this system
  enables changes version in Buildroot 2026.08.2, and the busybox modalias
  patch still applies to its busybox 1.38.0. CI and `.tool-versions` move
  to OTP 29.1.3 to match the target.
* **Linux 7.2.10 → 7.3.8** (7.2.y is end of life). `linux-7.2.defconfig`
  is renamed `linux-7.3.defconfig`. Resolved against 7.3.8, the config
  differs from the 7.2.10 one only in these symbols:
  * `CRYPTO_DEV_QCOM_RNG` is renamed `HW_RANDOM_QCOM` (still `m`; it binds
    the SoC's `qcom,trng` node).
  * `CRYPTO_DEV_QCE` is dropped: 7.3 marks it `BROKEN`, so the crypto
    engine at `1dfa000` has no driver. The kernel's AES/SHA users fall back
    to the ARMv8 Crypto Extensions drivers that were already built in.
  * New 7.3 default-on drivers that nothing on this board binds are turned
    off: clock, pinctrl and interconnect drivers for other Qualcomm SoCs
    (Glymur, Hawi, Maili, Nord, Shikra, SC7180, SDM660, SM4450/6125/6375/
    7150/8150/8350/8450, QDU1000), the sc7280 LPASS clock controller (its
    node is `reserved`), the OP-TEE PAS backend, a Moxa PCIe serial driver,
    three other-core errata and three empty vendor gates.
  * The rest are renamed or internal symbols with the same effect
    (`PROC_SYSCTL` → `SYSCTL`, `ARM64_WORKAROUND_REPEAT_TLBI` →
    `_SYNC`), the new `QCOM_PAS` layer that SCM now registers into, and
    library selects.
  `TRANSPARENT_HUGEPAGE` stays unset.
* Kernel patches: all four are still needed and now apply at `--fuzz=0`
  with no offset. `0002-*` was regenerated because 7.3's board DTS adds an
  `&ipa` override next to its `&ice` hunk. The others changed only in hunk
  offsets.
* Devicetree: no node changes its compatible or status between the 7.2.10
  and 7.3.8 DTBs. 7.3 moves the PCIe PHY, PERST# (`perst-gpios` →
  `reset-gpios`) and WAKE# from the host bridges to their root-port nodes,
  shrinks the PDC register window to 64 KiB, adds an SCM minidump SRAM
  region and coresight `label`s, and marks the (disabled) IPA's GSI as
  self-loaded.
* **Build without `CONFIG_TRANSPARENT_HUGEPAGE`.** Since Linux 6.16, ext4
  backs regular files with large folios when THP is built, and an mmap write
  fault dirties the whole folio, so a one-byte store wrote back 16 KB-2 MB
  instead of 4 KB (~100x flash write amplification for journald-style
  workloads). The sysfs `madvise` policy doesn't gate file large folios, only
  the build option does. Nothing is lost: ERTS never madvises hugepages on
  arm (otp PR #8702), so BEAM got no huge pages under `madvise` anyway.

## v0.1.0

The package is `nerves_system_dragon_q6a`, named for the board and matching
the fwup platform `dragon_q6a`.

Initial release, extracted from bbangert/nerves_system_vagus `dragon_q6a/`
at 30129cf (its v0.7.0 line: nerves_system_br 1.35.3 / Buildroot 2026.08.1 /
Erlang/OTP 29.1.2 / toolchain 15.3.1 / Linux 7.2.10 + 4 patches) as a
product-neutral board system: mainline kernel with the in-tree Dragon Q6A
devicetree, EDK2 UEFI → GRUB2 arm64-efi boot with A/B squashfs slots on NVMe
or UFS, the onboard AIC8800D80 WiFi/BT driver and firmware, wpa_supplicant
and wireless-regdb, the Realtek USB BT dongle firmware, the Hexagon NPU/DSP
userland (fastrpc, the matched CDSP/ADSP firmware set, udev rules), the
Adreno render node, the hardware-debug kernel fragment, `tools/mk_ufs_image.py`
and the EDL flashing runbook (`docs/flashing.md`).

* `external.mk`, `post-build.sh` and `post-createfs.sh` locate this system's
  files relative to themselves, so it also works vendored under a product's
  `base/` directory. `post-build.sh` prefers a `grub.cfg` next to the
  product's `nerves_defconfig`.

Not carried over (product layer, see nerves_system_vagus): BlueZ + D-Bus
userland and `/etc/bluetooth/main.conf`; the podman container stack (crun,
netavark, podman, conmon, catatonit, containers-image-config, nftables,
util-linux); nfs-utils; the `linux-bluetooth.config`,
`linux-containers.config` and `linux-memory.config` kernel fragments;
`/etc/sysctl.conf`; the configfs and cgroup2 mounts in `erlinit.config`; and
the `/etc/resolv.conf` → `/run/resolv.conf` symlink. `grub.cfg` keeps
`cgroup_no_v1=all cgroup_enable=memory`, which is harmless without them.

Layered back under nerves_system_vagus `dragon_q6a` it is build-identical to
v0.7.0 (resolved Buildroot and kernel `.config`s), so the hardware proofs
carry over. Those proofs were taken on the nerves_system_br 1.34.4 /
toolchain 15.3.0 line; see `docs/validation.md`.

## History (as nerves_system_vagus dragon_q6a)

Headings are that target's `VERSION`; repo tags there could differ, and an
entry names its repo tag where it does.

### v0.7.0

Repo tag v0.8.0. nerves_system_br and toolchain update. No kernel or
configuration change on this target. Build-proof only so far: hardware
validation is pending.

* `nerves_system_br` 1.34.4 → 1.35.3: Buildroot 2026.05.2 → 2026.08.1 and
  Erlang/OTP 29.0.6 → 29.1.2. The Buildroot move makes GCC 15 the default
  and brings go 1.26.6 and linux-firmware 20260410 → 20260810. The target
  libc is still the toolchain's glibc 2.43: Buildroot's glibc bump applies
  only to its internal toolchain, not to the external one this uses.
* Toolchain `nerves_toolchain_aarch64_nerves_linux_gnu` 15.3.0 → 15.3.1.

### v0.6.1

Repo tag v0.7.0.

Adreno GPU render node (`/dev/dri/renderD128`) on an unattended boot. No GPU
userspace (Mesa) is shipped, so nothing renders yet.

* **Adreno GPU render node** — `CONFIG_DRIVER_DEFERRED_PROBE_TIMEOUT=60`: the
  GPU SMMU waits on gpucc-sc7280, a module nerves_uevent loads after Erlang
  starts; the 10 s default gave up (-110) and arm-smmu cannot be rebound.
  Also clears the dwc3/cpufreq deferred-probe noise at boot.
* **`/etc/modprobe.d/msm.conf` with `separate_gpu_kms=1`** — the DTS leaves
  mdss disabled, so without it msm parks the GPU as a component waiting for a
  KMS master; now `/dev/dri/card0` + `renderD128` (GPU only) appear on boot
  and a660 SQE/GMU firmware loads on first open.
* **busybox patch: modprobe keeps dots in modalias names**
  (`br-patches/busybox/`, via `BR2_GLOBAL_PATCH_DIR`) — busybox cut the
  requested name at the first `.`, so `qcom,adreno-635.0` never matched and
  msm never autoloaded; affects any devicetree compatible with a version dot.

### v0.6.0

Hardware-debug device classes for the agent-dev-board flavor of Vagus, which
runs hardware tasks in containers: a container brings its own userland, but
only the host kernel can expose a probe, dongle or bus as a device.

* **New kernel fragment `linux-hwdebug.config`** (shared, synced): hidraw and
  hiddev (CMSIS-DAP/DAPLink probes), USB serial `generic`, `simple`, CH341 and
  PL2303, usbmon, USB/IP host, gs_usb and slcan CAN dongles, knfsd (v3 and v4),
  the configfs HID gadget function, IEEE 802.15.4, USB-to-I2C bridges
  (`i2c-tiny-usb`, MCP2221), netem, RNDIS host, and the GPIO cdev v1 ABI.
  Every `depends on` prerequisite is listed explicitly. rootfs +2.5 MiB.
* **nfs-utils with `rpc.nfsd`, `rpc.mountd`, `exportfs` and rpcbind** so a
  target can boot `nfsroot` from the board; nothing starts them (no init
  scripts under `BR2_INIT_NONE`). nfs-utils selects a system libsqlite3.
* The usbip userland is **not** included: Buildroot's package depends on
  udev, which this system does not ship. The `usbip-core`/`usbip-host`
  modules are present; `usbipd` runs from a privileged container.

### v0.5.0

podman replaces balenaEngine as the container engine, and nftables replaces
iptables. Build-proof only so far: the device gates (migration from
balenaEngine, A/B revert, reboots) run with the Vagus release that switches
to podman.

* **podman 6.1.4 replaces balenaEngine v25.0.14.** The image ships podman
  (rootful, built without systemd), netavark 2.1.0 (nftables driver; no
  aardvark-dns, so container DNS is off), crun 1.30.1, Buildroot's conmon
  2.1.8 and catatonit 0.2.1, and Buildroot's containers-image-config
  (`policy.json` accepts any image; `registries.conf` searches only
  `docker.io` for short names). The recipes live in `shared/package/` and
  `make sync` copies them here. **Breaking:** `balena-engine*`, its socket
  and the `balena-engine` system user are gone; this system needs a Vagus
  that drives podman.
* `/etc/containers/containers.conf` and `storage.conf` are baked in:
  graphroot `/root/containers/storage`, runroot `/run/containers/storage`,
  `transient_store = true`, the events file at
  `/run/libpod/events/events.log` (4 MiB cap), and the frugal pull settings
  (one layer at a time, spool under the graphroot). Vagus overrides the
  per-board settings at boot through `CONTAINERS_CONF_OVERRIDE`.
* **nftables.** The container kernel fragment gains `NF_TABLES`,
  `NF_TABLES_INET`, `NF_CONNTRACK_MARK`, `NFT_CT`, `NFT_NAT`, `NFT_MASQ` and
  `NFT_FIB_IPV4`/`IPV6`/`INET`, plus the namespace, cgroup and POSIX mqueue
  symbols balenaEngine's kernel fixups used to set. `nft` (with JSON) is in
  the image.
* **iptables removed.** The userland (`iptables-legacy`, `/usr/lib/xtables`,
  `libxtables`, `libip4tc`, `libip6tc`) and the legacy xtables kernel
  symbols (`NETFILTER_XTABLES_LEGACY`, `IP_NF_*`, `IP6_NF_*`,
  `NETFILTER_XT_NAT`, `NETFILTER_XT_TARGET_MASQUERADE`,
  `NETFILTER_XT_MARK`) are gone. **Breaking** for anything that runs
  `iptables`.
* util-linux is now enabled in the defconfig rather than through
  balenaEngine's selects: `mount`, `swapon`, `mkswap`, `mountpoint` and
  `pivot_root` stay, and `nsenter` is added. `cgroupfs-mount` is gone.

### v0.4.0

Kernel 7.2, and with it the onboard radio driver, fastrpc, balenaEngine and
`nerves_system_br`. Validated on hardware 2026-10-12 on a UFS and an NVMe
board: OTA from 0.3.3, A/B revert, ethernet, watchdog, `fastrpc_test` 3/3,
Venus decode, `aplay` without error (output not listened to), USB3, WiFi and
BLE scan, PoE fan, and the container stack. Not re-run: WiFi association, BLE
advertising/GATT, and the QAIRT host recipe.

* **Kernel 7.1.4 → 7.2.10.** 7.1 reached end of life with 7.1.13
  (2026-09-02); 7.2 is the only maintained 7.x line.
  `linux-7.1.defconfig` is renamed `linux-7.2.defconfig`. The four carried
  patches apply at `--fuzz=0` with no offset, and none of their changes is
  in mainline v7.2.10.
* 55 symbols that 7.2 turns on by default are disabled: 48 TLMM pinctrl
  drivers for other Qualcomm SoCs (≈ 1.45 MB resident), an IPQ clock
  controller, two X1P42100 clock modules, a Cadence USB PCI module, two
  errata for cores this SoC lacks, and the Alibaba NIC vendor gate. No
  devicetree node on this board binds to any of them.
* `CONFIG_VIDEO_QCOM_IRIS` is disabled so the Venus driver keeps the codec: 7.2
  would otherwise hand the `qcom,sc7280-venus` node to iris, which does not
  probe here.
* The Venus nodes come up in the other order than on 7.1.4: the decoder is
  `/dev/video1` and the encoder `/dev/video0`. The numbering follows module
  load order; select a node by `/sys/class/video4linux/*/name`
  (`qcom-venus-decoder` / `qcom-venus-encoder`).
* `aic8800` + `aic8800-firmware` → radxa-pkg/aic8800 `d13d079` (deb
  `5.0+git20260123.5f7be68d-9`). The previous pin (`6e07604`, deb `-7`) has
  no build support past 7.1. 26 of the 28 debian patches are replayed; the
  same two CRLF-blocked patches stay skipped.
* **fastrpc v1.0.4 → v1.0.8** (a use-after-free in session teardown, missing
  unlocks on failure paths, input validation in the remote API entry
  points). **The daemons (`adsprpcd`, `cdsprpcd`, `sdsprpcd`, `gdsprpcd`)
  move from `/usr/bin` to `/usr/sbin`.** Both are on erlinit's default
  `PATH`, so bare names still resolve; anything that spawns them by
  absolute path has to follow. New: `/usr/bin/fastrpc-healthcheck`.
  Upstream now also installs `/lib/udev/rules.d/60-fastrpc.rules` and
  `/usr/lib/sysusers.d/fastrpc.conf`; both are inert under Nerves, and
  where udev does run the overlay's `99-qcom-ai.rules` sorts later, so its
  `MODE="0666"` is still the one that applies.
* balenaEngine `d7af640` → `338143c` (still v25.0.14; the commit
  meta-balena pins). The one source change: volume options are saved with an
  atomic write, so a power cut can no longer leave a truncated `opts.json`
  that stops the daemon starting.
* `nerves_system_br` 1.34.0 → 1.34.4: Buildroot 2026.05 → 2026.05.2 and
  Erlang/OTP 29.0.2 → 29.0.6, both security updates. The Buildroot move
  includes wpa_supplicant 2.11 → 2.12, OpenSSL 3.6.2 → 3.6.3, expat 2.8.1
  → 2.8.3 and GLib 2.86.5 → 2.88.3. GRUB (2.12), fwup (1.16.0) and the
  toolchain (15.3.0) are unchanged.
* Patch `0003` header corrected: commit `3929d18a1aaa` is from Radxa's
  kernel tree, not mainline (the v0.3.0 entry below calls it upstream).

### v0.3.3

Repo tag v0.3.4.

Kernel memory tuning, shared across all 11 targets via a new
`shared/linux-memory.config` fragment, plus a THP fix measured on this board.
Kernel-config change on a previously-working board — the merged `.config` is
audited (every fragment symbol grepped for both an rpi 6.18 build and this
7.1 build) and the existing capability smoke set is re-run on device before
the tag. Closes #18 (kernel half).

* **THP `always` → `madvise`: measured 536 MB of a 974 MB BEAM (`beam.smp`)
  RSS was AnonHugePages padding.** A live switch to madvise + add-on restart
  took AnonHugePages to 0. `madvise` rather than `never` because ERTS never
  madvises hugepages on arm (otp PR #8702), so BEAM gets zero huge pages
  while legitimate madvise callers still get them.
* **`CONFIG_PANIC_TIMEOUT` was unset here, i.e. 0: a kernel panic hung
  forever.** The shared fragment sets 10 (matches the rpi trees; HAOS uses
  5), so a panicked board now reboots on its own.
* New `shared/linux-memory.config` fragment (synced to all 11 targets)
  builds in `SWAP`, `PSI` (+ `/proc/pressure/*` live), `LRU_GEN` +
  `LRU_GEN_ENABLED` (MGLRU on by default, with a runtime kill switch at
  `/sys/kernel/mm/lru_gen/enabled`), `ZSMALLOC`, `ZRAM` + LZ4 backend, and
  `ZSWAP` + LZ4 default compressor. `ZSWAP_DEFAULT_ON` is deliberately left
  off: which backend is active is a runtime decision — the upcoming
  `Vagus.Host.Swap` (vagus 0.9.0) picks zram on SD/eMMC boards or a `/data`
  swapfile + zswap on UFS/NVMe boards, and zswap in front of zram would
  double-compress. Until that release ships, this is a build-only change —
  nothing activates swap, and behaviour is otherwise unchanged apart from
  THP, `PANIC_TIMEOUT`, squashfs decompression, and `dirty_bytes`.
  `BLK_DEV_RAM` is off (Nerves boots squashfs directly; the 16 default
  ramdisk devices were dead weight).
* Dead-symbol prune on this defconfig: `NUMA`/`NUMA_BALANCING`,
  `MEMORY_HOTPLUG`/`MEMORY_HOTREMOVE`, `HUGETLBFS`/`CGROUP_HUGETLB`,
  `VIRTIO_BALLOON`, and `KALLSYMS_ALL` removed — single-node SoC, bare
  metal, no hugetlbfs consumer. Audited and kept: `PERF_EVENTS` (implied by
  `CONFIG_PROFILING=y` already in this defconfig; `CGROUP_PERF` and the BPF
  tracing paths hang off it, and it costs nothing at rest) and `KSM`
  (inert — nothing on this board madvises `MERGEABLE`).
* `SQUASHFS_FILE_DIRECT` + `SQUASHFS_COMPILE_DECOMP_MULTI_PERCPU` added — the unset
  default (`FILE_CACHE` + `DECOMP_SINGLE`) serialises rootfs decompression
  on one core; the rpi and HAOS kernels both build direct + per-CPU.
* `shared/sysctl.conf` is now the canonical overlay file, synced into every
  target's `rootfs_overlay/etc/` (`make sync`/`make check` cover it, so the
  8 previously-dormant targets get it for the first time). Adds
  `vm.dirty_background_bytes = 16 MiB` and `vm.dirty_bytes = 64 MiB` in
  place of the 10/20 % ratio defaults: on this board's RAM the ratio lets
  ~2.4 GB of dirty pages pile up before a flush stalls everything; on a
  1 GB Pi the same ratio risks SD-card write storms. `vm.swappiness` is
  removed — it depends on the backing (150 on zram boards, 10 on
  swapfile+zswap boards) and is now set at runtime by `Vagus.Host.Swap`.

### v0.3.2

Repo tag v0.3.3.

fwup metadata fix (PR #17) closing a latent data-loss bug in the
application-partition mount check, plus hardening against build-environment
overrides.

* **`NERVES_FW_APPLICATION_PART0_TARGET` corrected from `/data` (a rootfs
  symlink to `root`) to the canonical `/root`**, exactly as reported in
  `/proc/mounts`. nerves_runtime's Init compares that string literally
  against `/proc/mounts` to decide whether the app partition is mounted;
  with the alias it concluded `:unmounted` on every boot and ran
  `mkfs.ext4 -F` against the live, mounted data partition each boot -- only
  mkfs's own refusal to format a mounted device prevented data loss.
  erlinit still mounts via the `/data` alias; on-disk layout and
  application `/data` paths are unchanged.
* Layout/identity fwup keys (devpath, part0 devpath/fstype/target, platform,
  architecture) hardened to `define!()` so environment variables can't
  silently override them -- fwup's plain `define()` loses to any exported
  env var of the same name.

### v0.3.1

Radxa 25W PoE+ HAT fan support (kernel-automatic, both storage variants),
and a critical fix for fresh flashes.

* **fwup.conf now writes `nerves_fw_validated`** (complete: slot A = 1;
  upgrades: new slot 1 / other slot 0, mirroring rpi3_64). Without it,
  nerves_runtime 0.13.13's StartupGuard reads validation status `:unknown`
  on any freshly complete-flashed board, its heart-callback time bomb never
  clears, and **the board reboot-cycles every ~15 minutes** ("Rebooting in
  11 minutes if unfixed"). Boards OTA'd from older firmware carried a
  legacy global `nerves_fw_validated=1` and never hit this. Field fix for
  an affected board: `Nerves.Runtime.validate_firmware()` once.

* `patches/linux/0004`: two-state `gpio-fan` on GPIO_56 (header pin 33 --
  the HAT's fan-control line; ACTIVE_LOW, the HAT's Q8 inverter makes
  pin-low = fan on) bound to the `cpuss0` thermal zone: on at 60C, off at
  50C. `spi14` is disabled -- its `qup16` pin group owns GPIO_56 and
  Qualcomm's strict pinmux cannot share it (this is why runtime GPIO
  requests for the pin returned EINVAL).
* `CONFIG_SENSORS_GPIO_FAN` m -> y (no module-load dependency for a
  thermal safety device).

### v0.3.0

UFS storage support, device-proven end to end (128 GB module: provisioning,
EDL flash, boot, ethernet, /data at full module size on first boot, A/B OTA
cycle). The same firmware is built to boot from NVMe or UFS; the UFS path is
device-proven in this release, while NVMe re-validation of this exact build
(shared DTB — expect a clean ufshcd probe-failure without a module; GRUB's
`$root`-derived boot disk) is pending that board's next update.

* Kernel: board DTS enables `ufs_mem_hc`/`ufs_mem_phy` (HS-Gear-4 Rate-A,
  ICE off; from Armbian's qcs6490 series) + cherry-pick of upstream
  `3929d18a1aaa` — 7.1's sc7280 HS-G4 PHY init table lacks the PCS writes
  needed for link-up. The DTB is shared with the NVMe variant: with no UFS
  module fitted, ufshcd probes and fails cleanly.
* `tools/mk_ufs_image.py` ("Fork A"): no separate `_4096` fwup config — the
  `.fw` and every on-device path are identical across storage variants; only
  the EDL disk image's GPT is regenerated for 4096-byte LBAs, with `/data`
  sized to the module at generation time. On-device `expand-data` is
  PROHIBITED on UFS boards (fwup's GPT math is 512-LBA-only).
* GRUB: `regexp` added to the builtin modules; grub.cfg derives the boot
  disk from `$root` instead of hardcoding `hd0` (the UFS board enumerates
  as hd2 behind the SPI NOR's GPT — the hardcode left it at the `grub>`
  prompt).
* docs/dragon-q6a-flashing.md: full UFS runbook — one-time LUN provisioning
  for blank modules (armbian/qcombin XML), capacity probing, two-piece
  flash flow, first-boot differences.

### v0.2.0

Container runtime support, bringing this board to rpi3_64 parity as a Vagus
target. Kernel-config change on a previously-working board — the merged
`.config` audit and the existing capability smoke set (fastrpc, Venus, USB3,
`wlan0`/`hci0`, A/B OTA) are both re-run as part of bring-up.

* `package/vagus-balena-engine` — balenaEngine v25.0.14 built with the
  `seccomp` tag, a byte-for-byte copy of rpi3_64's target-local package (the
  recipe is arch- and kernel-agnostic; both boards share the aarch64
  toolchain and `nerves_system_br` 1.34.0). Enabled with
  `BR2_PACKAGE_VAGUS_BALENA_ENGINE=y` + `BR2_PACKAGE_LIBSECCOMP=y`.
* `linux-containers.config` — the container/NAT kernel fragment (overlayfs,
  cgroup controllers, netfilter/legacy-iptables/NAT, bridge/veth, seccomp,
  `CGROUP_BPF`) is now a **shared** fragment (`shared/`, `make sync`,
  drift-checked by `make check`) rather than an rpi3_64-local file, and is
  wired into this board's `BR2_LINUX_KERNEL_CONFIG_FRAGMENT_FILES`. The dead
  `CONFIG_NF_NAT_IPV4` line was dropped in the move (not a symbol in either
  kernel tree).
* cgroup v2: `erlinit.config` now mounts `cgroup2` on `/sys/fs/cgroup` and
  `configfs` on `/sys/kernel/config`, and **both** GRUB slots pass
  `cgroup_no_v1=all cgroup_enable=memory`. This board previously had no
  cgroup mount of any kind; the engine daemon cannot start without it.
* `/etc/resolv.conf` is now a symlink to `/run/resolv.conf` (matching
  rpi3_64) instead of the skeleton's `../tmp/resolv.conf`, so the engine
  daemon and containers read the resolver config Vagus writes.
* `mix.exs`: `linux-containers.config` added to `package_files()` so the
  fragment is part of the Nerves artifact checksum.
* `rootfs_overlay/etc/sysctl.conf`: corrected the inherited swappiness
  rationale, which described a 1 GB Pi with a swapfile. The value stays at
  10; it is inert on this board (no swap device configured).

This is also the first tagged release of this target (`VERSION` 0.1.0 below
was never tagged), so it is where the work that landed between the initial
target and the container runtime first shipped:

* Onboard AIC8800D80 WiFi + Bluetooth: `package/aic8800` (`aic_load_fw`,
  `aic8800_fdrv` → `wlan0`, `aic_btusb` → `hci0`) and
  `package/aic8800-firmware`, both at radxa-pkg/aic8800 `6e07604`, with
  Radxa's debian patch series replayed and `CONFIG_BLUEDROID` flipped to
  BlueZ. With it: `wireless-regdb`, the rpi3_64 `wpa_supplicant` option
  set, `CONFIG_IP_ADVANCED_ROUTER` + `CONFIG_IP_MULTIPLE_TABLES`
  (`vintage_net`'s RouteManager requires policy routing), and a faster LE
  advertising interval in `/etc/bluetooth/main.conf`.
* USB3: `patches/linux/0001` enables the SuperSpeed controller and the
  USB-A SS lanes.
* `alsa-utils` (`aplay`/`amixer`) for headphone-jack playback.
* `expand-data` fwup op + `resize2fs`, to grow `/data` after an EDL flash.
* Firmware: `rtl_nic/rtl8168h-2.fw` and the board audio topology at the
  `qcom/qcs6490/` request path.

### v0.1.0

Initial release.

* Radxa Dragon Q6A (QCS6490) support: mainline kernel with the in-tree
  `qcom/qcs6490-radxa-dragon-q6a` device tree, EDK2 UEFI → GRUB2 (arm64-efi)
  boot chain with grubenv-driven A/B rootfs slots on a 5-partition GPT
  (config FAT, ESP, rootfs A/B squashfs, /data ext4), NVMe-first.
* AI foundation: linux-firmware qcom blobs plus the matched Dragon Q6A
  CDSP/ADSP firmware set with `.jsn` descriptors (target-local
  `dragon-q6a-firmware` package), fastrpc userspace (library, daemons,
  `fastrpc_test`) as a target-local package, and udev rules for
  fastrpc/dma_heap/video/dri device access. QAIRT is user-provisioned to
  `/data` and deliberately not part of the image.
