# IVMI S17 Pro mini（S17Promini）固件获取与 BROM 指南

> **本仓库由 DSH（DeepSeek Harness）辅助制作（资料整理、脚本、文档）**

这台小手机是 IVMI 的 S17 Pro mini，系统里的产品名是 S17Promini，联发科 MT6765，Android 12。它的系统固件没有公开过；官方 OTA 包是从系统自带的更新服务器里套出来的，完整分区是用 BROM + mtkclient 从实机只读备份的。

这里记的是整个过程、要用到的脚本，以及固件从哪下。仓库正文里没有固件文件；Release 里只放了 boot、recovery、lk 和 preloader（见下面），其余镜像按提到的方法自己从实机导。

用 mtkclient 连它要带匹配的 preloader（从 OTA 包里解出来的 `preloader_raw.img`）。不带的话会卡在 DA2 不动，手机黑屏，只能等电池耗完。我们前两次就是这么卡住的，一次等了十几小时，一次等了差不多 28 小时。带上以后 `printgpt` 和全量备份都能正常跑完。

还有一个坑是参数顺序：`--preloader` 要写在 `printgpt` 后面。写成 `mtk.py --preloader=... printgpt` 会被子命令的默认值覆盖成空，等于没带。`script` 模式没这个问题（放 `script` 前面就行），因为 `script` 子命令没有这个选项。

## 固件从哪下

官方 OTA 包（就是系统更新里下的那个 `update.zip`，从 20251218_1820 升到 20260409_1113）：

<https://cdn.redstone.net.cn/Uploads/pkg/101649/315838/1775714026355.zip?auth_key=1799236373-0-0-5a4dbb799e693c507dac6fe1bacd701c>

- 大小 874,166,980 字节
- SHA-256 `48db95e402e08f7d30903f5999b82f8367b1a7c98eacae5bf5f95f37c82e7c6d`
- MD5 `8c6c9263b6c2b0cf94deccf233e2d9d4`
- 这是红石 FOTA 服务器返回的 CDN 链接，带 `auth_key`，**2027-01-06 19:52:53（北京时间）过期**。过期后可以照 `docs/ota.md` 里的请求格式自己再问服务器（要用旧版本号）。

包是块级增量包（`ota-type=BLOCK`），**不能直接刷**。里面全量的是 preloader（raw/emmc/ufs）、lk、dtbo、tee、gz、spmfw、sspm、vbmeta 这些；boot、md1img、system/vendor/product 只有补丁。

解出 mtkclient 要用的 preloader：

```powershell
tar -xf update-20260409-1113.zip preloader_raw.img
```

`preloader_raw.img` 235,688 字节，SHA-256 是 `884b5bba989fcd26a0d5b134926635f8cc1bd57c169e17b660263cd53069291e`（这个也是实机 boot1 里那份，偏移 0x800 后面）。解出来放到仓库根目录，或者跑脚本时用 `-Preloader` 指定。

我们从实机只读导出过全部 36 个 GPT 分区（跳过 userdata）加 boot1 的 preloader（`boot`、`recovery`、`super` 等）。**Release 里只放了 `boot`、`recovery`、`lk` 和 preloader**，`super`、`dtbo` 这些没公开上传；想要完整的按 `docs/mtkclient.md` 从自己的机器上导就行，方法就是这里教的。

Release：<https://github.com/XingXuanGENE/S17Promini-firmware-guide/releases/tag/v1.0-20260409_1113>

Release 里的文件：

- `boot.bin`：33,554,432 字节（`boot` 分区原样）
- `recovery.bin`：33,554,432 字节（`recovery` 分区原样）
- `lk.bin`：1,048,576 字节（`lk` 分区；`lk2` 和它一样）
- `preloader_raw.img`：235,688 字节（mtkclient 用这个）
- `preloader_boot1.bin`：4,194,304 字节（boot1 原样，偏移 0x800 后面是 preloader_raw）
- `preloader_emmc.img` / `preloader_ufs.img`：237,736 字节（`EMMC_BOOT` 头 + preloader_raw）
- `SHA256SUMS.txt`：上面这些的校验值

校验记录在 `docs/verification.md`。

## 机器本身

- 型号：IVMI S17 Pro mini，device 和 product 都是 `S17Promini`
- SoC：MT6765 / MT8768t，8 核 Cortex-A53，arm64
- 系统：Android 12，内核 4.19.191（`Thu Apr 9 11:18:00 CST 2026`）
- 构建号：`R65K3K4R1A_PMZ_W1_3O_S_S17_Pro_mini_QWT_M01_20260409_1113`，incremental `mp1V15240`
- 屏幕 384×854，density 180；4G 内存 + 64G 存储
- 分区：非 A/B，动态分区（super），独立 recovery。GPT 一共 37 个分区；preloader 不在 GPT 里，是 `preloader_a` / `preloader_b`，对应 `mmcblk0boot0` / `mmcblk0boot1`，各 4M
- Bootloader 是锁着的（`ro.boot.flash.locked=1`、`verifiedbootstate=green`），`sys.oem_unlock_allowed=1`，user 版，ADB 没 root
- 同源的还有 lvmi、SOYES、万小蒂几个牌子的 S17 Promini，产品名都是 S17Promini

## 进 BROM

1. 手机关机，要彻底关机：屏幕黑着，不显示充电图标。插着线停在充电界面的那种不行，实测按双音量没反应，得先拔线等它黑屏。
2. 按住音量上 + 音量下不放。
3. 插 USB，继续按着，等电脑认到。

不插线、按住两个音量键直接开机，进的是工厂模式，不是 BROM。工厂模式的「版本信息」页里有 BB Chip、Build Time、Kernel Ver.、SW Ver. 这些；这台机器当时显示 `Build Time Thu Dec 18 18:20:33 2025`，后来推旧版本号就是拿它算的。

怎么知道进对了：

- 设备管理器里看到 `USB\VID_0E8D&PID_0003`
- mtkclient 日志里有 `Port - Device detected :)` 和 `BROM mode detected`
- 这时候 ADB 是不在线的。如果看到 `MT65xx Preloader`（没驱动，PID 2000）或者 adb 还在，那就不是 BROM，别跑工具。

跑完要退出：长按电源 10~15 秒复位。打印完 GPT 之后设备还留在 DA 模式，黑屏是正常的，按这个复位就行。万一又卡死（黑屏、USB 设备消失），只能拔线等电池耗完，急的话拆后盖断电池。

## 为什么之前会卡死

没带 preloader 的时候，日志走到这里就不动了：

```
DAXFlash - Successfully received DA sync
DAXFlash - DRAM config needed for: 13014e47314a3950
DAXFlash - No preloader given. Searching for preloader
DAXFlash - [LIB]: No preloader given. Operation may fail due to missing dram setup.
DAXFlash - Uploading stage 2...
DAXFlash - Upload data was accepted. Jumping to stage 2...
```

然后手机黑屏、USB 设备消失。原因是 BROM 阶段要往 DRAM 里写 EMI 配置，配置在 preloader 里；没给就过不了 DA2。

带上 `preloader_raw.img` 之后应该是这样：

```
DAXFlash - Successfully received DA sync
DAXFlash - Sending emi data ...
DAXFlash - DRAM setup passed.
DAXFlash - Sending emi data succeeded.
DAXFlash - Uploading stage 2...
DAXFlash - Boot to succeeded.
DAXFlash - Successfully uploaded stage 2
...
EMMC ID: G1J9P8
...
GPT Table:
```

所以看到 `No preloader given` 就马上拔 USB，别等。

## 备份

我们用的是 mtkclient 的 commit `cd25cf9`，加上 `patches/` 里那三个文件（Windows 11 + UsbDk 跑的）。怎么搭环境写在 `docs/mtkclient.md`。

看分区表：

```powershell
python mtk.py printgpt --preloader=preloader_raw.img
```

一次连接全量备份，跳过 userdata。`backup.script`：

```
printgpt
r preloader preloader_boot1.bin --parttype=boot1
rl partitions --skip=userdata
reset
```

```powershell
python mtk.py --preloader=preloader_raw.img script backup.script
```

或者用 `scripts/` 里的现成脚本（要传 mtkclient 的路径；preloader 默认找仓库根目录的 `preloader_raw.img`）：

```powershell
.\scripts\run_printgpt.ps1 -MtkClient 'D:\mtkclient' -Python 'python'
.\scripts\run_dump.ps1    -MtkClient 'D:\mtkclient' -Python 'python'
```

导出的是 36 个 GPT 分区（37 个里跳过 userdata）、`gpt.bin`、`gpt_backup.bin` 和 `preloader_boot1.bin`，一共 7.7G 左右。我们这边核对过：

- 36 个文件大小和 GPT 里写的长度一致，userdata 如预期没导出
- `gpt.bin` 和 `gpt_backup.bin` 内容一样
- lk/lk2、dtbo、tee1/tee2、gz1/gz2、sspm_1/2、spmfw、vbmeta 这些都和 OTA 里的全量镜像逐字节对上了（OTA 里写分区是从头写，后面补 0）
- `preloader_boot1.bin` 偏移 `0x800` 开始就是 `preloader_raw.img`，前面 0x800 是 `EMMC_BOOT` 头

过程见 `docs/verification.md`，哈希清单在 `docs/SHA256SUMS-backup-20261231.txt`。

## OTA 包

系统更新 App 是红石（Redstone）的，请求 `https://fota.redstone.net.cn:7100/service/request`，请求体里的 `swv` 要精确的完整版本号。当前版本查是 `Not found package`，随便编一个版本号是 `Not found version`，只有旧版本号才回 `success` 和下载地址。

旧版本号是 `R65K3K4R1A_PMZ_W1_3O_S_S17_Pro_mini_QWT_M01_20251218_1820`。工厂模式「版本信息」页里的 Build Time 是 18:20:33，版本号最后是 `20251218_1820`，正好那个分钟。在 16:00 到 19:00 里一分钟一分钟试，第 21 下中的。

请求格式、响应字段、包里有什么都写在 `docs/ota.md`。

## 分区

37 个 GPT 分区的偏移、大小和用途见 `docs/partitions.md`。

我们导出来的是：boot、recovery、vendor_boot、logo、dtbo、lk、lk2、tee1、tee2、gz1、gz2、sspm_1、sspm_2、spmfw、md1img、vbmeta、vbmeta_system、vbmeta_vendor、gpt.bin、gpt_backup.bin，还有 boot1 里的 `preloader_boot1.bin` 和 `super`（system+vendor+product 都在里面）。Release 里放了 `boot`、`recovery`、`lk` 和 preloader，其余（`super`、`dtbo`、`vendor_boot`、`logo` 等）没有公开上传。

没导的只有 userdata（`--skip=userdata` 故意跳过）。上面那 36 个 GPT 分区——包括 cache、nvram、nvdata、nvcfg、proinfo、protect1/2、seccfg、sec1、frp、metadata、md_udc、otp、flashinfo、boot_para、para、expdb——本地备份里全都有、`SHA256SUMS` 里也有它们的哈希，只是没公开上传：这些是设备自己的数据或每台不一样的。我们抓的日志、请求响应里也没有把 IMEI、utdid、ME_ID、SOC_ID、EMMC CID 这些写进来。

另外 vendor_boot 64M 是全零的，这版 ROM 没用它；lk 和 lk2 一样，tee1/tee2、gz1/gz2、sspm_1/sspm_2 也都一样。

## 校验

- 官方 OTA 包：SHA-256 `48db95e402e08f7d30903f5999b82f8367b1a7c98eacae5bf5f95f37c82e7c6d`、MD5 `8c6c9263b6c2b0cf94deccf233e2d9d4`，下完自己对一遍
- `preloader_raw.img`：235,688 字节，SHA-256 `884b5bba989fcd26a0d5b134926635f8cc1bd57c169e17b660263cd53069291e`
- Release 里 `boot.bin`、`recovery.bin`、`lk.bin`、`preloader_*` 的校验值在 Release 的 `SHA256SUMS.txt` 里
- 我们这边 dump 的哈希清单在 `docs/SHA256SUMS-backup-20261231.txt`（本地备份的，文件没上传）；自己导完可以用 `scripts/verify_sha256.py` 对一下

## 注意

- 这是在一台机器上折腾出来的记录，不是官方文档。批次或系统版本不一样的话别照搬，先只读看一眼。
- 没解锁 bootloader，没写过任何分区，备份都是只读的。BL 锁着的时候 fastboot 刷不了；解锁会清数据，没拿到完整原厂镜像之前也别回锁。
- OTA 是 20251218_1820 到 20260409_1113 的增量包，别拿去刷别的版本。
- 没有官网固件下载，公司也联系不上，包是它自己的更新服务器给的，备份是从手机里导的。
- 固件版权归原厂所有；仓库正文里没有固件文件，Release 里那几样（boot、recovery、lk、preloader）也只是备份。

## 参考

- lvmi S17Promini 的移植记录：<https://github.com/lvmi-S17Promini-dev/S17Promini_LineageOS>
- LineageOS 设备树：<https://github.com/lvmi-S17Promini-dev/android_device_lvmi_S17Promini>
- mtkclient：<https://github.com/bkerler/mtkclient>

## 许可

这个仓库的文档和脚本（README、docs、scripts）用 GPL-3.0，© 2026 XingXuanGENE，全文见 `LICENSE`。`patches/` 下的三个文件来自 bkerler/mtkclient，改过，也按 GPL-3.0（见 `patches/LICENSE`）。

固件和 OTA 包不适用这个许可，版权归原厂，见 `NOTICE.md`。
