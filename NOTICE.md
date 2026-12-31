# 说明

- 这个仓库的文档和脚本（README、docs、scripts）用 GPL-3.0，© 2026 XingXuanGENE，全文见 `LICENSE`。
- `patches/` 下的三个文件来自 [bkerler/mtkclient](https://github.com/bkerler/mtkclient)（GPL-3.0），是我们改过的版本，也按 GPL-3.0 分发（全文见 `patches/LICENSE`）。基线 commit `cd25cf9c1ff6d36e82697ac2c798e69e9cfb78c3`；`usblib.py` 来自 main 的 `f591dcffa90684ea6e6973c373dd06a8a0a5c640`（2026-11-25）；改了哪几处见 `patches/README.md`。
- 官方 OTA 包（`update.zip`），以及从它和实机里得到的固件内容（包括 Release 里的 `boot.bin`、`recovery.bin`、`lk.bin` 和 preloader），都是 IVMI S17 Pro mini 原厂的（版权归原厂和相关芯片/软件供应商），**不适用本仓库的 GPL-3.0 许可**。仓库正文里没放固件文件；README 里那个是原厂 CDN 的链接。跟厂商没有关系，原厂要求的话会把链接和 Release 去掉。
- 仓库和 Release 里没有个人数据：userdata 没导（`--skip=userdata`）；`nvram`、`nvdata`、`proinfo`、`protect*`、`seccfg`、`metadata`、`otp` 这些本地备份里导了，但没公开上传；IMEI、utdid、ME_ID、SOC_ID、EMMC CID 也都不在。
