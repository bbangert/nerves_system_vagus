# Changelog

## v0.3.2

Documentation only; the built system is unchanged from v0.3.1. The README and
`docs/validation.md` now record that Linux 7.3.11 booted on one Rubik Pi 3 by
OTA on 2026-12-28 (they still said it had not booted). No capability proof was
moved or re-dated, GRUB 2.16 is still unbooted and no fresh flash was done.

## v0.3.1

Dependency refresh. CI ran a full Buildroot build of the dependency-update
branch (VERSION was still 0.3.0), not of the tagged release. Tested on one
Rubik Pi 3 by OTA (`fwup` upgrade over SSH) from a 7.3.8 system, with
firmware built locally from `main` (the merged dependency update) through the
nerves_system_vagus product layer and the vagus application (vagus `main`):

* The board came back on the new slot, the slot was validated and its one
  app container restarted. It was back on the network, over the onboard
  WiFi that is its only link, 28 s after the upload finished.
* A before/after inventory (sound cards, devfreq, RTC, watchdog, thermal
  zones, network interfaces, block devices, DRM, PCI, USB, hwmon, Bluetooth,
  loaded modules) is identical to the 7.3.8 system's, Bluetooth hci0 is
  present, and the kernel log has no new error lines.
* Not done: a fresh flash of this release. GRUB is not replaced by an OTA,
  so the GRUB 2.16 build stays unbooted by this test.

* Kernel mainline stable 7.3.8 → 7.3.11 (kernel.org tarball). Patches
  0003-0007 apply to 7.3.11 with `patch -p1 --fuzz=0`, no offsets and
  none dropped: none of them is in 7.3.11. Booted on one Rubik Pi 3 by OTA
  (see above).
* `hexagon-dsp-binaries` `ec521f11` → `f37e2236` (9 commits adding or
  updating other SoCs' shells: QCS615, SA8797P, Eliza). The CDSP c3-00134
  and ADSP 00249.1 shell directories and the three license files are
  identical at both pins, so the installed files do not change.
* `armbian/firmware` `d9846710` → `0fd4fb89`: the CLM blob and NVRAM
  are byte-identical at the new head. `rubikpi-ai/rubikpi3-firmware`
  `040261c2` is already its head.
* CI: `softprops/action-gh-release` 3.0.5 → 3.1.1. Docs-only dependency
  `earmark_parser` 1.4.46 → 1.4.49 in `mix.lock`.

## v0.3.0

* `nerves_system_br` 1.35.5 → 1.36.1: Buildroot 2026.08.2 → 2026.11 and
  Erlang/OTP 29.1.3 → 29.2. `nerves_defconfig` needs no change: all 78
  symbols it sets or unsets exist in 2026.11, none is in
  `Config.in.legacy`, and a `make defconfig` against the patched tree
  resolves each to the requested value (the external toolchain stays 15.3.1;
  `BR2_TOOLCHAIN_EXTERNAL_GCC_15` is still a valid choice). Of the 91 target and host packages in the build
  graph, the ones that matter here moved as follows:
  * GRUB 2.14 → 2.16. Buildroot carries a revert of 2.16's
    4 GB limit on arm64 EFI allocations (`GRUB_EFI_MAX_USABLE_ADDRESS`), so
    GRUB allocates as 2.14 did. All builtin modules in
    `BR2_TARGET_GRUB2_BUILTIN_MODULES_EFI` still exist in 2.16. `bootaa64.efi`
    is written only by the `complete` task, so an OTA does not replace the
    GRUB already on a board. 2.16 is built (`bootaa64.efi`, 892,928 bytes)
    but has not been booted: see "Build and validation" below.
  * linux-firmware 20260810 → 20261019. Every file this system installs from
    it is byte-identical, except the RubikPi3 `adsp.mbn` (see the next entry).
  * libopenssl 3.6.5 → 3.5.10: Buildroot went back to the 3.5 series.
  * libp11 0.4.20 and libconfuse 3.4. wpa_supplicant 2.12, wireless-regdb,
    e2fsprogs, busybox, alsa, libyaml, libmd and libbsd are unchanged.
* **ADSP firmware `ADSP.HT.5.5.c8-00217-KODIAK-1` →
  `ADSP.HT.5.5.c8-00249.1-KODIAK-1`.** linux-firmware 20261019 moves its RubikPi3 `adsp.mbn` to 00249.1, and the
  matched-pair check in `package/rubik-pi3-firmware` would otherwise fail the
  build. `hexagon-dsp-binaries` moves from `2113cae2` to `ec521f11` for the
  00249.1 shell set (14 files, the same names as the 00217 set; the shell
  binary carries the 00249.1 build path). The CDSP image is unchanged in
  linux-firmware, its c3-00134 shell directory is the identical git tree at
  both pins, and so are the license files. The `armbian/firmware` (CLM blob,
  NVRAM) and `rubikpi-ai/rubikpi3-firmware` (WiFi firmware, BT patchram) pins
  stay: the two armbian files have the same blob at its current head, and the
  vendor pin already is its head. No install path changed.
* fastrpc 1.0.8 → 1.0.10. The release reworks session tracking (hash tables
  in place of fixed arrays) and adds domain discovery by scanning
  `/dev/fastrpc-*`, plus buffer-length validation of DSP replies. The device
  node names (including `fastrpc-cdsp-secure`), the unsuffixed
  `libcdsprpc.so`, the autotools build inputs (no new library dependency) and
  the `DEFAULT_DSP_SEARCH_PATHS` line our `POST_PATCH` hook rewrites are
  unchanged. The new CMake test suite is not part of the autotools build.
* CI and `.tool-versions` use Erlang/OTP 29.2 and Elixir 1.20.5, matching
  `nerves_system_br` 1.36.1.
* **Build and validation (2026-12-13).** Measured through the
  `nerves_system_vagus` product layer built from this tree (its 0.18.0
  agent flavor), on a RUBIK Pi 3 updated by A/B OTA and reached over WiFi.
  * Build: the full Buildroot 2026.11 build succeeded on the first run with
    no fixes; the matched-pair check in `package/rubik-pi3-firmware` and
    legal-info passed. Built versions: kernel 7.3.8 (unchanged), GRUB 2.16,
    linux-firmware 20261019, fastrpc 1.0.10, busybox 1.38.0, OpenSSL 3.5.10,
    Erlang/OTP 29.2 (erts 17.1.3). The installed ADSP shells are
    byte-identical to the 00249.1 shell set; `cdsp.mbn` and the CDSP shells
    are 00134.
  * Boot and userland on the board: the new firmware validated; the kernel
    is 7.3.8; OpenSSL is 3.5.10 and verified TLS 1.3 HTTPS works, with
    curve, cipher and hash counts identical to the previous build. The
    `dmesg` error and warning line set is unchanged from the previous
    build.
  * ADSP `ADSP.HT.5.5.c8-00249.1-KODIAK-1` (`adsp.mbn`, 12,705,340 bytes)
    boots: remoteproc reports the adsp "is now up" about 0.1 s after load
    and keeps it running through a 10-minute soak with no fatal, crash or
    recovery lines. `fastrpc_test -d 0 -U 0` (ADSP, signed PD) passes 3/3;
    that invocation was not run against the previous ADSP, so there is no
    baseline for it. `fastrpc_test -d 0` with the default unsigned PD fails
    with 0x80000600 before and after the update, because no unsigned ADSP
    shell is shipped. CDSP `fastrpc_test` passes 3/3 before and after, and
    `fastrpc-healthcheck` output is identical.
  * WiFi (brcmfmac) re-associated to the same AP after the update with
    WPA2-PSK / CCMP, `wpa_state=COMPLETED`, and a lease and internet
    within 14 s of boot, with wpa_supplicant linked against OpenSSL 3.5.10.
  * USB: the Renesas uPD720201 (bound to `xhci-pci-renesas`) and the
    AX88179B behind it enumerate as before, with the same "xHCI HW not
    ready after 5 sec" warning before and after. Bluetooth `hci0`
    (BCM4345C5) comes up and the GPU nodes are present.
  * **Not tested:** GRUB 2.16 booting. An OTA writes only the 1 KB `grubenv`
    to the ESP; `bootaa64.efi` and `grub.cfg` are written only by the
    `complete` task, and no fresh flash was done, so the GRUB on the test
    board is the one it already had. The release ships on that basis.
    Also not tested: the fastrpc 1.0.10 daemon exit-instead-of-retry
    behaviour (no `cdsprpcd`/`adsprpcd` ran on the test board, before or
    after), WPA3, Ethernet link (no cable), Bluetooth pairing or scanning,
    and anything longer than the 10-minute soak.

## v0.2.0

* **Kernel: Qualcomm qcom-next `qcom-next-7.3-rc4-20261014` → mainline
  stable 7.3.8** (kernel.org tarball). Booted on a RUBIK Pi 3 by A/B OTA and
  validated (back on WiFi in under 30 s). No bound platform device lost its
  driver except `88e0000.eud` (gone on purpose) and `7c8000.crypto`, which
  no longer binds `qcom-ice` (UFS inline crypto; unused). The EUD probe
  failure, msm-dp-display `invalid resource` and qcomtee service errors seen
  on qcom-next are gone. Not re-measured: Venus decode, Adreno GPU,
  DSP/FastRPC inference, CDSP thermal cooling, UFS boot. Mainline already has what qcom-next was taken for
  (the `gunyah-wdt` driver, which the 7.2.10 builds already had but did not enable, and the rubikpi3 DTS
  with the PCIe Root Port `reset-gpios`). The DTB loses what qcom-next
  adds on top: EUD on the USB-C High-Speed path (the connector goes
  straight to the DWC3), CDSP thermal cooling, the
  ICE OPP tables, five fastrpc sessions on
  one ADSP context bank, and the PMIC BCL and GP M/N clock nodes. The
  kernel loses qcom-next's revert of f5cd8a929c82, so Root Port AER/PME
  use INTx instead of MSI. The README's Kernel section has the detail.
  * The resolved `.config` matches qcom-next's apart from other SoCs'
    drivers, `USB_DWC3_QCOM` (built in; qcom-next forces a module because
    of its EUD dependency) and `ARM64_ERRATUM_2738461`, new and default-on
    in 7.3.x for Cortex-A715/A720, now disabled.
  * Patches 0003 and 0004 are regenerated for 7.3.8's line offsets; their
    changes are unchanged.
  * New patches 0005-0007 carry two qcom-next fixes mainline 7.3.8 lacks:
    the arm-smmu interconnect vote with the kodiak Adreno SMMU
    `interconnects` that feeds it (0005, 0006), and Venus `dma-coherent`
    (0007). They apply with no offset and compile (arm-smmu objects, the
    rubikpi3 DTB carries both properties) but have not run on hardware.
* Kernel config: remove `CMA`, `DMA_CMA`, `CMA_SIZE_MBYTES` and the legacy
  iptables backends (`NETFILTER_XTABLES_LEGACY`, `IP_NF_IPTABLES_LEGACY`,
  `IP6_NF_IPTABLES_LEGACY`) with their `IP_NF_*`/`IP6_NF_*` tables and
  targets and `NETFILTER_XT_TARGET_CHECKSUM`. The "Kernel 7.2.10 →
  Qualcomm qcom-next" entry says 7.3 stopped turning CMA on and newly gates
  iptables; in fact the mainline 7.2.10 builds had neither, and the product
  is nftables-only. No devicetree node needs a CMA pool and no iptables
  userland ships. `NETFILTER_XTABLES` is now set explicitly so the xt
  match modules that stay still build. `NF_NAT` and `NF_REJECT_IPV4`/`6`
  were only selected by the legacy tables; the product's container
  fragment sets `NF_NAT` itself and nothing needs the REJECT helpers.
* `nerves_system_br` 1.35.3 → 1.35.5: Buildroot 2026.08.1 → 2026.08.2
  (for this system's packages: libarchive 3.8.10 and zlib 1.4), Erlang/OTP
  29.1.2 → 29.1.3 and fwup 1.17.2, all security and bug fix releases.
* **Build without `CONFIG_TRANSPARENT_HUGEPAGE`.** Since Linux 6.16, ext4
  backs regular files with large folios when THP is built, and an mmap write
  fault dirties the whole folio, so a one-byte store wrote back 16 KB-2 MB
  instead of 4 KB (~100x flash write amplification for journald-style
  workloads). The sysfs `madvise` policy doesn't gate file large folios, only
  the build option does. Nothing is lost: ERTS never madvises hugepages on
  arm (otp PR #8702), so BEAM got no huge pages under `madvise` anyway.

## v0.1.1

* `rubik-usb-fw` found the `usb_fw` partition only via `findfs`, which the
  base image lacks (only util-linux from a product layer provides it), so on
  the standalone image the uPD720201 firmware never loaded and USB3 and
  Ethernet stayed dead. It now falls back to the kernel's `PARTNAME=` in
  `/sys/class/block/*/uevent`, and logs to the console when the partition
  or `renesas_usb_fw.mem` is missing.

## v0.1.0

Initial release, extracted from bbangert/nerves_system_vagus `rubik_pi3/`
at 30129cf (its v0.6.0 line: nerves_system_br 1.35.3 / Buildroot
2026.08.1 / Erlang/OTP 29.1.2 / toolchain 15.3.1 / Linux qcom-next
`qcom-next-7.3-rc4-20261014` + 2 patches) as a product-neutral board
system for the Thundercomm Rubik Pi 3: GRUB2 arm64-efi A/B boot from the
onboard UFS (UFS-only layout, 4Kn GPT via `tools/mk_ufs_image.py`), the
kernel with `linux-7.3.defconfig`, `linux-hwdebug.config` and patches 0003
(sc7280 UFS HS-G4 PHY table) and 0004 (`aspm-no-l1ss` on the M.2 port),
the AP6256 WiFi/BT firmware, `rubik-usb-fw` for the uPD720201 USB3
controller, `rubik-boardid`, wpa_supplicant, wireless-regdb, the Realtek
USB BT dongle firmware, and the fastrpc / Hexagon DSP firmware foundation.

* The app is `:nerves_system_rubik_pi3`, named for the board and matching
  the fwup platform `rubik_pi3`; artifacts are published to this repo's
  GitHub releases.
* `post-build.sh`, `post-createfs.sh` and `external.mk` find their files
  relative to themselves, so the system also works vendored under a
  product's `base/` directory. A `grub.cfg` next to the product's
  `nerves_defconfig` replaces the base one.

Not carried over (product layer, see nerves_system_vagus): BlueZ, D-Bus
and bluez-alsa; the podman container stack (crun, netavark, podman,
conmon, catatonit, containers-image-config, nftables, util-linux); the
bluetooth, containers and memory kernel fragments; nfs-utils;
`/etc/sysctl.conf`; the `/etc/resolv.conf` symlink; and the configfs and
cgroup2 mounts in `erlinit.config`. `grub.cfg` keeps
`cgroup_no_v1=all cgroup_enable=memory`, which is harmless without them.

Layered back under nerves_system_vagus `rubik_pi3` it is build-identical
to v0.6.0 there, so the hardware proofs carry over. Those proofs were
taken on the nerves_system_br 1.34.4 line; the 1.35.3 move is build-proof
only (see docs/validation.md).

## History (as nerves_system_vagus rubik_pi3)

### v0.6.0

Repo tag v0.8.0. nerves_system_br and toolchain update, plus the board id
from the SoC serial. Build-proof only so far: hardware validation is
pending.

* `nerves_system_br` 1.34.4 → 1.35.3: Buildroot 2026.05.2 → 2026.08.1 and
  Erlang/OTP 29.0.6 → 29.1.2. The Buildroot move makes GCC 15 the default
  and brings go 1.26.6 and linux-firmware 20260410 → 20260810. The target
  libc is still the toolchain's glibc 2.43: Buildroot's glibc bump applies
  only to its internal toolchain, not to the external one this uses.
* Toolchain `nerves_toolchain_aarch64_nerves_linux_gnu` 15.3.0 → 15.3.1.
* The board id (and so the hostname) now comes from the SoC serial,
  `/sys/devices/soc0/serial_number`, via `/usr/bin/rubik-boardid`, with
  `boardid` as the fallback. erlinit reads the id before Erlang starts, and
  the only `eth0` is the USB NIC, which appears ~14 s later, so every board
  was `nerves-0000`. `CONFIG_QCOM_SOCINFO` is now `=y` so the serial is there
  that early. An existing board's hostname changes from `nerves-0000` to
  `nerves-<last 4 of the SoC serial>` on its first boot of this release, and
  its Remote Control session name changes with it.

### v0.5.1

Repo tag v0.7.1. The kernel no longer sets the system clock from the PMIC RTC
(`# CONFIG_RTC_HCTOSYS is not set`). The RTC has no backup battery, so after a
power loss it reads 1970, and because `rtc-pm8xxx` is a module its hctosys ran
after nerves_time had already floored the clock, dragging it back to
1970-01-02; from there busybox ntpd never synced and every TLS connection
failed, so the agent flavor could not pull its images at boot. nerves_time's
file time now floors the next boot, ntpd corrects it, and `CONFIG_RTC_SYSTOHC`
still keeps the RTC written (#33).

### v0.5.0

Repo tag v0.7.0. First device bring-up. v0.4.0 (kernel 7.2.10) was flashed to a 128 GB UFS
board on 2026-10-23 and boots to iex: UEFI → GRUB → mainline DTB → kernel
under Gunyah → UFS squashfs root, `/data` formatted to full size, WiFi/BT,
fastrpc, dma-heap and Venus nodes present. These changes fix what that boot
found broken. All of them were then built and tested on the same board:
Ethernet, USB3, watchdog, GPU/display probe and an A → B OTA work.

* **Kernel 7.2.10 → Qualcomm qcom-next, tag `qcom-next-7.3-rc4-20261014`**
  (7.3.0-rc4). It's the kernel meta-qcom's `linux-qcom-next` recipe builds
  for QCS6490, at the same pin. It adds the `gunyah-wdt` driver and a newer
  rubikpi3 DTS (USB-C role switch and EUD routing, swapped QMP PHY
  supplies, PCIe port reset GPIOs). `linux-7.2.defconfig` is renamed
  `linux-7.3.defconfig` and migrated with olddefconfig. The migration
  changed these symbols:
  * `CMA` and `DMA_CMA` are now set explicitly. 7.3 no longer turns CMA on,
    so `CMA_SIZE_MBYTES` was silently dropped.
  * `NETFILTER_XTABLES_LEGACY` and `IP{,6}_NF_IPTABLES_LEGACY` are added. 7.3
    gates every `IP_NF_*`/`IP6_NF_*` symbol behind them.
  * `CRYPTO_DEV_QCOM_RNG` is renamed `HW_RANDOM_QCOM`.
  * `CRYPTO_DEV_QCE` is now `BROKEN`, and `SLIM_QCOM_CTRL` and `NFS_V4_1`
    no longer exist, so all three are dropped.
  * `PHY_QCOM_QMP_COMBO` can only be `m` now, because it depends on
    `DRM || DRM=n`.
  * The rest of the changes are drivers for SoC families other than
    Qualcomm.
  The `0003-*` UFS PHY patch is still needed and applies cleanly.
* **USB3 Type-A ports and Ethernet.** Both sit behind a ROM-less Renesas
  uPD720201 on PCIe0. `USB_XHCI_PCI_RENESAS=m` was missing, so generic
  xhci-pci claimed the controller, timed out for about 25 s and delayed the
  root mount to 36 s. The firmware is not redistributable. A new erlinit
  `--pre-run-exec` hook, `/usr/sbin/rubik-usb-fw`, mounts the board's own
  `usb_fw` partition read-only and puts it first on the firmware search
  path.
* **Watchdog.** `GUNYAH_WATCHDOG=y` is added. Gunyah owns the APSS
  watchdog, so 7.2.10 had no `/dev/watchdog0`.
* **`DRM_LONTIUM_LT9611=m`.** The HDMI bridge driver was pruned along with
  other non-Qualcomm drivers. Without it the msm DRM device never
  completes, so there was no `/dev/dri` at all.
* **`DRIVER_DEFERRED_PROBE_TIMEOUT=60`**, the same value as Qualcomm's
  `qcom.config`. The 10 s default gave up on the GPU SMMU and the display
  (`-110`) before their clock modules loaded.
* **M.2 NVMe.** pcie-qcom enables every ASPM state, L1.1/L1.2 included, on
  devices present when the host bridge probes. On the M.2 slot (PCIe1) a
  Samsung 970 EVO Plus dropped the link as soon as L1.1 was allowed, about
  50 ms after identify, and nvme never appeared. A new DTS patch, `0004-*`,
  sets `aspm-no-l1ss` on `&pcie1_port0`, which keeps L1 and Clock PM.
  `BLK_DEV_NVME` is now `m`: built in, its 60 s admin timeout held the UFS
  root mount until 64 s and pushed the display past the deferred-probe
  timeout.
* **WiFi firmware 7.45.96.215.** `brcmfmac43456-sdio.bin` is now the board
  vendor's `fw_bcm43456c5_ag.bin` (rubikpi-ai/rubikpi3-firmware, the same
  file as Thundercomm's stock image) instead of armbian's 7.45.96.0 from
  2017. Every AP rejected the old firmware's join with status 16; with the
  new one WPA2-PSK connects and passes traffic. WPA3-SAE doesn't work: the
  firmware's external SAE is bcmdhd's `assoc_mgr_cmd` flow, and even with
  that ported the firmware associates with an empty SSID.
* Docs: there is no SPI NOR on this board. XBL, UEFI, TZ, the hypervisor
  and the firmware DT all live on UFS LUNs 1-6, and the README, `grub.cfg`,
  `nerves_defconfig` and `fwup-common.conf` now say so. The README gains
  the EDL/qdl flashing runbook, the `persist` backup/restore steps, the
  serial console details (CH343 bridge on the micro-USB port) and a
  device-proven status table.

### v0.4.0

Repo tag v0.6.0. Follows `dragon_q6a`: the `linux-hwdebug.config` fragment (hidraw, extra USB
serial drivers, usbmon, USB/IP host, CAN dongles, knfsd, HID gadget function,
802.15.4, USB-I2C bridges, netem, RNDIS host, GPIO cdev v1) and nfs-utils with
the NFS server tools. Build-proof on dragon_q6a only; the usbip userland is
not included (needs udev).

### v0.3.0

Repo tag v0.5.0. Follows `dragon_q6a`: podman replaces balenaEngine as the
container engine, and nftables replaces iptables. Build-proof only: this
target has never booted on hardware.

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

### v0.2.0

Repo tag v0.4.0. Follows `dragon_q6a` to kernel 7.2, with the same fastrpc,
balenaEngine and `nerves_system_br` moves. Build-proof only: this target
has never booted on hardware.

* **Kernel 7.1.4 → 7.2.10.** 7.1 reached end of life with 7.1.13
  (2026-09-02); 7.2 is the only maintained 7.x line.
  `linux-7.1.defconfig` is renamed `linux-7.2.defconfig`. The one carried
  patch (`0003`, the qmp-ufs HS-G4 PHY init table) is unchanged below its
  header; the header now attributes commit `3929d18a1aaa` to Radxa's
  kernel tree, not mainline.
* 55 symbols that 7.2 turns on by default are disabled: 48 TLMM pinctrl
  drivers for other Qualcomm SoCs (≈ 1.45 MB resident), an IPQ clock
  controller, two X1P42100 clock modules, a Cadence USB PCI module, two
  errata for cores this SoC lacks, and the Alibaba NIC vendor gate. No
  devicetree node on this board binds to any of them.
* `CONFIG_VIDEO_QCOM_IRIS` is disabled so the Venus driver keeps the codec: 7.2
  would otherwise hand the `qcom,sc7280-venus` node to iris, which does not
  probe here.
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

### v0.1.1

Kernel memory tuning, shared with `dragon_q6a` (this target's 7.1 defconfig
tracks it symbol-for-symbol). This target has never booted on hardware, so
this is build-gated only here — device proof of the shared changes comes
from `dragon_q6a`. Closes #18 (kernel half).

* **THP `always` → `madvise`**, same fix `dragon_q6a` measured (536 MB of a
  974 MB BEAM RSS was AnonHugePages padding under `always`). `madvise`
  rather than `never` because ERTS never madvises hugepages on arm (otp PR
  #8702), so BEAM gets zero huge pages while legitimate madvise callers
  still get them.
* **`CONFIG_PANIC_TIMEOUT` was unset here, i.e. 0: a kernel panic would hang
  forever.** The shared fragment sets 10 (matches the rpi trees; HAOS uses
  5).
* New `shared/linux-memory.config` fragment (synced to all 11 targets)
  builds in `SWAP`, `PSI`, `LRU_GEN` + `LRU_GEN_ENABLED` (MGLRU, with a
  runtime kill switch at `/sys/kernel/mm/lru_gen/enabled`), `ZSMALLOC`,
  `ZRAM` + LZ4 backend, and `ZSWAP` + LZ4 default compressor.
  `ZSWAP_DEFAULT_ON` stays off: which backend is active is a runtime
  decision for the upcoming `Vagus.Host.Swap` (vagus 0.9.0), and zswap in
  front of zram would double-compress. Nothing activates swap yet.
  `BLK_DEV_RAM` is off (Nerves boots squashfs directly).
* Dead-symbol prune on this defconfig, mirroring `dragon_q6a`:
  `NUMA`/`NUMA_BALANCING`, `MEMORY_HOTPLUG`/`MEMORY_HOTREMOVE`,
  `HUGETLBFS`/`CGROUP_HUGETLB`, `VIRTIO_BALLOON`, and `KALLSYMS_ALL`
  removed. `PERF_EVENTS` and `KSM` audited and kept (same reasoning as
  `dragon_q6a`: `PROFILING=y` implies the former and it costs nothing at
  rest; nothing madvises `MERGEABLE` so the latter is inert).
* `SQUASHFS_FILE_DIRECT` + `SQUASHFS_COMPILE_DECOMP_MULTI_PERCPU` added — the unset
  default serialises rootfs decompression on one core.
* `shared/sysctl.conf` is now the canonical overlay file for this target
  too, adding `vm.dirty_background_bytes = 16 MiB` / `vm.dirty_bytes =
  64 MiB` in place of the ratio defaults; `vm.swappiness` is removed (set
  at runtime by `Vagus.Host.Swap` once it ships).

### v0.1.0

Initial Rubik Pi 3 (QCS6490) target, forked from the `dragon_q6a` target:
mainline Linux 7.1, EDK2 UEFI + GRUB2 (arm64-efi) boot chain with A/B
rootfs slots, onboard 128 GB UFS boot disk.

Since this target has not shipped before, it goes out with the PR #17 fwup
fixes already applied: `NERVES_FW_APPLICATION_PART0_TARGET` set to the
canonical `/root` (matching what `/proc/mounts` reports for the `/data`
symlink, so nerves_runtime's Init never mis-detects the app partition as
unmounted and reformats it), and the layout/identity fwup keys (devpath,
part0 devpath/fstype/target, platform, architecture) hardened to
`define!()` so environment variables can't silently override them.
