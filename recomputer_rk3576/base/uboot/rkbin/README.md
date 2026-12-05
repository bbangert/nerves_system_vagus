# Rockchip rkbin blobs

The RK3576 DDR-init TPL and BL31 that U-Boot's binman packs into
`idbloader.img` (DDR init + SPL) and `u-boot.itb` (U-Boot proper + BL31).

Source: https://github.com/rockchip-linux/rkbin. License: `LICENSE` (also
`LICENSES/LICENSE.rockchip-rkbin`).

- **DDR v1.08** is the one the build uses (`ROCKCHIP_TPL` in
  `nerves_defconfig`): the factory loader on this board carries the same
  build (`DDR fcb0cfd52f cym 24/10/09-19:36:03,fwver: v1.08`). From commit
  `57296ad286255d98a3d409036a4b8560b6013b7d` ("rk3576: ddr: update to v1.08
  20241009"), git blob `2964568b078d9802dbc7c63979b336e8494bf55a`.
- **DDR v1.13 is not used by the build.** It stays in the tree so this board
  can be tried on it later by changing `ROCKCHIP_TPL`: it is the newer blob,
  proven with mainline U-Boot on the ROCK 4D, where v1.12 and older mis-sized
  a 6 GB part (row_3_4 with the second chip select high). From commit
  `14ece058efc139853642663800d86ed468923115`.
- **BL31 v1.24** and `LICENSE` are from commit
  `ecb4fcbe954edf38b3ae037d5de6d9f5bccf81f4`, the BL31 proven with mainline
  U-Boot on the RK3576 (ROCK 4D). The factory image runs v1.20 under a
  vendor U-Boot.

| File | rkbin path | sha256 |
| --- | --- | --- |
| `rk3576_ddr_lp4_2112MHz_lp5_2736MHz_v1.08.bin` | `bin/rk35/rk3576_ddr_lp4_2112MHz_lp5_2736MHz_v1.08.bin` | `7403cf1663d4b0c9d7c692014e0852e60f0d3977209ec75fa755c293f54e2d50` |
| `rk3576_ddr_lp4_2112MHz_lp5_2736MHz_v1.13.bin` | `bin/rk35/rk3576_ddr_lp4_2112MHz_lp5_2736MHz_v1.13.bin` | `f697151bdd09d31bf7a1e49d63796a6a200e81bf8f9a766c2e95c840e88fc0ce` |
| `rk3576_bl31_v1.24.elf` | `bin/rk35/rk3576_bl31_v1.24.elf` | `e2cf4e0e920dfe1daa6412c05f49dc7e5c0f9888d3a3e8eecc85fbe1e86a23d1` |
| `LICENSE` | `LICENSE` | `d2765124a2c24d71aba3cbc6cdd6975a5a297821264eb6c26378a4c16cd16e92` |
