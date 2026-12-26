# 밸런스 봇: 게임을 화면 없이 여러 판 돌리고 점수 보고서를 쓴다. 게임 데이터는 바꾸지 않는다.
#   run.ps1              27가지 봇 × 시드 4개
#   run.ps1 -Seeds 10    더 많이 돌린다 (느리지만 운의 영향이 준다)
param([int]$Seeds = 4, [int]$TimeoutSec = 900)

$ErrorActionPreference = 'Stop'
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$BuildRoot = Join-Path $RepoRoot 'builds'
. (Join-Path $RepoRoot 'tools\browser_test\export_web.ps1')   # Get-GodotPath

$project = Join-Path $RepoRoot 'potion_sale'
$out = Join-Path $BuildRoot ('balance\' + (Get-Date -Format 'yyyyMMdd_HHmmss'))
New-Item -ItemType Directory -Force $out | Out-Null
$config = Get-Content -LiteralPath (Join-Path $project 'project.godot') -Raw -Encoding UTF8
if ($config -notmatch 'config/features=PackedStringArray\("(\d+\.\d+)"') { throw 'project.godot에서 Godot 버전을 못 읽었다.' }
$godot = Get-GodotPath $Matches[1]

function Start-Bot([string]$Words, [string]$Name) {
    $log = Join-Path $out "$Name.txt"
    $p = Start-Process -FilePath $godot -PassThru -WindowStyle Hidden -RedirectStandardOutput $log -RedirectStandardError "$log.err" `
        -ArgumentList "--headless --path `"$project`" res://balance_bot/run_bot.tscn -- $Words `"out=$out`""
    [void]$p.Handle   # 5.1에서 ExitCode를 읽으려면 필요
    return @{ Process = $p; Log = $log }
}

function Wait-Bot($Jobs) {
    $limit = (Get-Date).AddSeconds($TimeoutSec)
    try {
        foreach ($job in $Jobs) {
            $left = [Math]::Max(1, [int]($limit - (Get-Date)).TotalMilliseconds)
            if (-not $job.Process.WaitForExit($left)) { throw "봇이 $TimeoutSec 초 안에 안 끝났다." }
            $errors = @(Get-Content -LiteralPath "$($job.Log).err" -Encoding UTF8 | Where-Object { $_ -match 'ERROR' })
            if ($job.Process.ExitCode -ne 0 -or $errors) {
                $errors | Select-Object -First 10 | Write-Host
                throw "봇 실패. 기록: $($job.Log)"
            }
        }
    }
    finally {
        foreach ($job in $Jobs) { if (-not $job.Process.HasExited) { Stop-Process -Id $job.Process.Id -Force } }
    }
}

# 컴퓨터가 멈칫하지 않게 코어를 절반만 쓴다.
$parts = [Math]::Max(1, [Math]::Min(8, [int][Math]::Floor([Environment]::ProcessorCount / 2)))
$watch = [Diagnostics.Stopwatch]::StartNew()
Write-Host "봇 27가지 × 시드 $Seeds, 묶음 $parts 개로 나눠 돌리는 중"
Wait-Bot @(0..($parts - 1) | ForEach-Object { Start-Bot "play seeds=$Seeds part=$_ parts=$parts" "play_$_" })
Wait-Bot @(Start-Bot 'score' 'score')
Get-ChildItem -LiteralPath $out -File | Where-Object { $_.Name -like '*.log.bin' -or $_.Name -like '*.txt' -or $_.Name -like '*.err' } | Remove-Item
Write-Host ("끝 ({0:n0}초). 보고서: {1}" -f $watch.Elapsed.TotalSeconds, (Join-Path $out '보고서.md'))
