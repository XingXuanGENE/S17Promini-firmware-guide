# 备份校验（2026-12-31）

- 机器：IVMI S17 Pro mini（S17Promini，MT6765，Android 12，非 A/B + super）
- 系统：`R65K3K4R1A_PMZ_W1_3O_S_S17_Pro_mini_QWT_M01_20260409_1113`
- 备份目录（当时）：`backup-20261231-102333`
- 方式：BROM + mtkclient（cd25cf9 加补丁），只读
- 流程：`printgpt` → `r preloader preloader_boot1.bin --parttype=boot1` → `rl partitions --skip=userdata` → `reset`

## 跑完的样子

```
DaHandler - All Dumped partitions success.
Reset command was sent. Disconnect usb cable to power off.
=== exit code 0 ===
```

`dump.log` 有 12.8 MB，大部分是进度条。

## 导出了什么

- `preloader_boot1.bin`：4,194,304 字节（boot1，也就是 `mmcblk0boot1`）
- `partitions/`：38 个文件，等于 36 个 GPT 分区（37 个里跳过 userdata）加 `gpt.bin` 和 `gpt_backup.bin`
- `gpt.bin` 和 `gpt_backup.bin` 内容完全一样
- 另外还有 `backup.script`、`dump.log`、`hwparam.json`、`.state`
- 总共约 7.7 GB，其中 `super.bin` 6.64 GiB

## 大小对 GPT

拿 `printgpt` 输出的偏移和长度跟导出的文件逐个比：

- 36 个全对上了；userdata 如预期不存在
- `super` 是 `0x1a93d6000`，即 7,134,339,072 字节，跟 GPT 一致
- `boot` 33,554,432；`recovery` 33,554,432；`vendor_boot` 67,108,864（内容全零，这版 ROM 没用）；`md1img` 104,857,600；`vbmeta` 12,754,944（镜像实际只有前 4096 字节，后面是 0）

分区文件的大小等于 GPT 里写的长度。像 `lk` 这种 1 MiB 的分区，镜像只有前 825,296 字节有内容，后面全是 0，OTA 写分区的时候也是这样。

## 跟 OTA 里的全量镜像对

官方 OTA 里有下面这些分区的完整镜像，拿来跟实机导出的文件从头逐字节比：

- `lk.img` 和 `lk.bin`、`lk2.bin` 开头一致，后面补 0；`lk.bin` 和 `lk2.bin` 相同
- `dtbo.img` 对 `dtbo.bin`，一致
- `tee.img` 对 `tee1.bin`、`tee2.bin`，一致；两个 tee 相同
- `gz.img` 对 `gz1.bin`、`gz2.bin`，一致；两个 gz 相同
- `sspm.img` 对 `sspm_1.bin`、`sspm_2.bin`，一致；两个 sspm 相同
- `spmfw.img` 对 `spmfw.bin`，一致
- `vbmeta.img`、`vbmeta_system.img`、`vbmeta_vendor.img` 分别对 `vbmeta.bin`、`vbmeta_system.bin`、`vbmeta_vendor.bin`，一致
- `preloader_raw.img`（235,688 字节）在 `preloader_boot1.bin` 里，偏移 `0x800`，前面是 2048 字节的 `EMMC_BOOT` 头

也就是说：导出是完整的，手机跑的确实是 20260409_1113 这版固件。

## 哈希清单

- `docs/SHA256SUMS-backup-20261231.txt`：我们这边 dump 的 `SHA256SUMS`，39 行（36 个分区 + gpt.bin + gpt_backup.bin + preloader_boot1.bin）。
- Release 里的 `boot.bin`、`recovery.bin`、`lk.bin`、`preloader_*`：校验值在 Release 的 `SHA256SUMS.txt` 里。

校验：

```powershell
Get-FileHash .\boot.bin -Algorithm SHA256
```

```bash
sha256sum -c SHA256SUMS.txt
```

## 没导的和没公开的

- `userdata`：按 `--skip=userdata` 跳过了
- 上面那 36 个 GPT 分区里的 `nvram`、`nvdata`、`nvcfg`、`proinfo`、`protect1`、`protect2`、`seccfg`、`sec1`、`frp`、`metadata`、`md_udc`、`otp`、`flashinfo`、`boot_para`、`para`、`expdb`、`cache` 都导了（本地备份和 `SHA256SUMS` 里都有），只是没公开上传：它们是设备自己的数据或每台不一样的
- 抓包里的 IMEI、utdid，还有 ME_ID、SOC_ID、EMMC CID 这些，文档里都没有

## 复现

看 `README.md` 的「备份」和 `docs/mtkclient.md`，脚本在 `scripts/`。
