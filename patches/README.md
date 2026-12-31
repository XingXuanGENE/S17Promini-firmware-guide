# mtkclient 补丁

这里放的是我们实际跑通用的 mtkclient 文件（来自 [bkerler/mtkclient](https://github.com/bkerler/mtkclient)，GPL-3.0，改过）。

## 用的版本

- 基线是 mtkclient 的 commit `cd25cf9c1ff6d36e82697ac2c798e69e9cfb78c3`（lvmi S17Promini 移植记录里用的也是它）。
- 把下面三个文件覆盖到 mtkclient 检出的同名路径：

| 文件 | 改了什么 |
|---|---|
| `mtkclient/Library/Port.py` | 加了 BROM 同字节回显补丁 |
| `mtkclient/Library/Connection/usblib.py` | 整文件换成 main `f591dcffa90684ea6e6973c373dd06a8a0a5c640`（2026-11-25）的版本 |
| `mtkclient/Library/DA/mtk_da_handler.py` | `connect()` 改成无条件先 `preloader.init()` |

别的 mtkclient 版本（main 之类）可能已经带了这些改动，不一定需要。自己判断。

## Port.py：BROM 回显

MT6763/6765/6768 的 BROM 走 USB CDC 时，对 `a0 0a 50 05` 回显的是同一个字节（`a0`…），UART 风格才是取反（`5f`…）。有的版本只认取反，就会报 `Echo mismatch`。

`run_handshake()` 里改成了这样：

```python
                    # Read exactly 1 echo byte (fastest)
                    echo = ep_in(1, timeout=500)
                    # Local patch (2026-12-26, backported from upstream PR #481/#264):
                    # MT6763/MT6765/MT6768 BROM over USB CDC echoes the SAME byte
                    # instead of the UART-style complement (0xA0 instead of 0x5F).
                    if len(echo) != 1 or echo[0] not in (~byte & 0xFF, byte):
                        raise ValueError(f"Echo mismatch: got {echo!r}, expected "
                                         f"{~byte & 0xFF:02x} or {byte:02x}")

                    received += echo

                # Per-byte echo gate above is authoritative; allow mixed echo classes.
                self.info("Device detected :)")
                return True
```

原来是两处：
- `if len(echo) != 1 or echo[0] != (~byte & 0xFF): raise ValueError(...)`，改成字节本身或取反都接受；
- 循环后面 `if received == expected_echo: ... return True`，改成直接 `self.info("Device detected :)"); return True`（逐字节已经校验过了，允许混着来）。

## usblib.py

cd25cf9 那版在 Windows 11（26200）上默认开 UsbDk 枚举，旧 fallback 逻辑也不太行。main（f591dcf）那版有这些：内置 libusb DLL、关掉 UsbDk 枚举、Access denied 时 fallback、0x0E8D 的 preloader 端口重新扫描、接口 0 兜底、rxleft 缓冲等。

跑通那次的日志：

```
DeviceClass - Trying fallback backend
DeviceClass - Access denied with default backend, connected via fallback backend.
Port - Device detected :)
```

也可以自己从 GitHub 上 mtkclient 那个 commit 把 `mtkclient/Library/Connection/usblib.py` 拿过来。

## mtk_da_handler.py

原来的 `connect()` 先看 `mtk.port.cdc.connected`。新 usblib 的 `connect()` 会自己重扫、匹配任意 0x0E8D 设备，结果 `cdc.connected=True`，旧逻辑就跳过 `preloader.init()`，直接打 `Please disconnect, start mtkclient and reconnect.` 退出了。

改成：

```python
    def connect(self, mtk, directory:str = None):
        if directory is None:
            directory = "."
        # Local fix (2026-12-29): always run the preloader handshake.
        # The old flow called cdc.connect() first; with the newer usblib (which can auto-match
        # any MTK device) that made cdc.connected True and skipped preloader.init().
        mtk.preloader.init(directory=directory)
        if self.config.internal_flash and self.mtk.config.iot:
            ...
```

其余保持 cd25cf9 原样。这里放的是改好的完整文件。

## 环境

- Python 用的一个 venv（pyusb、capstone、unicorn、Crypto 这些）。
- Windows 上装了 UsbDk；没有的话可以试试用 Zadig 给 MTK 设备装 WinUSB，或者换 Linux（没验证）。
- 12-27 第一次试的时候，BROM 握手是通的（日志有 `Successfully received DA sync`），但没带 preloader，DA2 就卡住了。补丁只解决握手和 DA1，**DA2 必须有 preloader**，见 `docs/mtkclient.md`。
