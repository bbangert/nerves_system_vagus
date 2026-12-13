# Changelog

Headings are this target's `VERSION`. Git tags are repo-wide and can differ;
an entry names its repo tag where it does.

## v0.3.0

Moves base to nerves_system_rock_4d v0.4.0 and builds against
nerves_system_br 1.36.1 (Buildroot 2026.11, Erlang/OTP 29.2). Container
packages: podman v6.2.1, crun 1.31, netavark 2.1.0.
`base/CHANGELOG.md` has the details.

## v0.2.0

Moves base to nerves_system_rock_4d v0.3.0: the vendor kernel goes from
6.1.172 to 6.12.81 (`armbian/linux-rockchip` `rk-6.12-rkr1.1`). The NPU, Mali, MPP and RGA
driver versions are unchanged.
`base/CHANGELOG.md` has the details and what was verified on a board.

## v0.1.3

Repo tag v0.12.0. Moves base to nerves_system_rock_4d v0.2.6 and builds
against nerves_system_br 1.35.5 (Buildroot 2026.08.2, Erlang/OTP 29.1.3).
The vendor kernel stays on 6.1.172 at a newer `rk-6.1-rkr7.2` tip; the
resolved config is unchanged. `base/CHANGELOG.md` has the details.

## v0.1.2

Repo tag v0.10.3. Moves base to nerves_system_rock_4d v0.2.5: the board
fan and the Radxa PoE+ HAT fan follow the SoC temperature in four steps
(kernel `SENSORS_PWM_FAN`, default thermal governor `step_wise`), and the
aic8800 WiFi driver no longer prints "rx eapol" to the console on every
EAPOL frame. `base/CHANGELOG.md` has the details and what was verified.

## v0.1.1

Repo tag v0.9.1. Moves base to nerves_system_rock_4d v0.2.4: the
application data partition (p5) is ext4 mounted at `/data`, matching the
other Vagus boards, instead of f2fs at `/root`. On f2fs the podman
swapfile could not be enabled and the provisioner's `resize2fs` failed.

Upgrading a board from v0.1.0 reformats p5 on the first boot: the ext4
mount fails on the old f2fs partition and nerves_runtime formats it, so
everything on it (Core's config, apps, SSH host keys) is lost.

## v0.1.0

First release of this target. The board support is nerves_system_rock_4d
v0.2.2 (vendored under `base/`): UFS boot with mainline U-Boot in SPI NOR,
the Rockchip vendor kernel 6.1.172, A/B updates with automatic revert. Its
hardware validation record is `base/README.md`.

This layer adds what Vagus needs, the same set as dragon_q6a minus the
hardware-debug NFS services (base has no knfsd):

* podman 6.1.4 + netavark + crun, conmon, catatonit, nftables and
  util-linux, with `cgroup2` and `configfs` mounted by erlinit. base mounts
  no cgroup v1 hierarchy, so no `cgroup_no_v1` cmdline flag is needed.
* BlueZ + D-Bus with the diagnostic tools, bluez-alsa, and the Realtek USB
  BT firmware set (base ships none).
* The shared kernel fragments (`linux-bluetooth.config`,
  `linux-containers.config`, `linux-memory.config`) and `sysctl.conf`.
