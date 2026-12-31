# mtkclient 连 BROM 和只读备份

这里是 2026-12-27 到 12-31 在 IVMI S17 Pro mini 上实际跑通的流程。
全程只读，没写过分区，也没解锁 bootloader。

下面的 `preloader_raw.img` 是从官方 OTA 的 `update.zip` 里解出来的（见 README 的「固件从哪下」）。

## 先跑这一条

手机已经进 BROM 之后：

```powershell
python mtk.py printgpt --preloader=preloader_raw.img
```

日志里要看到这三行才算过：

```
DAXFlash - Sending emi data ...
DAXFlash - DRAM setup passed.
DAXFlash - Sending emi data succeeded.
```

看到 `No preloader given` 就立刻拔 USB。

## 之前为什么会卡死

没带 preloader 的时候，日志到这里就不动了：

```
Preloader - Jumping to 0x200000: ok.
DAXFlash - Successfully received DA sync
DAXFlash - DRAM config needed for: 13014e47314a3950
DAXFlash - No preloader given. Searching for preloader
DAXFlash - [LIB]: No preloader given. Operation may fail due to missing dram setup.
DAXFlash - Uploading stage 2...
DAXFlash - Upload data was accepted. Jumping to stage 2...
```

之后手机黑屏，USB 设备消失，ADB 也没了。12-27 和 12-29 两次都是这样，靠电池耗尽才恢复，一次十几小时，一次差不多 28 小时。

原因是 BROM 阶段要往 DRAM 里装 EMI 配置，这个配置在 preloader 里。给对 preloader 以后应该是这样：

```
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

## --preloader 的位置

mtkclient 的子命令自己也带一份 `--preloader`（默认 None），所以放法有讲究：

| 写法 | 结果 |
|---|---|
| `mtk.py --preloader=X printgpt` | 会被 `printgpt` 子命令的默认值覆盖成 None，日志又是 `No preloader given` |
| `mtk.py printgpt --preloader=X` | 正确 |
| `mtk.py --preloader=X script backup.script` | 可以，`script` 子命令没有这个选项，不会被覆盖 |

我们自己也栽过一次：12-30 20:03 用了第一种写法，日志还是 `No preloader given`，手机又卡了一晚上。

## 进 BROM

实测成功 4 次（12-27、12-29、12-30、12-31）：

1. 手机彻底关机。屏幕黑着，不能停在充电界面（插着线显示充电图标那种不行，要先拔线等黑屏）。
2. 按住音量上 + 音量下不放。
3. 插 USB，继续按着。

不插线、按住双音量开机，进的是工厂模式，不是 BROM。

确认进对了：

- 设备管理器里出现 `USB\VID_0E8D&PID_0003`
- mtkclient 日志里有 `Port - Device detected :)` 和 `Preloader - BROM mode detected.`
- 这时 ADB 不在线；如果看到的是 `MT65xx Preloader`（无驱动，PID 2000）或者 adb 还在，别跑工具。

每次连之前都要重新进 BROM。跑完 `printgpt` 以后设备留在 DA 模式（黑屏），长按电源 10~15 秒复位就能正常开机。

卡死了（黑屏、USB 设备消失）的话拔线等电池耗尽；急的话拆后盖断电池。mtkclient 自己的提示也写了：连着的状态下长按电源 10 秒可复位。

## 工具环境

- mtkclient 用的 commit 是 `cd25cf9c1ff6d36e82697ac2c798e69e9cfb78c3`，同源 lvmi S17Promini 的移植记录里也是这个版本。
- 加上 `patches/mtkclient-cd25cf9/` 里的三个文件（覆盖同名文件）：
  1. `mtkclient/Library/Port.py`：BROM 同字节回显补丁。MT6763/6765/6768 的 BROM 走 USB CDC 时回显的是同一个字节，不是取反，原版会报 `Echo mismatch`。改完以后同字节和取反两种都接受。
  2. `mtkclient/Library/Connection/usblib.py`：换成 main 的 `f591dcf`（2026-11-25）的版本。cd25cf9 那版在 Windows 11 26200 上老 fallback 逻辑不太灵；新版有 UsbDk fallback、内置 libusb DLL、自动重扫 0x0E8D 设备这些。
  3. `mtkclient/Library/DA/mtk_da_handler.py` 的 `connect()`：改成无条件先 `mtk.preloader.init(directory=directory)`。新 usblib 会先自己连上，旧逻辑看到 `cdc.connected=True` 就跳过握手，打一句 `Please disconnect, start mtkclient and reconnect.` 退出了。
- Python 用了一个 venv（pyusb、capstone、unicorn、Crypto 这些；CLI 的只读命令不依赖 cryptography）。
- Windows 上装了 UsbDk。日志里出现 `DeviceClass - Access denied with default backend, connected via fallback backend.` 是正常的，我们用 fallback 一直能跑。
- 最好在普通终端里跑。

## 全量备份

`backup.script`：

```
printgpt
r preloader preloader_boot1.bin --parttype=boot1
rl partitions --skip=userdata
reset
```

在一个空目录里运行，文件都落在当前目录：

```powershell
python mtk.py --preloader="D:\path\to\preloader_raw.img" script backup.script
```

日志结尾应该是：

```
DaHandler - All Dumped partitions success.
Reset command was sent. Disconnect usb cable to power off.
```

几点说明：

- `r preloader preloader_boot1.bin --parttype=boot1` 读的是 boot1（`mmcblk0boot1`，4M），不在 GPT 表里。
- `rl partitions --skip=userdata` 把 37 个 GPT 分区里除 userdata 外的 36 个导到 `partitions\*.bin`。`--skip` 是逗号分隔的分区名，源码里就是 `if partition.name in skip: continue`。千万别漏，不然要把几 G 的 userdata 也导出来。
- 我们这边 36 个分区全成功，大小和 GPT 完全一致，结果记在 `docs/verification.md`。

`scripts/run_printgpt.ps1` 和 `scripts/run_dump.ps1` 是同样流程的封装，可传 `-MtkClient`（mtkclient 目录）、`-Python`（python 可执行文件）、`-Preloader`：

```powershell
.\scripts\run_printgpt.ps1 -MtkClient 'D:\mtkclient' -Python 'python'
```

## 别做的事

- 只用只读命令：`printgpt`、`r`、`rl`、`reset`。`w`、`wl`、`wf`、`e` 这些写入/擦除不要碰。
- BL 锁着，拿全原厂备份之前别解锁也别回锁。
- 别拿别的机型或别的系统版本的 preloader 去试，EMI 不对可能又卡一次。
- 先 `printgpt` 确认 preloader 生效，再跑 `run_dump.ps1`。

## 常见问题

- 一直循环 `Waiting for PreLoader VCOM...` 和 `Hint:`：手机没进 BROM。检查是不是彻底关机、是不是停在充电界面、是不是按住双音量再插线。
- 偶尔 `Handshake failed, retrying...`：我们成功那次前面也出现过一次，保持按住等一下会重试通过。
- 日志出现 `No preloader given`：立刻拔 USB，检查 `--preloader` 是不是放子命令后面了。
- 停在 `Jumping to 0x200000` 后十几秒还没 `DA sync`：拔 USB，别反复重试，手机可能需要断电恢复。
- 跑完黑屏：长按电源 10 秒复位。
