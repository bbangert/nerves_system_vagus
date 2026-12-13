# Changelog

Headings are this target's `VERSION`. Git tags are repo-wide and can differ;
an entry names its repo tag where it does.

## v0.3.0

Pins: base nerves_system_recomputer_rk3576 v0.3.0, `nerves_system_br` 1.36.1
(Buildroot 2026.11, Erlang/OTP 29.2), podman v6.2.1, crun 1.31, librknnrt
2.5.0.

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
