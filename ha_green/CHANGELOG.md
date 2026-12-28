# Changelog

Headings are this target's `VERSION`. Git tags are repo-wide and can differ;
an entry names its repo tag where it does.

## v0.3.1

Repo tag v0.14.1. Base moves to nerves_system_ha_green v0.3.1: the kernel pin only. The
bootloader is unchanged. `base/CHANGELOG.md` has the details.

* crun 1.31 → 1.32.
* `earmark_parser` 1.4.46 → 1.4.49 (docs-only dependency in `mix.lock`); the release job pins `softprops/action-gh-release` 3.1.1.

Validated on one Home Assistant Green (eMMC) on 2026-12-28: firmware built locally from the merged dependency
updates (this repo's `main` at 5cec9a3 with the base's `main` pulled in, vagus `main`) was
installed by OTA. The board came back on the new slot, the slot was validated, its containers
were running and crun was 1.32. A before/after hardware inventory and the kernel-log error
lines were compared (details in `base/CHANGELOG.md`).

Not booted: a fresh install.

## v0.3.0

Base moves to nerves_system_ha_green v0.3.0.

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

Kernel 6.12.81, performance governor, and the PCF8563 is the only RTC. The
sha256 of eMMC LBA 0-63, 64-16383 and 16384-32767 and of both boot
partitions is identical before the OTA, after it and after the soak.

Not tested: the rebuilt `u-boot.itb` (fresh install only) and
WiFi/Bluetooth.

* `nerves_system_br` 1.35.5 → 1.36.1: Buildroot 2026.08.2 → 2026.11,
  Erlang/OTP 29.1.3 → 29.2.
* podman 6.1.4 → v6.2.1, crun 1.30.1 → 1.31.

## v0.2.0

Repo tag v0.12.0. Moves base to nerves_system_ha_green v0.2.0: the vendor
kernel goes from 6.1.172 to 6.12.81 (`armbian/linux-rockchip`
`rk-6.12-rkr1.1`), built against nerves_system_br 1.35.5 (Buildroot
2026.08.2, Erlang/OTP 29.1.3). The NPU, Mali, MPP and RGA driver versions are
unchanged. Transparent hugepages stay off. `base/CHANGELOG.md` has the
details and what was verified on a board.

## v0.1.3

Repo tag v0.10.4. Moves base to nerves_system_ha_green v0.1.1: the kernel's
default cpufreq governor is `performance` and the RK809's own RTC driver is
no longer built, matching the settings Home Assistant OS defines for the
Green; the PCF8563 is the only RTC. `base/CHANGELOG.md` has the details and
what was verified.

## v0.1.2

* Ships D-Bus and BlueZ. Home Assistant installs apps by default that need
  the host system bus (Matter Server fails with `statfs /run/dbus: no such
  file or directory`), and users plug in USB Bluetooth dongles. `dbus-daemon`
  and `bluetoothd` are at the paths Vagus probes; Vagus starts them, so there
  are no init scripts.
* Adds the dongle firmware btusb loads: Realtek `rtl_bt`, Intel `ibt-*`,
  MediaTek MT7920/21/22/25 and Qualcomm 6174A. The kernel side was already
  in `linux-bluetooth.config`.
* No USB dongle has been tested on the board.

## v0.1.1

* Builds libnl. `nerves_pack` pulls `vintage_net_wifi` into every target's
  firmware, and its C port links libnl-genl-3.0, so a Vagus firmware for
  this radio-less board failed to build without it. No WiFi userspace is
  added.

## v0.1.0

First release of this target. The board support is nerves_system_ha_green
0.1.0 (vendored under `base/`): the Home Assistant Green's factory
first-stage loader stays untouched, our U-Boot is loaded from the SD card or
the eMMC, the Rockchip vendor kernel 6.1, A/B updates with automatic revert.
Its hardware validation record is `base/README.md`.

This layer adds what Vagus needs, the same container set as the other
boards:

* podman 6.1.4 + netavark + crun, conmon, catatonit, nftables and
  util-linux, with `cgroup2` and `configfs` mounted by erlinit. base mounts
  no cgroup v1 hierarchy, so no `cgroup_no_v1` cmdline flag is needed.
* The shared kernel fragments (`linux-bluetooth.config`,
  `linux-containers.config`, `linux-memory.config`) and `sysctl.conf`.

The Green has no WiFi or Bluetooth, so there is no BlueZ, D-Bus or
controller firmware.
