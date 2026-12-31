<#
.SYNOPSIS
  只读：一次连接内全量备份（printgpt -> preloader(boot1) -> rl partitions --skip=userdata -> reset）。

.DESCRIPTION
  需要：手机已进入 BROM；mtkclient（commit cd25cf9 + 补丁，见 docs/mtkclient.md）。
  只读命令：printgpt / r / rl / reset。不会写入任何分区。
  先跑过 run_printgpt.ps1 确认 preloader 生效（看到 DRAM setup passed）再跑这个更稳。

.EXAMPLE
  .\scripts\run_dump.ps1 -MtkClient 'D:\mtkclient' -Python 'python'
#>
param(
    [string]$MtkClient = '',
    [string]$Python = 'python',
    [string]$Preloader = '',
    [string]$Skip = 'userdata',
    [string]$OutDir = ''
)
$ErrorActionPreference = 'Continue'
$repo = Split-Path -Parent $PSScriptRoot
if (-not $MtkClient) { $MtkClient = Join-Path $repo 'mtkclient' }
if (-not $Preloader) { $Preloader = Join-Path $repo 'preloader_raw.img' }
$MtkClient = [System.IO.Path]::GetFullPath($MtkClient)
$Preloader = [System.IO.Path]::GetFullPath($Preloader)
$mtk = Join-Path $MtkClient 'mtk.py'

if (-not (Test-Path -LiteralPath $MtkClient)) { Write-Host "找不到 mtkclient 目录: $MtkClient（用 -MtkClient 指定）" -ForegroundColor Red; exit 1 }
if (-not (Test-Path -LiteralPath $mtk)) { Write-Host "找不到 $mtk" -ForegroundColor Red; exit 1 }
if (-not (Test-Path -LiteralPath $Preloader)) { Write-Host "找不到 preloader: $Preloader" -ForegroundColor Red; Write-Host "先从 OTA 的 update.zip 里解出 preloader_raw.img 放到仓库根目录，或用 -Preloader 指定"; exit 1 }

if (-not $OutDir) { $OutDir = Join-Path $repo ("backup-{0}" -f (Get-Date -Format 'yyyyMMdd-HHmmss')) }
New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
$OutDir = [System.IO.Path]::GetFullPath($OutDir)

$script = @"
printgpt
r preloader preloader_boot1.bin --parttype=boot1
rl partitions --skip=$Skip
reset
"@
Set-Content -LiteralPath (Join-Path $OutDir 'backup.script') -Value $script -Encoding ASCII

$log = Join-Path $OutDir 'dump.log'
"=== dump started $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') ===" | Out-File -LiteralPath $log -Encoding utf8
"mtkclient: $MtkClient" | Add-Content -LiteralPath $log -Encoding utf8
"preloader: $Preloader" | Add-Content -LiteralPath $log -Encoding utf8
"skip: $Skip" | Add-Content -LiteralPath $log -Encoding utf8

$mtkArgs = @($mtk, "--preloader=$Preloader", 'script', 'backup.script')
"cmd: `"$Python`" `"$mtk`" --preloader=`"$Preloader`" script backup.script" | Add-Content -LiteralPath $log -Encoding utf8
Push-Location $OutDir
& $Python @mtkArgs *>> $log
$code = $LASTEXITCODE
Pop-Location
"=== exit code $code ===" | Add-Content -LiteralPath $log -Encoding utf8

$txt = Get-Content -LiteralPath $log -Raw -Encoding UTF8
Write-Host ""
if ($txt -match 'No preloader given') {
    Write-Host "!!! 日志出现 No preloader given：preloader 没生效 —— 如果程序还在跑，立刻拔掉 USB！" -ForegroundColor Red
} elseif ($txt -match 'All Dumped partitions success') {
    Write-Host "OK: All Dumped partitions success. 备份成功！" -ForegroundColor Green
} elseif ($txt -match 'Failed to dump') {
    Write-Host "有分区 dump 失败，看日志排查（不要继续做写操作）。" -ForegroundColor Yellow
} else {
    Write-Host "没看到成功/失败标志（没连上设备或中途退出），把日志发出来求助。" -ForegroundColor Yellow
}
Write-Host "备份目录: $OutDir"
Write-Host "日志: $log"
Write-Host "成功标志：日志里有 'All Dumped partitions success.'；结束会自动 reset，手机会自动重启（或长按电源 10 秒复位）。"
Write-Host "中途不要拔线；如果停在 'Jumping to 0x200000: ok.' 后十几秒没动静：立刻拔 USB，别重试。"
