# Changelog

## v0.8.1

Repo tag v0.14.1. Base moves to nerves_system_rubik_pi3 v0.3.2 (v0.3.1 plus documentation
only): Linux 7.3.8 → 7.3.11 and
refreshed `hexagon-dsp-binaries` and `armbian/firmware` pins (the installed
files are unchanged). `base/CHANGELOG.md` has the details.

* crun 1.31 → 1.32.
* `earmark_parser` 1.4.46 → 1.4.49 (docs-only dependency in `mix.lock`); the release job pins `softprops/action-gh-release` 3.1.1.

Validated on one Rubik Pi 3 on 2026-12-28: firmware built locally from the merged dependency
updates (this repo's `main` at 5cec9a3 with the base's `main` pulled in, vagus `main`) was
installed by OTA. The board came back on the new slot, the slot was validated, its containers
were running and crun was 1.32. A before/after hardware inventory and the kernel-log error
lines were compared (details in `base/CHANGELOG.md`).

Not booted: GRUB 2.16 (an OTA does not write GRUB) and a fresh flash.

## v0.8.0

Base moves to nerves_system_rubik_pi3 v0.3.0.

Built for the first time and validated on hardware on 2026-12-13. The
firmware (vagus 0.18.0) was installed by OTA. OpenSSL 3.5.10, erts 17.1.3,
podman 6.2.1, crun 1.31 and netavark 2.1.0 run. Every container that was
running before the OTA came back with restart count 0 and kept it over a
10-minute soak. `podman exec` works, TLS 1.3 HTTPS works and the Vagus API
endpoints return 200. podman 6.2 changes the network section of
`podman inspect`: `Aliases` now holds only the user alias, and the container name
and id move to a new `DNSNames` field. In-container name resolution is
unchanged (seen on bridge-network containers on rpi3_64, rubik_pi3 and
ha_green).

WiFi re-associated with WPA2-PSK on OpenSSL 3.5.10 within 14 s of boot. ADSP
00249.1 boots and stays up; `fastrpc_test` passes 3/3 on the signed-PD ADSP
and 3/3 on the CDSP. The agent containers and the persisted agent state are
intact. The Renesas xHCI controller and the AX88179B enumerate, and `hci0`
is up.

Not tested: GRUB 2.16 boot (the OTA writes only grubenv), WPA3, the Ethernet
link and the fastrpc daemons.

* `nerves_system_br` 1.35.5 → 1.36.1: Buildroot 2026.08.2 → 2026.11,
  Erlang/OTP 29.1.3 → 29.2.
* Base v0.3.0: fastrpc 1.0.10, hexagon-dsp-binaries pinned to the ADSP
  00249.1 image that linux-firmware 20261019 ships.
* podman 6.1.4 → v6.2.1, crun 1.30.1 → 1.31.

## v0.7.0

Repo tag v0.12.0. Kernel moves from Qualcomm's qcom-next tree to mainline
stable 7.3.8, with nerves_system_br 1.35.5. Base moves to
nerves_system_rubik_pi3 v0.2.0, which booted this kernel on a board by A/B
OTA; this release is not yet hardware-validated.

* `nerves_system_br` 1.35.3 → 1.35.5: Buildroot 2026.08.1 → 2026.08.2,
  Erlang/OTP 29.1.2 → 29.1.3.
* Kernel `qcom-next-7.3-rc4-20261014` → mainline 7.3.8. Base adds kernel
  patches 0005-0007 (two qcom-next fixes mainline lacks) and its CHANGELOG
  lists what the DTB and kernel lose against qcom-next.
* Transparent hugepages are off, and the CMA and legacy-iptables requests that
  never took effect are gone.

## v0.6.0

Repo tag v0.8.0. nerves_system_br and toolchain update, plus the board id
from the SoC serial. Build-proof only so far: hardware validation is
pending.

* `nerves_system_br` 1.34.4 → 1.35.3: Buildroot 2026.05.2 → 2026.08.1 and
  Erlang/OTP 29.0.6 → 29.1.2. The Buildroot move makes GCC 15 the default
  and brings go 1.26.6 and linux-firmware 20260410 → 20260810. The target
  libc is still the toolchain's glibc 2.43: Buildroot's glibc bump applies
  only to its internal toolchain, not to the external one these use.
* Toolchain `nerves_toolchain_aarch64_nerves_linux_gnu` 15.3.0 → 15.3.1.
* Board support extracted to nerves_system_rubik_pi3 v0.1.1 (vendored under
  `base/`); build-identical; the artifact checksum changes.
* The board id (and so the hostname) now comes from the SoC serial,
  `/sys/devices/soc0/serial_number`, via `/usr/bin/rubik-boardid`, with
  `boardid` as the fallback. erlinit reads the id before Erlang starts, and
  the only `eth0` is the USB NIC, which appears ~14 s later, so every board
  was `nerves-0000`. `CONFIG_QCOM_SOCINFO` is now `=y` so the serial is there
  that early. An existing board's hostname changes from `nerves-0000` to
  `nerves-<last 4 of the SoC serial>` on its first boot of this release, and
  its Remote Control session name changes with it.

## v0.5.1

Repo tag v0.7.1. The kernel no longer sets the system clock from the PMIC RTC
(`# CONFIG_RTC_HCTOSYS is not set`). The RTC has no backup battery, so after a
power loss it reads 1970, and because `rtc-pm8xxx` is a module its hctosys ran
after nerves_time had already floored the clock, dragging it back to
1970-01-02; from there busybox ntpd never synced and every TLS connection
failed, so the agent flavor could not pull its images at boot. nerves_time's
file time now floors the next boot, ntpd corrects it, and `CONFIG_RTC_SYSTOHC`
still keeps the RTC written (#33).

## v0.5.0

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

## v0.4.0

Repo tag v0.6.0. Follows `dragon_q6a`: the `linux-hwdebug.config` fragment (hidraw, extra USB
serial drivers, usbmon, USB/IP host, CAN dongles, knfsd, HID gadget function,
802.15.4, USB-I2C bridges, netem, RNDIS host, GPIO cdev v1) and nfs-utils with
the NFS server tools. Build-proof on dragon_q6a only; the usbip userland is
not included (needs udev).

## v0.3.0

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

## v0.2.0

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

## v0.1.1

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

## v0.1.0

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
