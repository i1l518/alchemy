# 게임을 안 보이는 브라우저에 띄워 조작하고 사진을 찍는다.
#   run.ps1 -Scenario scenarios\smoke.txt         처음부터 실행하고 끝나면 끈다
#   run.ps1 -Commands 'key M; shot map' -Keep     끝나도 게임을 켜 둔다
#   run.ps1 -Attach -Commands 'click 320 180; shot next'   켜 둔 게임에 이어서 조작
#   run.ps1 -Stop                                 켜 둔 게임을 끈다
param([string]$Scenario, [string]$Commands, [switch]$Keep, [switch]$Attach, [switch]$Stop, [switch]$ForceExport)

$ErrorActionPreference = 'Stop'
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$BuildRoot = Join-Path $RepoRoot 'builds'
$SessionFile = Join-Path $BuildRoot 'browser_test_session.json'
foreach ($part in 'browser', 'devtools', 'input', 'capture', 'scenario', 'export_web') { . (Join-Path $PSScriptRoot "$part.ps1") }

function Stop-Session($Session) {
    if ($Session.Browser) { Stop-HiddenBrowser $Session.Browser }
    if ($Session.ServerPid) { Stop-OwnProcess $Session.ServerPid $Session.ServerStarted }
    if (Test-Path -LiteralPath $SessionFile) { Remove-Item -LiteralPath $SessionFile }
}

function Start-Session([string]$Web) {
    $script:Session = @{ Browser = $null; ServerPid = 0; ServerStarted = 0; Folder = '' }
    $probe = New-Object Net.Sockets.TcpListener ([Net.IPAddress]::Loopback), 0
    $probe.Start(); $port = $probe.LocalEndpoint.Port; $probe.Stop()
    $server = Start-Process powershell.exe -PassThru -WindowStyle Hidden -ArgumentList `
        "-NoProfile -ExecutionPolicy Bypass -File `"$PSScriptRoot\server.ps1`" -Root `"$Web`" -Port $port"
    $script:Session.ServerPid = $server.Id
    $script:Session.ServerStarted = $server.StartTime.Ticks
    $url = "http://localhost:$port/index.html"
    $limit = (Get-Date).AddSeconds(15)
    while ($true) {
        try { [void](Invoke-WebRequest $url -UseBasicParsing -TimeoutSec 3); break }
        catch { if ($server.HasExited -or (Get-Date) -gt $limit) { throw "게임 파일 서버가 안 켜졌다. $_" }; Start-Sleep -Milliseconds 200 }
    }
    $script:Session.Browser = Start-HiddenBrowser $url
    $script:Session.Folder = Join-Path $BuildRoot ('test_shots\' + (Get-Date -Format 'yyyyMMdd_HHmmss'))
    New-Item -ItemType Directory -Force $script:Session.Folder | Out-Null
}

$saved = $null
if (Test-Path -LiteralPath $SessionFile) { $saved = Get-Content -LiteralPath $SessionFile -Raw -Encoding UTF8 | ConvertFrom-Json }
if ($Stop) {
    if ($saved) { Stop-Session $saved; Write-Host '껐다.' } else { Write-Host '켜 둔 게임이 없다.' }
    exit 0
}

$Session = $null
$failed = $false
try {
    if ([bool]$Scenario -eq [bool]$Commands) { throw '-Scenario와 -Commands 중 하나만 넣어 줘.' }
    if ($Scenario) {
        if (-not (Test-Path -LiteralPath $Scenario)) { $Scenario = Join-Path $PSScriptRoot $Scenario }
        $lines = Get-Content -LiteralPath $Scenario -Encoding UTF8
    }
    else { $lines = $Commands -split ';' }
    $steps = Read-Scenario $lines

    if ($Attach) {
        if (-not $saved) { throw '켜 둔 게임이 없다. 먼저 -Keep으로 실행해 줘.' }
        $Session = $saved
        $Keep = $true
        Connect-DevTools $Session.Browser.Port
    }
    else {
        if ($saved) { throw '켜 둔 게임이 있다. -Attach로 이어 하거나 -Stop으로 꺼 줘.' }
        $web = Export-WebGame -Force:$ForceExport
        Start-Session $web
        Connect-DevTools $Session.Browser.Port
    }
    # 화면 크기 고정은 연결할 때마다 다시 걸어야 한다.
    [void](Invoke-DevTools 'Emulation.setDeviceMetricsOverride' @{ width = 1280; height = 720; deviceScaleFactor = 1; mobile = $false })
    Wait-GameReady
    Write-Host "브라우저: $($Session.Browser.Exe)"
    Invoke-Scenario $steps $Session.Folder
}
catch {
    $failed = $true
    Write-Host "실패: $_"
}
finally {
    if ($Session -and $Session.Folder) {
        $errors = @(Save-ConsoleLog $Session.Folder)
        if ($errors) {
            $failed = $true
            Write-Host "게임 오류 $($errors.Count)개:"
            $errors | Select-Object -First 10 | ForEach-Object { Write-Host "  $_" }
        }
        Write-Host "결과 폴더: $($Session.Folder)"
    }
    Disconnect-DevTools
    if ($Session) {
        if ($Keep -and $Session.Browser) {
            $Session | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $SessionFile -Encoding UTF8
            Write-Host '게임을 켜 뒀다. 끝나면 -Stop으로 꺼 줘.'
        }
        else { Stop-Session $Session }
    }
}
if ($failed) { exit 1 }
Write-Host '성공'
exit 0
