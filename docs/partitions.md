# 分区表

2026-12-31 在实机上 `printgpt` 打出来的，后来导出的文件大小也逐个对过。磁盘总共 `0x0e8f800000` 字节（`0x747c000` 个扇区）。

preloader 不在 GPT 里：`preloader_a` 对应 `/dev/block/mmcblk0boot0`，`preloader_b` 对应 `/dev/block/mmcblk0boot1`，各 4M。导出时从 boot1 读了 `preloader_boot1.bin`，偏移 `0x800` 开始是 `preloader_raw.img`，前面 0x800 是 `EMMC_BOOT` 头。

| # | 分区 | 偏移 | 大小 | 说明 |
|---:|---|---:|---:|---|
| 1 | `boot_para` | `0x8000` | `0x100000` = 1.00 MiB | 启动参数，没公开 |
| 2 | `recovery` | `0x108000` | `0x2000000` = 32.00 MiB | 原厂 recovery（独立分区） |
| 3 | `para` | `0x2108000` | `0x80000` = 524288 B | misc，没公开 |
| 4 | `expdb` | `0x2188000` | `0x1400000` = 20.00 MiB | 异常日志，没公开 |
| 5 | `vbmeta_system` | `0x3588000` | `0x800000` = 8.00 MiB | system AVB |
| 6 | `vbmeta_vendor` | `0x3d88000` | `0x800000` = 8.00 MiB | vendor AVB |
| 7 | `frp` | `0x4588000` | `0x100000` = 1.00 MiB | FRP 锁，没公开 |
| 8 | `nvcfg` | `0x4688000` | `0x2000000` = 32.00 MiB | 设备配置，没公开 |
| 9 | `nvdata` | `0x6688000` | `0x4000000` = 64.00 MiB | 设备唯一，没公开 |
| 10 | `md_udc` | `0xa688000` | `0x169a000` = 22.60 MiB | metadata 分区，没公开 |
| 11 | `metadata` | `0xbd22000` | `0x2000000` = 32.00 MiB | 加密元数据，没公开 |
| 12 | `protect1` | `0xdd22000` | `0x800000` = 8.00 MiB | 保护信息，没公开 |
| 13 | `protect2` | `0xe522000` | `0xade000` = 10.87 MiB | 保护信息，没公开 |
| 14 | `seccfg` | `0xf000000` | `0x800000` = 8.00 MiB | BL 锁状态，没公开 |
| 15 | `sec1` | `0xf800000` | `0x200000` = 2.00 MiB | 安全数据，没公开 |
| 16 | `proinfo` | `0xfa00000` | `0x300000` = 3.00 MiB | 设备唯一（SN 等），没公开 |
| 17 | `md1img` | `0xfd00000` | `0x6400000` = 100.00 MiB | 基带固件 |
| 18 | `spmfw` | `0x16100000` | `0x100000` = 1.00 MiB | SPM 固件 |
| 19 | `sspm_1` | `0x16200000` | `0x100000` = 1.00 MiB | SSPM |
| 20 | `sspm_2` | `0x16300000` | `0x100000` = 1.00 MiB | SSPM 备槽 |
| 21 | `gz1` | `0x16400000` | `0x1000000` = 16.00 MiB | GZ |
| 22 | `gz2` | `0x17400000` | `0x1000000` = 16.00 MiB | GZ 备槽 |
| 23 | `nvram` | `0x18400000` | `0x4000000` = 64.00 MiB | 设备唯一（IMEI/NV 等），没公开 |
| 24 | `lk` | `0x1c400000` | `0x100000` = 1.00 MiB | Little Kernel 引导 |
| 25 | `lk2` | `0x1c500000` | `0x100000` = 1.00 MiB | LK 备槽（和 lk 一样） |
| 26 | `boot` | `0x1c600000` | `0x2000000` = 32.00 MiB | 内核+ramdisk；刷机常用 |
| 27 | `vendor_boot` | `0x1e600000` | `0x4000000` = 64.00 MiB | 64MB 全零，这版 ROM 没用 |
| 28 | `logo` | `0x22600000` | `0x800000` = 8.00 MiB | 开机 logo |
| 29 | `dtbo` | `0x22e00000` | `0x800000` = 8.00 MiB | 设备树覆盖 |
| 30 | `tee1` | `0x23600000` | `0x500000` = 5.00 MiB | TEE |
| 31 | `tee2` | `0x23b00000` | `0x500000` = 5.00 MiB | TEE 备槽 |
| 32 | `super` | `0x24000000` | `0x1a93d6000` = 6803.84 MiB | 动态分区容器（system+vendor+product，7.13GB） |
| 33 | `vbmeta` | `0x1cd3d6000` | `0xc2a000` = 12.16 MiB | AVB 元数据（镜像只有前 4096 字节有内容） |
| 34 | `cache` | `0x1ce000000` | `0x1b000000` = 432.00 MiB | 缓存，没公开 |
| 35 | `userdata` | `0x1e9000000` | `0xca2cf8000` = 51756.97 MiB | 用户数据，没导（--skip） |
| 36 | `otp` | `0xe8bcf8000` | `0x2b00000` = 43.00 MiB | OTP，没公开 |
| 37 | `flashinfo` | `0xe8e7f8000` | `0x1000000` = 16.00 MiB | flash 信息，没公开 |

## 说明

这些是 2026-12-31 实机只读导出的分区，`userdata` 按 `--skip=userdata` 跳过了，`preloader_boot1.bin` 是从 boot1 单独读的。

Release 里只放了 `boot`、`recovery`、`lk` 和 preloader；其余镜像（包括 `super`、`cache`、`nvram` 这些）都导到本地备份了，只是没有公开上传。想要的话按 `README.md` 和 `docs/mtkclient.md` 从自己的机器上导。哪些分区是设备自己的数据，`docs/verification.md` 里有写。

