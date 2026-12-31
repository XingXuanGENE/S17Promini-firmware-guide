# 官方 OTA 包是怎么拿到的

这些都是 2026-12-30 在一台 IVMI S17 Pro mini 上实测的结果。
IMEI、utdid 这些设备标识都换成了占位符，这里没有。

## 手机里的更新 App

- 包名 `com.abfota.systemUpdate`，APK 在 `/system/app/Rsota/Rsota.apk`，版本 V9.2.4，红石（Redstone）的 OTA SDK。
- `assets/config.xml` 里写着：`is_https=true`，请求走 `https://fota.redstone.net.cn:7100/service/request`，上报走同域的 `/service/report`。HTTP 的 6100 端口也能连；测试域名 `fota.mwhtml5.com` 解析不到。`is_ab_mode=true` 是配置里残留的，本机实际是非 A/B。
- APK 的 meta-data：`RSOTA_PROTOCOL_ID=A1.0`、`RSOTA_CHANNEL_ID=mingtai`、`RSOTA_APP_ID=2uo8gl4jidg9dnedwmc8gq4p`。
- App 点检查更新时 logcat 里会打 `rsotaua : RsOtaSession: ...`，能看到当前 firmware version、brand、model、buildtime 这些。不想抓包的话直接看这个也行。

## 服务器的脾气

`swv` 必须是完整、精确的版本号。大小写错、时间改 1 分钟、加个空格，都是 `Not found version`：

```
{"version":"A1.0","session":"FUMO-REQ","code":"1500","msg":"Not found version",...}
```

版本号存在但没有可用的包，是 `Not found package`：

```
{"code":"1500","msg":"Not found package"}
```

这台手机现在的版本 `..._20260409_1113` 查出来是 `Not found package`，说明服务器已经不给它发新包了。换回旧版本号查，才会返回 `success` 和一个 `update.zip` 的地址。

## 旧版本号怎么来的

关机、不插线、按住音量上 + 音量下开机，会进工厂模式。里面的「版本信息」页显示：

```
BB Chip : mt6765
MS Board : S17Promini
Build Time : Thu Dec 18 18:20:33 2025
Kernel Ver. : 4.19.191
Android Ver. : 12
SW Ver. : alps-mp-s0.mp1-V15.2...
Modem Ver. : MOLY.LR12A.R3.MP.V31 025/11/20 18:21
```

版本号的格式是：

```
R65K3K4R1A_PMZ_W1_3O_S_S17_Pro_mini_QWT_M01_<yyyyMMdd>_<HHmm>
```

现在这版 `..._20260409_1113` 的 `ro.build.date` 是 `Thu Apr 9 11:14:10 CST 2026`，显示的时间比 build 时间早一分钟左右，所以分钟得试。

拿 Build Time 的日期 `20251218` 去试，从 16:00 开始一分钟一分钟来，第 21 下（`18:20`）中了：

```
旧版本号：R65K3K4R1A_PMZ_W1_3O_S_S17_Pro_mini_QWT_M01_20251218_1820
新版本号：R65K3K4R1A_PMZ_W1_3O_S_S17_Pro_mini_QWT_M01_20260409_1113
```

（一共就发了 21 个请求，中了就停了。）

## 请求

`POST https://fota.redstone.net.cn:7100/service/request`，`Content-Type: application/json`：

```json
{
  "version": "A1.0",
  "session": "FUMO-REQ",
  "devid": "IMEI:<15 位 IMEI>",
  "utdid": "<24 字符 utdid>",
  "man": "IVMI",
  "mod": "S17 Pro mini",
  "osv": "12",
  "swv": "R65K3K4R1A_PMZ_W1_3O_S_S17_Pro_mini_QWT_M01_20251218_1820",
  "lang": "zh-CN",
  "operator": "",
  "loc": "",
  "buildtime": "1775704450",
  "tswv": null,
  "carrier": {
    "appid": "2uo8gl4jidg9dnedwmc8gq4p",
    "pkgname": "com.abfota.systemUpdate",
    "channel": "mingtai",
    "version": "V9.2.4",
    "rollback": 0
  }
}
```

- `devid` 是 `IMEI:` 加 15 位 IMEI。`utdid` 是 `/sdcard/.GlobeUdidData/Udid` 文件里后 24 个字符（文件前面 32 个十六进制字符是另一段）。这两个都是设备自己的标识，别发出来。
- `buildtime` 是 `ro.build.date.utc`，本机是 `1775704450`。`tswv` 是 App 里保存的 target version，一般是 null。
- `operator` 是 SIM 卡 IMSI 前 3 位（没卡就是空）；`loc` 是 cellid 加 gps，未知时空着。这些填不同的值结果都一样。
- GET 请求返回「未找到处理方法」，只有 POST 是接口。

用旧版本号拿到的响应（去掉了设备标识）：

```json
{
  "version": "A1.0", "session": "FUMO-RSP", "code": "1500", "cycle": "0", "pdl": "1",
  "fw": {
    "key": "321308",
    "correlator": "321308,IMEI:...",
    "objecturi": "https://cdn.redstone.net.cn/Uploads/pkg/101649/315838/1775714026355.zip?auth_key=1799236373-0-0-5a4dbb799e693c507dac6fe1bacd701c",
    "objectsize": "874166980",
    "objectName": "update.zip",
    "toversion": "R65K3K4R1A_PMZ_W1_3O_S_S17_Pro_mini_QWT_M01_20260409_1113",
    "icv": "8c6c9263b6c2b0cf94deccf233e2d9d4",
    "file_sha": "48db95e402e08f7d30903f5999b82f8367b1a7c98eacae5bf5f95f37c82e7c6d",
    "dateline": "20260409T000000Z",
    "type": "1", "autodl": "0", "force": "0", "remindtype": "1", "remindtime": "0"
  },
  "msg": "success"
}
```

- `icv` 是整个 zip 的 MD5，对上了：`8c6c9263b6c2b0cf94deccf233e2d9d4`。
- `file_sha` 是整个 zip 的 SHA-256，也对上了。
- `objecturi` 里带 `auth_key`，过期时间是 unix `1799236373`，也就是 2027-01-06 19:52:53（北京时间）。链接过期后就得用上面的旧版本号再向服务器要一次（见“请求”一节）。
- 这个 CDN 支持 Range，断点续传没问题。

## zip 里有什么

`ota-type=BLOCK`，块级增量包，从 `20251218_1820` 升到 `20260409_1113`。**不是线刷包**，不能刷到别的版本。

`META-INF/com/android/metadata`：

```
ota-type=BLOCK
pre-build=IVMI/S17Promini/S17Promini:12/SP1A.210812.016/mp1V15240:user/release-keys
post-build=IVMI/S17Promini/S17Promini:12/SP1A.210812.016/mp1V15240:user/release-keys
pre-build-incremental=mp1V15240
post-build-incremental=mp1V15240
pre-device=S17Promini
post-timestamp=1775704450
ota-required-cache=156831744
```

zip 里一共 31 个条目：

| 条目 | 大小（字节） | 说明 |
|---|---:|---|
| `preloader_raw.img` | 235,688 | 真的 preloader，`MMM` 头 |
| `preloader_emmc.img` / `preloader_ufs.img` | 237,736 | `EMMC_BOOT` 头（2048 字节）+ preloader_raw |
| `lk.img` | 825,296 | 完整 LK |
| `dtbo.img` | 49,392 | 完整 DTBO |
| `tee.img` | 140,944 | 完整 TEE |
| `gz.img` | 2,831,856 | 完整 GZ |
| `spmfw.img` | 64,112 | 完整 SPMFW |
| `sspm.img` | 438,432 | 完整 SSPM |
| `vbmeta.img` / `vbmeta_system.img` / `vbmeta_vendor.img` | 4,096 | 完整 |
| `boot.img.p` | 9,439,778 | 补丁 |
| `patch/md1img.img.p` | 1,256 | 补丁 |
| `system.new.dat` | 401,178,624 | 增量数据 |
| `system.patch.dat` | 119,759,138 | 增量补丁 |
| `system.transfer.list` | 436,226 | block 映射 |
| `vendor.new.dat` | 926,380,032 | 增量数据 |
| `vendor.patch.dat` | 63,099,646 | 增量补丁 |
| `vendor.transfer.list` | 193,886 | block 映射 |
| `product.new.dat` | 733,184 | 增量数据 |
| `product.patch.dat` | 3,225,286 | 增量补丁 |
| `product.transfer.list` | 26,507 | block 映射 |
| `dynamic_partitions_op_list` | 236 | 调 super 逻辑分区大小 |
| `scatter.txt` | 684 | MTK scatter |
| `type.txt` | 1 | `0` |
| `META-INF/com/android/metadata` / `metadata.pb` / `otacert` | — | OTA 元数据 |
| `META-INF/com/google/android/update-binary` / `updater-script` | 2,129,336 / 9,296 | 安装器和脚本 |

`updater-script` 干的事：

- 改 super 里的逻辑分区大小：system 3,039,027,200 → 3,180,048,384；vendor 1,419,771,904 → 2,382,618,624；product 204,660,736 → 205,414,400
- boot、md1img 打补丁；dtbo、vbmeta_system、vbmeta_vendor、spmfw 写完整镜像
- 双份 loader 轮着写：lk/lk2、sspm_1/2、tee1/2、gz1/2，以及 `preloader_raw.img` 写到 `mmcblk0boot0` 和 `mmcblk0boot1`
- 最后写 `vbmeta.img`，`post_ota_action()`

## 自己从包里取 preloader

```powershell
Expand-Archive -Path update-20260409-1113.zip -DestinationPath ota_extracted
```

或者只取需要的（Windows 自带 tar 也能解 zip）：

```
tar -xf update-20260409-1113.zip preloader_raw.img preloader_emmc.img preloader_ufs.img
```

`preloader_raw.img` 就是这份固件的 preloader，给 `mtk.py ... --preloader=preloader_raw.img` 用。

## 留个底

- 这是 20251218_1820 到 20260409_1113 的增量包，别的版本的系统别拿它刷。
- 包里的 boot、md1img 只有补丁，system/vendor/product 也只有增量补丁。完整镜像里 `boot`、`recovery`、`lk` 和 preloader 放在 Release 里；`super` 等其它是实机只读备份的，没公开上传；校验记录在 `docs/verification.md`。
- 请求里带 IMEI 和 utdid，自己抓包的话别公开响应内容。这里的文档都脱敏了。
