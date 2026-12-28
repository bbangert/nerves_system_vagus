# Changelog

Headings are this target's `VERSION`. Git tags are repo-wide and can differ;
an entry names its repo tag where it does.

## v0.3.1

Repo tag v0.14.1. Base moves to nerves_system_recomputer_rk3576 v0.3.1: kernel pin with
reworked device-tree patches, U-Boot v2027.01-rc5 and BL31 v1.25.
`base/CHANGELOG.md` has the details.

* Visible changes from the kernel pin: the camera pipeline is now in device-tree
  overlays this system does not apply, the DP and HDMI ALSA cards swap order,
  and the device-tree model string changes.
* crun 1.31 → 1.32.
* `earmark_parser` 1.4.46 → 1.4.49 (docs-only dependency in `mix.lock`); the release job pins `softprops/action-gh-release` 3.1.1.

Validated on one reComputer RK3576 (eMMC) on 2026-12-28: firmware built locally from the merged dependency
updates (this repo's `main` at 5cec9a3 with the base's `main` pulled in, vagus `main`) was
installed by OTA. The board came back on the new slot, the slot was validated, its containers
were running and crun was 1.32. A before/after hardware inventory and the kernel-log error
lines were compared (details in `base/CHANGELOG.md`).

Not booted: U-Boot v2027.01-rc5 and BL31 v1.25 (an OTA does not write the loader) and a fresh flash.

## v0.3.0

Pins: base nerves_system_recomputer_rk3576 v0.3.0, `nerves_system_br` 1.36.1
(Buildroot 2026.11, Erlang/OTP 29.2), podman v6.2.1, crun 1.31, librknnrt
2.5.0.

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

Kernel 6.12.81. The RK1820 card link stayed at 5.0 GT/s x1 throughout and
its RKNN3 test timings are unchanged. A snapshot of `/dev` permissions is
identical (the eudev rule set grew). The WQ9201S `wlan0` and `hci0` are
present.

Not tested: host librknnrt 2.5.0 (nothing loaded it), WiFi association, and
the rebuilt idbloader and `u-boot.itb` (the OTA does not write them).

## v0.2.0

Moves base to nerves_system_recomputer_rk3576 v0.2.0: the
vendor kernel goes from 6.1.172 to 6.12.81 (`armbian/linux-rockchip`
`rk-6.12-rkr1.1`), with board patches `linux/0002`-`0004` for the GPU OPP
table, the ES8311 codec routes and the RTC wake IRQ, and the `pcie-rkep`
patch dropped because 6.12 carries the fix. The NPU, Mali, MPP and RGA driver
versions are unchanged. `base/CHANGELOG.md` has the details and what was
verified on a board.

## v0.1.2

Repo tag v0.12.0. Moves base to nerves_system_recomputer_rk3576 v0.1.2 and
builds against nerves_system_br 1.35.5 (Buildroot 2026.08.2, Erlang/OTP
29.1.3). The vendor kernel stays on 6.1.172 at a newer `rk-6.1-rkr7.2` tip,
which keeps the `vdd_gpu_s0` rail always on so an idle GPU is no longer
powered down. `base/CHANGELOG.md` has the details.

## v0.1.1

Moves base to nerves_system_recomputer_rk3576 v0.1.1. When the RK1820 card
(`1d87:182a`) is present, `pcie-rkep` now loads at boot; boards without it
load nothing. The kernel also carries Rockchip's pcie-rkep reset-locking
commit (`4c915dd9`), which the RK1820 runtime expects. `base/CHANGELOG.md`
has the details and the hardware measurements.

## v0.1.0

First release of this target. The board support is
nerves_system_recomputer_rk3576 (vendored under `base/`): the Seeed
reComputer RK3576 Module Dev Kit booting from its eMMC with mainline
U-Boot, the Rockchip vendor kernel 6.1, A/B updates with automatic revert.
Its hardware validation record is `base/README.md`.

This layer adds what Vagus needs, the same set as rock_4d:

* podman 6.1.4 + netavark + crun, conmon, catatonit, nftables and
  util-linux, with `cgroup2` and `configfs` mounted by erlinit.
* BlueZ + D-Bus with the diagnostic tools, `btattach` and `hciattach`, and
  bluez-alsa. There is no `/etc/bluetooth/main.conf` and no USB dongle
  firmware.
* A BlueZ patch for `btattach` (`patches/bluez5_utils/`): built against
  glibc 2.42 or newer it sets a garbage baud rate for every speed.
* The shared kernel fragments (`linux-bluetooth.config`,
  `linux-containers.config`, `linux-memory.config`) and `sysctl.conf`.

Built and run on the board with this layer: `btattach -B /dev/ttyS4 -N -P h4
-S 1500000`, started once `wlan0` exists, gives `hci0` with a real address
(no rfkill step needed) and `bluetoothd` discovered 10 LE devices in a 10 s
scan. podman pulled and ran a container with its storage on `/data`.
