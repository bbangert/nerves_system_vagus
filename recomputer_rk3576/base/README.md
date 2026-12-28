# Nerves System for the Seeed reComputer RK3576 Module Dev Kit

A [Nerves](https://nerves-project.org) system for the Seeed reComputer
RK3576 Module Dev Kit: Seeed's RK3576 eMMC system-on-module on the
"reComputer RK3576 IO Board V1.0". Rockchip RK3576 (4x Cortex-A72 +
4x Cortex-A53, Mali-G52 MC3), one Gigabit Ethernet port, WuQi WQ9201S
WiFi/Bluetooth, HDMI and DisplayPort (Type-C), a microSD slot and an M.2
M-key slot. It boots from the SoM's eMMC and uses the Rockchip vendor
kernel and mainline U-Boot. The kernel is the vendor 6.12 line. Firmware
built from this branch was booted on the board (devkit with an RK1820 card)
by A/B OTA from the 6.12 trial build; see "6.12 trial results" below. Every
table row below was measured on the vendor 6.1 kernel (`rk-6.1-rkr7.2`)
unless it says 6.12; the NPU, Mali, MPP and RGA driver versions are the same
on 6.12.

**Status:** boots on hardware. A `complete` image flashed over MaskROM
booted first try, SSH is up about 15 s after reset, and OTA to the other
slot, automatic rollback of an unvalidated slot and manual revert all
work. The GPU, NPU, RGA and hardware video codecs also work from a product
layer. See [Hardware support](#hardware-support) for what has and has not
been exercised.

![reComputer RK3576 IO Board, top and bottom view](assets/recomputer-rk3576-mainboard.webp)

In the picture: the Maskrom button is the BOOT key held at power-on for the
MaskROM flash, and the USB Type-C port is the OTG port cabled to the
flashing host. The 4-pin cooling fan interface is the `pwm-fan` header, and
the CR2032 holder is the RTC backup battery. The RK1820 card sits in the
M.2 slot; its 2-pin lead goes to the 12 V power connector and is the card's
power supply, so the PCIe link needs it plugged in.

## Which board this is

This system is for the **module** kit: an RK3576 eMMC SoM plugged into the
IO board, kernel device tree `rk3576-recomputer-rk3576-module-devkit`.

Seeed also sells an older, similarly named all-in-one **"reComputer RK3576
Dev Kit"** (SPI NOR flash, two Gigabit Ethernet ports, AIC8800 WiFi). It is
a **different board and is not supported** by this system. Armbian's
mainline device tree and U-Boot files for "reComputer RK3576" describe that
board, not this one.

Do not tell the two apart by the kernel's DT `model` string: the module
kit's stock device tree reports "ReComputer RK3576 Dev Kit" as well. Look
for the absence of SPI NOR and for a single Ethernet port instead.

## Boot architecture

The RK3576 BootROM tries eMMC, then the SD card, then USB MaskROM. The
eMMC SoM has no SPI NOR (the footprint is unpopulated), so the whole boot
chain lives on the eMMC. The IO board's BOOT key (the Maskrom button)
straps the board into MaskROM. The BootROM always runs first, so a bad
write to the eMMC is always recoverable over USB.

```
BootROM (eMMC -> SD -> USB MaskROM)
  |
  v
idbloader.img @ LBA 64       DDR TPL v1.08 + U-Boot SPL
  |
  v
u-boot.itb @ LBA 16384       U-Boot proper + BL31 (FIT)
  |
  v
env @ 1 MiB (LBA 2048)       first 128 KiB of GPT p1; nerves_init picks the slot
  |
  v
bootfs, p2 (FAT)             Image.<slot> + <board>.<slot>.dtb   (extlinux/ as fallback)
                             <board> = rk3576-recomputer-rk3576-module-devkit
  |
  v
rootfs-a p3 / rootfs-b p4    squashfs, root=PARTUUID=<slot GUID>
```

- **U-Boot** is mainline v2027.01-rc5 built by Buildroot from
  `generic-rk3576_defconfig` plus `uboot/emmc.fragment`. There is no
  board-specific U-Boot support for this SoM; the generic RK3576 target
  boots it.
- **rkbin blobs** (committed under `uboot/rkbin/`, packed by binman): DDR
  init `rk3576_ddr_lp4_2112MHz_lp5_2736MHz_v1.08.bin` (the build the
  factory loader carries) and BL31 `rk3576_bl31_v1.25.elf`. Provenance and
  hashes: `uboot/rkbin/README.md`.
- **Loader offsets** (512-byte sectors): `idbloader.img` at sector 64 and
  `u-boot.itb` at sector 16384, both raw and outside every partition.
  binman's combined `u-boot-rockchip.bin` is not used: its padding would
  overwrite the env.
- **Env**: a single raw 128 KiB copy at byte 1 MiB of the eMMC user area
  (start of GPT p1). A missing or corrupt env makes U-Boot fall back to its
  default environment, whose `bootcmd` is `bootflow scan`; that boots
  `extlinux/extlinux.conf` from bootfs.
- **A/B and validation** follow the standard Nerves model. Upgrades write
  only the inactive slot. New firmware boots unvalidated and U-Boot
  reverts to the previous slot unless the application calls
  `Nerves.Runtime.validate_firmware/0`. A fresh `complete` flash is marked
  validated. The extlinux fallback always names the last validated slot.
- **The loader is written only by the fwup `complete` task** (factory
  flash) and by the opt-in `recomputer-bootloader` tool. An OTA upgrade
  never writes below sector 32768 except the env block: the loader has no
  A/B copy, so a power cut while it is written would need MaskROM
  recovery.
- Linux never mounts bootfs; only U-Boot and fwup touch it.

The breadcrumb scheme and the reasoning behind each choice are in
[uboot/README.md](uboot/README.md).

### eMMC layout

512-byte sectors; the disk is `/dev/mmcblk0` in Linux and `mmc 0` in
U-Boot.

```
LBA 0        +-------------------------------+
             | protective MBR + primary GPT  |
LBA 64       +-------------------------------+
             | idbloader.img                 |
LBA 2048     +-------------------------------+  1 MiB
             | p1 env (128 KiB used of 1 MiB)|
LBA 4096     +-------------------------------+  2 MiB
             | unused                        |
LBA 16384    +-------------------------------+  8 MiB
             | u-boot.itb                    |
LBA 32768    +-------------------------------+  16 MiB
             | p2 bootfs, FAT, 256 MiB       |
LBA 557056   +-------------------------------+  272 MiB
             | p3 rootfs-a, 512 MiB          |
LBA 1605632  +-------------------------------+  784 MiB
             | p4 rootfs-b, 512 MiB          |
LBA 2654208  +-------------------------------+  1296 MiB
             | p5 data, ext4, 512 MiB min    |
             +-------------------------------+
```

| Region | Start (LBA) | Byte offset | Size | Contents |
| --- | --- | --- | --- | --- |
| MBR + GPT | 0 | 0 | 34 sectors | protective MBR + primary GPT |
| `idbloader.img` | 64 | 32 KiB | up to 992 KiB | DDR init + SPL (raw) |
| p1 `env` | 2048 | 1 MiB | 1 MiB | LBA 2048-4095; the Nerves U-Boot env is its first 128 KiB (LBA 2048-2303) |
| unused | 4096 | 2 MiB | 6 MiB | LBA 4096-16383 |
| `u-boot.itb` | 16384 | 8 MiB | up to 8 MiB | U-Boot proper + BL31 (raw) |
| p2 `bootfs` (FAT) | 32768 | 16 MiB | 256 MiB | `Image.a/b`, per-slot dtbs, `extlinux/` |
| p3 `rootfs-a` | 557056 | 272 MiB | 512 MiB | squashfs |
| p4 `rootfs-b` | 1605632 | 784 MiB | 512 MiB | squashfs |
| p5 `data` (ext4) | 2654208 | 1296 MiB | 512 MiB minimum | application data, mounted at `/data` |

`data` is marked `expand`: fwup grows it to the end of the disk when it
writes a device directly. An image file, as used for the MaskROM flash
below, keeps the 512 MiB minimum, and the kernel then logs "GPT: Alternate
GPT header not at the end of the disk". The base does not grow it itself:
the `expand-data` task in `ops.fw` (`/usr/share/fwup/ops.fw`) rewrites the
GPT to the real disk size, writing only LBA 0-33 and the backup GPT at the
tail, and a product runs it on first boot, then reboots and runs
`resize2fs /dev/rootdisk0p5`. It refuses a disk without this system's slot
metadata in the env, or whose `nerves_fw_layout` (recorded by `complete`)
differs from the layout `ops.fw` was built with. A disk flashed before that
variable existed, with the stock layout above, needs
`fw_setenv nerves_fw_layout 2048,32768,557056,1605632,2654208` first.

Measured on a board flashed before the variable existed: after that
`fw_setenv`, `fwup -t expand-data -d /dev/rootdisk0 /usr/share/fwup/ops.fw`,
a reboot and an online `resize2fs /dev/rootdisk0p5`, `/root` grew from
488 MiB to 56.1 GiB on the 58.2 GiB eMMC. The loader areas were
byte-identical before and after, and the "Alternate GPT header" warning was
gone.

## Hardware support

Measured on one board running this system. The GPU, NPU, RGA and MPP
results were measured from inside an app container on the Vagus product
system built on this base (Vagus 0.17.0), with the public
[`rockchip_probe`](https://github.com/bbangert/ha-bench-addons/tree/main/rockchip_probe)
bench app 0.2.0; the userspace libraries come from that app's image. They
show that each block works, not how fast a given workload runs. An OTA
through the product's update path, from a local build to a released build,
was validated across a reboot with the loader areas byte-identical.

| Feature | Status | Notes |
| --- | --- | --- |
| Boot | Yes | Mainline U-Boot v2027.01-rc3 `generic-rk3576` + DDR TPL v1.08. Kernel log starts at about 3.8 s; SSH is open about 15 s after reset (5 warm boots: 14.6 to 16.1 s) and about 10 s after power-on by the kernel clock (3 power cycles, 3 clean boots) |
| A/B OTA | Yes | OTA to the other slot, automatic rollback of an unvalidated slot on the next reboot, a validated slot persisting, and manual revert all pass. The loader areas (LBA 64-2047, 16384-32767) stay byte-identical and a steady-state reboot leaves the env block byte-identical |
| RAM | Yes | `MemTotal` 8125516 kB. `memtester 1024M 1` passed (all tests ok, about 7 min) with the shipped DDR TPL v1.08. `memtester` is included for checking the DDR init |
| eMMC | Yes | HS400 enhanced strobe, 200 MHz, 8-bit. The kernel's Rockchip vendor-storage options are off so the kernel cannot write into the loader area |
| Ethernet | Yes | One GbE: GMAC0 + Realtek RTL8211F (`CONFIG_REALTEK_PHY`). DHCP works. `eth0` takes the EEPROM MAC (the pre-run hook was run on the board; U-Boot's cpuid-derived one before). See Ethernet MAC |
| WiFi (WQ9201S) | Yes | Station mode with WPA2-PSK (CCMP, 5 GHz channel 36, -79 dBm: joined and got DHCP in 20 s) and WPA3-SAE on an SAE-only network with management-frame protection required (5 s); SSH over `wlan0` works. AP mode and `p2p0` are untested. Out-of-tree `wq_wlan` 2.2.3.94 loads from the pre-run hook; `wlan0` and `p2p0` appear after about 7 s. `RegData_0x_4366.bin` firmware lookups fail harmlessly. The Broadcom `bcmdhd` driver is not built (absent from `lsmod`; only `wq_wlan`, `cfg80211` and `hci_uart` are loaded, plus Rockchip's `btrk` on 6.1, which 6.12 does not have) |
| Bluetooth | Yes (with a product layer) | WQ9201S, H4 over UART4 (`/dev/ttyS4`). The base provides `hci_uart` and the H4 line discipline only and ships no BlueZ; BlueZ and the attach step are a product-layer concern (after `wlan0` exists, since the WiFi driver downloads the BT firmware). Measured with BlueZ 5.86 from the nerves_system_vagus product layer, once `wlan0` exists: `btattach -B /dev/ttyS4 -N -P h4 -S 1500000` gives `hci0` (Bus UART) with a real BD address and no HCI errors, and `bluetoothd` discovers LE devices (10 seen in a 10 s scan). With the product layer's supervised attach, Home Assistant sees BLE devices. BlueZ up to at least 5.87 needs upstream commit 12f5eb726c6e (btattach: use cfsetspeed) when built against glibc 2.42 or newer, otherwise `btattach -S` sets a wrong baud rate |
| microSD | Untested | Slot on the IO board |
| RTC (PCF85063) | Partial | Readable and settable (on 6.12 it registers and sets the system clock, with no `dev_pm_attach_wake_irq` WARNING). The test unit has no backup battery, so the kernel logs "Power loss detected, invalid time" at every cold boot until the clock is set; hold-over across power-off is untested |
| EEPROM | Yes | AT24 at `/sys/bus/i2c/devices/2-0050/eeprom`: bytes 0-29 `rk35xx01A0SN` + serial, then at offset 32 the MAC as ASCII, e.g. `2C:F7:F1:xx:xx:xx` |
| Watchdog | Partial | Synopsys DesignWare via `nerves_heart`, 44 s timeout. Applications must complete the heart init handshake or heart reboots the board. Only the handshake was tested; a watchdog-forced reset was not |
| Crash logs (pstore) | Yes | A forced panic (`echo c > /proc/sysrq-trigger`, `kernel.panic` = 10) rebooted back to the same slot, SSH was open again 24 s after it dropped, and `/sys/fs/pstore/dmesg-ramoops-0` held the panic log: ramoops survives a warm reset |
| Fan | Yes | The 4-pin cooling fan header, `pwm-fan`: PWM 255 gives 9662 rpm, 128 gives 5566 rpm, 0 stops it; the thermal governor spins it by itself under load |
| Thermals | Yes | Idle 30.5 C; 8 cores busy for 2 min 40.7 C with no throttling (big cores stay at 2208 MHz) |
| User LED | Yes | `user-led` with the heartbeat trigger; seen blinking on the board |
| HDMI | Untested | Kernel framebuffer console on `tty1`; a KMS application takes the display over |
| DP / Type-C | Untested | The Type-C port is OTG with DisplayPort alt-mode (AW35615 controller) |
| USB host | Partial | The hub enumerates; no device tested |
| Audio (ES8311) | Partial | ALSA cards `es8311`, `hdmi0` and `dp0` are present; playback untested. On 6.12 the codec is the mainline driver and the tree's own routes register the card (armbian `10e4a7539b`; this repo's former `linux/0003` is gone): `rockchip-es8311` is card 0 with `pcmC0D0c` and `pcmC0D0p`, and dmesg has no "Failed to register card" or "Failed to add route". Playback and capture quality and gains were not checked. Measured on the earlier pin (996d7248), the mainline driver ignored Seeed's gain and volume DT properties and capture needed the `Differential Mux` control on `MIC1P-MIC1N`; the current pin's driver (armbian `f594551be8`) restores the vendor reset, the `Mic1p-Mic1n` default, the volume properties and the capture high-pass filter, which has not been exercised on this board |
| GPU (Mali-G52 MC3) | Yes | OpenGL ES 3.2 through GBM on `/dev/dri/card0` with no display connected: complete FBO, exact pixel read-back. Kernel driver and userspace DDK are both g29p1. Surfaceless EGL does not work; use GBM on the card node. On 6.1 the OPP table failed to load ("no supported OPPs") so the GPU ran without devfreq; rendering was unaffected. On 6.12 `linux/0002` lets the SoC OPP table load: devfreq is present with `simple_ondemand`, 300-900 MHz in 100 MHz steps, and no `opp-supported-hw` errors |
| NPU (RKNPU) | Yes | Driver 0.9.8 with librknnrt 2.3.2, which was measured on 0.2.0; `package/librknnrt` now pins 2.5.0, which is built and ships on 0.3.0 but whose `rknn_init` and inference have not been run on the board: Rockchip's resnet18 example returns the reference top-5 and runs about 136 inferences per second in a loop (6.96 ms average) |
| RGA | Yes | RGA2 Pro, librga 1.10.5. A letterbox conversion (NV12 to RGB, BT.601 limited) matches a CPU reference and takes about 2.2 ms against 15.9 ms on the CPU; 500 consecutive jobs gave identical output. Works with buffers from the `system`, `system-uncached` and `rk-dma-heap-cma` dma-heaps and with plain user memory; RGBA resize on the `reserved` dma-heap fails. The base ships no librga |
| MPP (video codecs) | Yes | Hardware H.264 decode (`h264d_vdpu383`) and H.265 decode (`h265d_vdpu383`) of 720p test clips, 150/150 frames each; hardware H.264 encode (`hal_h264e_vepu510`), 30/30 frames. No MPP userspace is built here; the libraries come from the app's image |
| PCIe M.2 M-key | Yes | With the RK1820 card seated and its 2-pin lead plugged into the 12 V power connector, the link comes up Gen2 x1 about 6 s into boot and the card enumerates as `0000:01:00.0 [1d87:182a]`; with the lead unplugged the kernel logs "PCIe Link Fail, LTSSM is 0x3". Only this card was tried; no NVMe SSD was tested |
| Cameras / CSI | Not supported | Camera sensor drivers are not built |
| RK1820 accelerator | Partial | The host driver `pcie-rkep` is built as a module and loads at boot when the card (`1d87:182a`) is present, creating `/dev/pcie-rkep-0000:01:00.0`. The card also needs Rockchip's RKNN3 runtime v1.2.0 (card firmware, `pcie_upgrade_tool`, `rknn3_transfer_proxy`, `librknn3_api`), which is not part of this system (Rockchip publishes it without a redistribution licence). Run by hand, firmware push then proxy brought the card to `rknn-smi`: Online, Health OK, RM1820MC0-F, 2560 MB memory; the firmware must be pushed again after every power-on. Until the firmware is loaded the card's fan runs at full speed; afterwards the card's firmware controls it (0 % duty at 25 C, fan stopped). The `pwm-fan` header is unrelated. Run by hand, the runtime ran inference on the card: MobileNetV2 in 3.1 ms per model run, a YOLOX-s 640 model in 34 ms. Nothing starts the card at boot |

### Ethernet MAC

The kernel's gmac0 has no nvmem cell and vendor storage is off, so the MAC
would stay U-Boot's `ethaddr`, derived from the SoC's cpuid (a locally
administered address such as `ea:54:63:xx:xx:xx`).
`/usr/sbin/recomputer-pre-run` runs before Erlang starts, reads the 17 ASCII
characters at EEPROM offset 32 and sets them on `eth0` with `ip link set`.
Verified on the board: `eth0` came up with the EEPROM MAC. The address must be
six colon-separated hex pairs, not all zero, and not multicast or broadcast.
On anything else (EEPROM missing, blank or invalid; no `eth0`) it keeps
U-Boot's address and logs one line to the kernel log. It waits at most one
second for the EEPROM and `eth0`.

### Early hook

erlinit honours a single `--pre-run-exec` and waits for it before starting
Erlang. This system sets it to `/usr/sbin/recomputer-pre-run`, which sets
the MAC and then calls `/usr/sbin/wq9201s-load` (loads `hci_uart` and
`wq_wlan`; in the background, because the driver downloads firmware over
SDIO), then `/usr/sbin/rk1820-load`, which loads `pcie-rkep` only when PCI
`1d87:182a` (the RK1820 card) is present; it waits for the card in the
background for up to 30 s of uptime, because rk-pcie probes in a kernel
thread and the link can come up after the hook runs.
A product layer that overrides the hook must call `recomputer-pre-run`.

Kernel: [armbian/linux-rockchip](https://github.com/armbian/linux-rockchip)
branch `rk-6.12-rkr1.1` (6.12.81), pinned by commit in `nerves_defconfig`.
The board's device tree is already in that tree. `linux/0001` enables the
watchdog node; `linux/0002` drops the GPU OPP override in the Seeed common
dtsi, which strips the OPPs' `opp-supported-hw` masks so every OPP is
rejected by the vendor Mali driver (Seeed's tree rebuilds the table that way
for Panfrost); `linux/0004` drops `wakeup-source` from the RTC, whose driver
arms its wake IRQ itself (with the property the second attach WARNs at every
boot). The tree already carries
Rockchip's pcie-rkep reset-locking commit, which the RK1820 runtime expects;
`scripts/check-rkep-locking.sh` asserts it is still there. The configuration is the in-tree
`rockchip_linux_defconfig` plus `linux/rk3576.config` and
`linux/nerves.config`.

### 6.12 trial results

Observed 2026-12-08 on the module devkit with an RK1820 card, firmware built
from this branch, A/B OTA from the 6.12 trial build, validated in about 40 s:

- ES8311 card, GPU devfreq and the RTC are as described in the table rows
  above. Kernel taint is only the out-of-tree module flag (`wq_wlan`).
- RK1820: `pcie-rkep` loads, the firmware is pushed, the card reports
  "Online, health OK". Ethernet, `wlan0`, `hci0`, Home Assistant and Matter
  are up.
- The DMC still has no devfreq (unbound, as on 6.1); the encoder OPP and
  OP-TEE messages are unchanged from 6.1.
- Video/NPU pipeline benchmark, run on the first 6.12 trial build (before
  `linux/0002`-`0004`), against the same test on 6.1.172 the day before on
  the same board: MPP H.264 decode, RGA, then YOLOv9-s INT8 on the built-in
  NPU (RKNPU 0.9.8), 9-16 cameras, 120 s per case. Full-frame 9-camera case:
  latency p50 284 ms to 53 ms, 42.3 to 44.9 passes/s, CPU 1.35 to 0.65
  cores. 16-camera region case: frames missed 17.0% to 9.5%. No kernel
  messages during the runs. The cause of the gain is not established; DDR
  scaling is ruled out, as the DMC is unbound on both kernels. One run per
  kernel.
- Not re-measured on 6.12: HDMI/DP output, USB3 and Type-C DP alt-mode (the
  usbdp PHY DT rework), SD card, fresh-flash install, rollback after failed
  boots, idle power, video encode, long soak.

Expected 6.12 boot-log errors, none a fault: `optee` "api uid mismatch" (the
loader carries no OP-TEE, only BL31); `mpp_rkvenc2` "failed to init opp info"
(the SoC dtsi gives the encoder no OPP table, so it runs at its fixed clock);
`rockchip-dmc` "failed to add opp table" (the SoC DMC table lacks
`rockchip,supported-hw`, so DDR stays at the loader's rate, as on 6.1);
`rockchip-cpufreq` "failed to get cpu0 clk" (a probe deferral; it binds once
the SCMI clocks are up).

## Building

Linux (or the Nerves Docker build environment) is required:

```sh
mix deps.get
mix compile
```

### Using in an application

The package is not on Hex; depend on this repository. The `v0.3.1` tag's CI
build attaches the system artifact to the GitHub release, and `mix` fetches
it through `artifact_sites`. The snippet below sets `compile: true`, which
builds from source instead (takes a long time cold); drop it to use the
artifact:

```elixir
@all_targets [:recomputer_rk3576]

# in deps():
{:nerves_system_recomputer_rk3576,
 github: "bbangert/nerves_system_recomputer_rk3576",
 runtime: false, targets: :recomputer_rk3576, nerves: [compile: true]}
```

Then set the target for every mix command:

```sh
export MIX_TARGET=recomputer_rk3576
mix deps.get
mix firmware
```

## First flash over MaskROM

The eMMC is flashed from a host over USB in MaskROM mode; `mix burn` does
not apply. The sequence below flashed a board end to end.

1. Build the image from the firmware (`complete` writes the loader, the
   env and slot A):

   ```sh
   fwup -a -d recomputer.img -t complete -i <firmware>.fw
   ```

2. Hold the Maskrom (BOOT) button on the IO board while applying power, with the Type-C
   OTG port connected to the host. The board enumerates as `2207:350e`.

3. Flash:

   ```sh
   rkdeveloptool ld                                          # lists a Maskrom device
   rkdeveloptool db uboot/rk3576_spl_loader_v1.09.108.bin    # runs in RAM, writes nothing
   sleep 10; rkdeveloptool ld                                # wait for the loader to re-enumerate
   rkdeveloptool cs 1                                        # 1 = eMMC (2 = SD, 9 = SPI NOR)
   rkdeveloptool rfi                                         # flash info: SAMSUNG 59640 MB here
   rkdeveloptool wl 0 recomputer.img
   rkdeveloptool rd                                          # reset
   ```

   The device re-enumerates after `db`. A `cs 1` sent 2 s later failed with
   `ERR_DEVICE_WRITE_FAILED` and wrote nothing; wait about 10 s and run
   `ld` first. A 1.9 GB image took 114 s (about 16.6 MB/s).

Notes:

- Debian's packaged `rkdeveloptool` has no `cs` command. Build upstream
  master from https://github.com/rockchip-linux/rkdeveloptool (the
  flash used commit `304f073`).
- Seeed's own published `rk3576_spl_loader_v1.03.102.bin` is truncated on
  their server (182460 of 750016 bytes) and fails the tool's CRC check.
  This repository ships a loader that works with the tool instead,
  `uboot/rk3576_spl_loader_v1.09.108.bin` (Rockchip rkbin components,
  `LICENSES/LICENSE.rockchip-rkbin`).
- With this loader, read-back (`rl`) is only valid below sector 65536
  (32 MiB). Beyond it the tool returns 0xCC filler with a success exit
  code, and a read window that touches that range comes back as filler
  entirely, so keep windows well below it. Writes are not limited: after
  the flash the whole image matched by sha256 when read from Linux. Only
  the GPT, the loader, the env and the first part of bootfs can be
  verified by read-back over MaskROM.
- To rewrite only the loader: `wl 64 idbloader.img` and
  `wl 16384 u-boot.itb`, both from the build's `images/`.

### UMS alternative

Upstream `generic-rk3576_defconfig` is expected to enable Rockusb and UMS,
but this was not confirmed against this build's U-Boot `.config`, and the
board boots with `BOOTDELAY=-2`: U-Boot never stops at a prompt. With no
serial console there is no documented way to reach a U-Boot shell, so UMS
is not a supported flashing path here. Unverified.

## Debugging without a serial console

The development setup has no UART attached, so the system is built to be
debugged without one:

- **Env breadcrumbs.** U-Boot records `nerves_crumb`, the last boot stage
  reached, in the env before `booti`. It writes the env only when that or
  the A/B state changes, so steady-state boots write nothing and a crumb
  proves only that U-Boot ran since the last flash or state change. Read
  it with `fw_printenv` once Linux is up, or read the env block back
  over MaskROM (`rkdeveloptool rl 2048 256 env.bin`) and decode it. The
  stages and the decode command are in [uboot/README.md](uboot/README.md).
- **HDMI.** The kernel command line ends in `console=tty1`, so
  `/dev/console` and early userspace output appear on HDMI; kernel
  messages go to both the UART and HDMI. The IEx prompt is on `ttyFIQ0`
  (the UART) only.
- **pstore.** After a kernel panic or watchdog reset, the previous boot's
  kernel log is in `/sys/fs/pstore` (mounted by erlinit). It survives only
  a warm reset; a forced kernel panic left its log in `dmesg-ramoops-0`
  after the reboot. The watchdog-reset path was not tested.
- **User LED.** Dark: the U-Boot script never ran. Steady: it ran but no
  kernel took the LED. Blinking: Linux is running. Whether the pin is in
  GPIO mode at that point is unverified.

Debug UART, for reference only: UART0 at 1500000 8N1 (console `ttyFIQ0`),
on the IO board's 40-pin header: pin 8 TX, pin 10 RX, GND on pins 6, 9 or
14. The logic level was not measured, and no UART has been attached.

## Loader updates and recovery

OTA upgrades never touch the loader. To check or update it from a running
system, use the opt-in tool; the images in the rootfs are the ones this
system release built:

```sh
recomputer-bootloader status        # per image: shipped vs eMMC sha256 (exit 1 if any differs)
recomputer-bootloader update --yes  # write what differs, then read the eMMC back and compare
```

`update` refuses unless the running rootfs is p3 or p4 of the eMMC and the
env names that slot as active and validated. The read-back drops the page
cache and reads with O_DIRECT, so it checks the eMMC itself. Once started it
ignores hangups and Ctrl-C until both images are written and verified. It
has not been run on hardware.

If a loader write goes wrong the board will not boot, but the BootROM
still enters MaskROM: repeat the first-flash steps, or just the two loader
`wl` commands.

**Factory restore:** Seeed's stock image can be written back over MaskROM
with the same `ld` / `db` / `cs 1` / `wl 0` / `rd` sequence, using
Seeed's own whole-disk image. The read-back limit above applies to
verifying it.

## Licenses and provenance

This system is derived from
[bbangert/nerves_system_rock_4d](https://github.com/bbangert/nerves_system_rock_4d)
v0.2.5 (originally
[isaiahdw/nerves_system_rock_4d](https://github.com/isaiahdw/nerves_system_rock_4d),
for the Radxa ROCK 4D); the build scaffolding, fwup configuration and
kernel patch originate there.

The WQ9201S WiFi/BT driver is GPL-2.0 (c) WuQi Micro, built from Seeed's
`wq9201s-wifi-bt-dkms`. Its firmware (`wq9201_*.bin`) and
`wq_wlan_settings.ini` are WuQi proprietary binaries, redistributed under
Seeed's vendor permission for use with WQ9201S modules. The Rockchip DDR
and BL31 blobs, libmali and librknnrt are proprietary as well. See
[NOTICE](NOTICE) and `LICENSES/LICENSE.wq9201s` for the licensing map;
built firmware images contain proprietary firmware alongside GPL
components.
