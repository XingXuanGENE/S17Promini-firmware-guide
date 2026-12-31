<#
.SYNOPSIS
  只读：用 mtkclient 打印 GPT 分区表（printgpt）。不写入任何分区。

.DESCRIPTION
  需要：mtkclient（commit cd25cf9 + 补丁，见 docs/mtkclient.md）、手机已进入 BROM。
  关键：--preloader 必须放在 printgpt 子命令后面（放前面会被子命令默认值覆盖成 None
        -> 日志变成 No preloader given -> DA2 卡死，手机要等电池耗尽才能恢复）。

.EXAMPLE
  .\scripts\run_printgpt.ps1 -MtkClient 'D:\mtkclient' -Python 'python'
#>
param(
    [string]$MtkClient = '',
    [string]$Python = 'python',
    [string]$Preloader = ''
)
$ErrorActionPreference = 'Continue'
$repo = Split-Path -Parent $PSScriptRoot
if (-not $MtkClient) { $MtkClient = Join-Path $repo 'mtkclient' }
if (-not $Preloader) { $Preloader = Join-Path $repo 'preloader_raw.img' }
$MtkClient = [System.IO.Path]::GetFullPath($MtkClient)
$Preloader = [System.IO.Path]::GetFullPath($Preloader)
$mtk = Join-Path $MtkClient 'mtk.py'

if (-not (Test-Path -LiteralPath $MtkClient)) {
    Write-Host "找不到 mtkclient 目录: $MtkClient" -ForegroundColor Red
    Write-Host "用 -MtkClient 指定，例如: .\scripts\run_printgpt.ps1 -MtkClient 'D:\mtkclient' -Python 'python'"
    exit 1
}
if (-not (Test-Path -LiteralPath $mtk)) { Write-Host "找不到 $mtk" -ForegroundColor Red; exit 1 }
if (-not (Test-Path -LiteralPath $Preloader)) { Write-Host "找不到 preloader: $Preloader" -ForegroundColor Red; Write-Host "先从 OTA 的 update.zip 里解出 preloader_raw.img 放到仓库根目录，或用 -Preloader 指定"; exit 1 }

$logDir = Join-Path $repo 'logs'
New-Item -ItemType Directory -Path $logDir -Force | Out-Null
$log = Join-Path $logDir ("printgpt-{0}.log" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))

"=== printgpt at $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') ===" | Tee-Object -FilePath $log
"mtkclient: $MtkClient"
"python: $Python"
"preloader: $Preloader"
Write-Host "提示：手机要先彻底关机（屏幕全黑、不是充电界面），按住【音量上+音量下】再插 USB；"
Write-Host "      脚本会等待 BROM 设备（日志里 Hint 循环是正常的）。看到 No preloader given 立刻拔线。"

$mtkArgs = @($mtk, 'printgpt', "--preloader=$Preloader")
"cmd: `"$Python`" `"$mtk`" printgpt --preloader=`"$Preloader`"" | Tee-Object -FilePath $log -Append
Push-Location $MtkClient
& $Python @mtkArgs *>> $log
$code = $LASTEXITCODE
Pop-Location
"=== exit code $code ===" | Tee-Object -FilePath $log -Append

$txt = Get-Content -LiteralPath $log -Raw -Encoding UTF8
Write-Host ""
if ($txt -match 'No preloader given') {
    Write-Host "!!! 日志出现 No preloader given：preloader 没生效 —— 如果程序还在跑，立刻拔掉 USB！" -ForegroundColor Red
} elseif ($txt -match 'DRAM setup passed' -and $txt -match 'Total disk size') {
    Write-Host "OK: 成功！preloader 生效（DRAM setup passed），GPT 分区表已打印。" -ForegroundColor Green
} elseif ($txt -match 'Total disk size') {
    Write-Host "OK: 已读出 GPT 分区表。" -ForegroundColor Green
} else {
    Write-Host "未成功：没看到 DRAM setup passed / GPT 分区表（没连上设备或失败）。把日志发出来求助。" -ForegroundColor Yellow
}
Write-Host "日志: $log"
Write-Host "如果停在 'Jumping to 0x200000: ok.' 后十几秒没有 DA sync：立刻拔 USB，不要重试；长按电源 10 秒复位。"
