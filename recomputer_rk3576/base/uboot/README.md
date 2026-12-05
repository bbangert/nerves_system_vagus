# U-Boot boot chain

The board has no SPI NOR, and the RK3576 boot ROM on this SoM tries the
eMMC, then the SD card, then USB maskrom. Everything therefore lives on the
eMMC (`mmc 0` in U-Boot, `/dev/mmcblk0` in Linux, 512-byte sectors):

| LBA (512 B)   | Bytes          | Contents                                                     | Written by                  |
| ------------- | -------------- | ------------------------------------------------------------ | --------------------------- |
| 0–33          | 0–17 KiB       | protective MBR + primary GPT                                 | fwup `complete`             |
| 64–2047       | 32 KiB–1 MiB   | `idbloader.img`: DDR init (rkbin TPL) + U-Boot SPL           | fwup `complete`, maskrom    |
| 2048–2303     | 1 MiB + 128 KiB| Nerves env (`uboot-env.bin`, start of GPT p1)                | fwup, U-Boot, `fw_setenv`   |
| 16384–32767   | 8–16 MiB       | `u-boot.itb`: FIT with U-Boot proper, BL31, control DT       | fwup `complete`, maskrom    |
| 32768–        | 16 MiB–        | p2 bootfs (FAT), p3/p4 rootfs A/B, p5 data                    | fwup                        |

The boot ROM loads the idblock at LBA 64; SPL loads the FIT from LBA 16384
(`CONFIG_SYS_MMCSD_RAW_MODE_U_BOOT_SECTOR`). `post-createfs.sh` and
`fwup.conf` fail the build if either image would run into the env or bootfs,
or if U-Boot's FIT sector drifts from fwup's.

## Build

Buildroot builds mainline U-Boot v2027.01-rc3 from `generic-rk3576_defconfig`
plus `emmc.fragment`; binman packs the DDR-init TPL and BL31 from `rkbin/`
(provenance and hashes in `rkbin/README.md`). Buildroot installs
`idbloader.img` and `u-boot.itb` to `images/`. binman also makes
`u-boot-rockchip.bin` (the two joined at LBA 64), which is never used: its
0xff padding between them would overwrite the env at 1 MiB.

There is no U-Boot board support for this SoM. The generic RK3576 DT has the
eMMC, the SD card and USB OTG but no PMIC or regulators, and relies on the
RK806's power-on rails. It boots this SoM anyway, first try.

`emmc.fragment`:

- `ENV_IS_IN_MMC` at `ENV_OFFSET=0x100000`, `ENV_SIZE=0x20000`, one copy.
  These must equal `UBOOT_ENV_OFFSET`/`UBOOT_ENV_COUNT` × 512 in
  `fwup_include/fwup-common.conf`, the `uboot-env.bin` size and
  `rootfs_overlay/etc/fw_env.config`; `scripts/check-env-config.sh` fails
  the build otherwise. `post-createfs.sh` also checks that every fragment
  line survived into U-Boot's final `.config`.
- `CMD_NVEDIT_INFO` (`env info -d`, so the script never saves a default
  environment).
- `BOOTDELAY=-2`: boot without polling the UART. There is no serial console,
  so nothing may ever stop at a prompt.

Licensing: U-Boot is GPL-2.0-or-later (corresponding source: the pinned tag
at https://github.com/u-boot/u-boot). The DDR-init and BL31 components in
`idbloader.img`, `u-boot.itb` and `rk3576_spl_loader_v1.09.108.bin` are
Rockchip proprietary blobs from
[rockchip-linux/rkbin](https://github.com/rockchip-linux/rkbin),
redistributable per `rkbin/LICENSE` (= `LICENSES/LICENSE.rockchip-rkbin`).

## Boot and automatic revert

U-Boot loads the env from the eMMC and runs `bootcmd`: `nerves_init` picks
the slot, `nerves_boot` loads `Image.<slot>` and
`rk3576-recomputer-rk3576-module-devkit.<slot>.dtb` from the FAT bootfs (p2)
and boots them directly (`root=PARTUUID=<slot GUID>`). Automatic revert
follows the standard Nerves model:

- U-Boot: with `nerves_fw_autovalidate=0`, new firmware boots once
  (`booted` 0→1) leaving `nerves_fw_validated=0`. If the next boot still
  sees `validated=0`, U-Boot boots the other slot.
- Application: calls `Nerves.Runtime.validate_firmware()` once healthy
  (sets `validated=1`), or the update reverts.

If `nerves_boot` fails, `bootcmd` falls through to `bootflow scan -lb`,
which boots `extlinux/extlinux.conf` from bootfs; fwup keeps that file on the
last validated slot. A missing or corrupt env makes U-Boot use its compiled-in
default environment, whose `bootcmd` is the same scan (SD card first if one
is inserted, then the eMMC) and which never saves, so a bad env cannot cause
a boot loop. Both fallbacks need bootfs to stay the only partition marked
bootable.

The env is a single copy, and a write torn by a power cut leaves a bad CRC.
The board still boots (default env, extlinux on the last validated slot),
but Linux then sees an empty env: nerves_runtime has no firmware metadata
and every OTA stops at `upgrade.wrongplatform` until the env is rewritten
(`fwup complete`, or `fw_setenv` of the `nerves_fw_*`/`a.`/`b.` variables).
That is why U-Boot writes it only when its stored state would change (see
below), and why fwup and `fw_setenv` are the only other writers.

Kernel command line: `console=ttyFIQ0,1500000 console=tty1`. The last one
is `/dev/console`, so early userspace output lands on HDMI, the only output
anyone can see; kernel messages go to both.

## Breadcrumbs: debugging a boot nobody can watch

`nerves_crumb` holds the last stage the boot script reached. U-Boot saves
the env, once and just before `booti`, only when something stored would
change:

- the first boot of a slot after a flash or upgrade (`nerves_fw_booted`
  0→1), or a revert: one save;
- a crumb different from the stored one, i.e. a failure stage, or the first
  good boot after one: one save;
- `booti` returning (crumb `booti-failed-<slot>`): one more save;
- anything else, i.e. every steady-state boot of the same validated slot:
  no write at all.

A crumb therefore proves only that the script ran at least once since the
last flash or state change; it does not count boots. An env still exactly
as flashed (no `nerves_crumb`) after a power cycle means U-Boot proper
never ran its script: TPL/SPL/FIT failed, or U-Boot could not read the env.
Without a serial console these cannot be told apart.

| `nerves_crumb`         | Meaning                                                                     |
| ---------------------- | --------------------------------------------------------------------------- |
| absent                 | the script never ran since the flash (see above)                            |
| `env-loaded`           | loading `Image.<slot>` failed; the extlinux fallback ran next               |
| `kernel-loaded`        | loading the slot's dtb failed; the extlinux fallback ran next               |
| `dtb-loaded`           | building `bootargs` failed (not expected)                                   |
| `booting-a`/`booting-b`| U-Boot handed over to that slot's kernel; look at HDMI and pstore next      |
| `booti-failed-<slot>`  | `booti` rejected the kernel or dtb; the extlinux fallback ran next          |

The user LED (GPIO0_B5) is switched on by the script itself, before
anything is loaded, by driving the pin directly (the generic DT has no LED
node). Linux's heartbeat trigger takes it over, so: dark = the script never
ran; steady = the script ran but no kernel took the LED; blinking = Linux
runs. Whether the pin is in GPIO mode at that point is unverified.

Once Linux is up, `fw_printenv nerves_crumb`. Without
Linux, read the env block back over maskrom (below) and decode it: 4 bytes
CRC32 (little endian, over the remaining 131068 bytes), then
NUL-separated `name=value` entries ending at an empty one:

```sh
rkdeveloptool rl 2048 256 env.bin
tail -c +5 env.bin | tr '\0' '\n' | grep -a -E '^(nerves_crumb|nerves_fw_[a-z]*|bootargs)='
```

After a kernel panic or watchdog reset, the previous boot's kernel log is in
pstore (ramoops, `rk3576-linux.dtsi`), mounted at `/sys/fs/pstore` by
erlinit. It survives only a warm reset, and only if nothing in the next
boot's loader overwrites that RAM (unverified for this loader).

## Maskrom: first flash and recovery

Hold BOOT on the IO board while applying power; the board enumerates on its
Type-C OTG port as `2207:350e`. Use `rk3576_spl_loader_v1.09.108.bin` from
this directory (Seeed's published `rk3576_spl_loader_v1.03.102.bin` is
truncated on their server and fails its CRC). `cs` needs a current
rkdeveloptool built from https://github.com/rockchip-linux/rkdeveloptool;
Debian's package predates it.

```sh
rkdeveloptool db rk3576_spl_loader_v1.09.108.bin   # RAM only, writes nothing
sleep 10; rkdeveloptool ld                         # wait for re-enumeration
rkdeveloptool cs 1                                 # 1 = eMMC (2 = SD, 9 = SPI NOR)
rkdeveloptool wl 0 recomputer.img                  # whole image (fwup complete), or:
rkdeveloptool wl 64 idbloader.img                  # just the loader
rkdeveloptool wl 16384 u-boot.itb
rkdeveloptool rd                                   # reset
```

The device re-enumerates after `db`: a `cs 1` sent 2 s later failed with
`ERR_DEVICE_WRITE_FAILED` and wrote nothing. Wait about 10 s and run `ld`
until the device is listed again.

`rl` read-back with this loader is valid only below LBA 65536 (32 MiB):
beyond it the loader returns 0xCC with success, and a transfer that crosses
the boundary is filler entirely. Keep read windows well below it (`rl 0
32768` covers GPT, both loader images and the env). Writes are not limited
(a full image matched by sha256 from Linux afterwards), but the rootfs and
data partitions cannot be verified by read-back this way.

The boot ROM always runs first, so a bad loader write is always recoverable
this way.

## The loader is never updated by firmware upgrades

`upgrade` and the fwup-ops tasks never write below LBA 32768 except the
env block: the loader has no A/B copy, so a power cut while it is written
leaves a board only maskrom recovers. Each rootfs carries the images its
system release built, at `/usr/share/recomputer/` (with `SHA256SUMS`), and
`recomputer-bootloader` compares or writes them on request:

```sh
recomputer-bootloader status        # per image: shipped vs eMMC sha256, match/differ
                                    # (exit 0 all match, 1 something differs)
recomputer-bootloader update --yes  # write what differs, then read the eMMC back and compare
```

`update` refuses unless the running rootfs is p3/p4 of the eMMC, the env
names that slot as active and it is validated. Writes end with an fsync. The
read-back drops the page cache and reads 4 KiB blocks with O_DIRECT, so it
compares what the eMMC holds, not what was just written to the cache. Once
it starts it ignores HUP/INT/TERM/PIPE, so a dropped SSH session cannot stop
it between the two images. It holds a lock in `/run` so two updates cannot
interleave. Not yet run on hardware.
