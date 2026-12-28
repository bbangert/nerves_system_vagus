# Changelog

Headings are this target's `VERSION`. Git tags are repo-wide and can differ;
an entry names its repo tag where it does.

## v0.3.1

Repo tag v0.14.1. Base moves to nerves_system_rock_4d v0.4.1: kernel pin
`armbian/linux-rockchip` `5997adef` (still 6.12.81), U-Boot v2027.01-rc5, BL31
v1.25 and aic8800 `d0b8883`. `base/CHANGELOG.md` has the details.

* crun 1.31 → 1.32.
* `earmark_parser` 1.4.46 → 1.4.49 (docs-only dependency in `mix.lock`); the release job pins `softprops/action-gh-release` 3.1.1.

Validated on one ROCK 4D (UFS module) on 2026-12-28: firmware built locally from the merged dependency
updates (this repo's `main` at 5cec9a3 with the base's `main` pulled in, vagus `main`) was
installed by OTA. The board came back on the new slot, the slot was validated, its containers
were running and crun was 1.32. A before/after hardware inventory and the kernel-log error
lines were compared (details in `base/CHANGELOG.md`).

Not booted: U-Boot v2027.01-rc5 and BL31 v1.25 (an OTA does not write the loader) and a fresh flash.

## v0.3.0

Moves base to nerves_system_rock_4d v0.4.0 and builds against
nerves_system_br 1.36.1 (Buildroot 2026.11, Erlang/OTP 29.2). Container
packages: podman v6.2.1, crun 1.31, netavark 2.1.0.
`base/CHANGELOG.md` has the details.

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

Kernel 6.12.81; the trace_printk "DEBUG kernel" banner is gone. The aic8800
modules load, `wlan0` and `hci0` are present and scans work. rknpu 0.9.8 and
librknnrt 2.5.0 are present. The OTA left the SPI NOR bootloader untouched
(its hash is unchanged). The shipped `u-boot-rockchip-spi.bin` differs from
it by build-date bytes, so `rock4d-bootloader status` reports `differ`.

Not tested: `rknn_init` and inference, WiFi association and the rebuilt SPI
bootloader.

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
