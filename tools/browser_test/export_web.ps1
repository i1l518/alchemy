# 게임을 웹으로 내보낸다. 게임 파일이 그대로면 지난번 결과를 다시 쓴다.

# 찾는 순서: 환경 변수 GODOT_EXE → PATH → 다운로드 폴더. 버전은 project.godot과 같아야 한다.
function Get-GodotPath([string]$Version) {
    if ($env:GODOT_EXE) {
        if (Test-Path -LiteralPath $env:GODOT_EXE -PathType Leaf) { return $env:GODOT_EXE }
        throw "GODOT_EXE 경로에 파일이 없다: $env:GODOT_EXE"
    }
    $command = Get-Command godot -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($command) { return $command.Source }
    $downloads = (New-Object -ComObject Shell.Application).Namespace('shell:Downloads').Self.Path
    $found = Get-ChildItem -LiteralPath $downloads -Filter "Godot_v$Version*" -Recurse -Depth 1 -ErrorAction SilentlyContinue |
        Where-Object { -not $_.PSIsContainer -and $_.Extension -eq '.exe' } |
        Sort-Object { $_.Name -notlike '*_console.exe' } | Select-Object -First 1
    if ($found) { return $found.FullName }
    throw "Godot $Version 을 못 찾았다. 환경 변수 GODOT_EXE에 실행 파일 경로를 넣어 줘."
}

function Invoke-Godot([string]$Godot, [string]$Arguments, [string]$LogName, [int]$TimeoutSec) {
    $log = Join-Path $BuildRoot $LogName
    $process = Start-Process -FilePath $Godot -ArgumentList $Arguments -PassThru -WindowStyle Hidden `
        -RedirectStandardOutput $log -RedirectStandardError "$log.err"
    [void]$process.Handle   # 5.1에서 ExitCode를 읽으려면 필요
    if (-not $process.WaitForExit($TimeoutSec * 1000)) {
        & taskkill.exe /PID $process.Id /T /F | Out-Null
        throw "Godot이 $TimeoutSec 초 안에 안 끝났다. 기록: $log"
    }
    if ($process.ExitCode -ne 0) {
        Get-Content -LiteralPath $log, "$log.err" -Encoding UTF8 -Tail 15 | Write-Host
        throw "Godot 실패 (코드 $($process.ExitCode)). 기록: $log"
    }
}

function Export-WebGame([switch]$Force) {
    $project = Join-Path $RepoRoot 'potion_sale'
    $web = Join-Path $BuildRoot 'web'
    $stamp = Join-Path $web 'export_stamp.txt'
    New-Item -ItemType Directory -Force $web | Out-Null
    if (-not $Force -and (Test-Path -LiteralPath $stamp)) {
        $newest = @(Get-Item -LiteralPath $project) + @(Get-ChildItem -LiteralPath $project -Force |
                Where-Object Name -ne '.godot' | ForEach-Object { $_; if ($_.PSIsContainer) { Get-ChildItem -LiteralPath $_.FullName -Recurse -Force } }) |
            Sort-Object LastWriteTimeUtc -Descending | Select-Object -First 1
        if ($newest.LastWriteTimeUtc.Ticks -le [long](Get-Content -LiteralPath $stamp)) {
            Write-Host '게임이 바뀌지 않아 지난 웹판을 쓴다.'
            return $web
        }
    }
    $config = Get-Content -LiteralPath (Join-Path $project 'project.godot') -Raw -Encoding UTF8
    if ($config -notmatch 'config/features=PackedStringArray\("(\d+\.\d+)"') { throw 'project.godot에서 Godot 버전을 못 읽었다.' }
    $version = $Matches[1]
    $godot = Get-GodotPath $version
    $actual = (& $godot --version | Select-Object -Last 1).Trim()   # 예: 4.8.stable.official.abc
    if (-not $actual.StartsWith("$version.")) { throw "Godot 버전이 다르다. 프로젝트 $version, 실행 파일 $actual" }
    $templates = Join-Path $env:APPDATA "Godot\export_templates\$($actual -replace '\.(official|custom_build).*$', '')"
    if (-not (Test-Path -LiteralPath (Join-Path $templates 'web_nothreads_debug.zip'))) {
        throw "웹 내보내기 템플릿이 없다. Godot 편집기의 '내보내기 템플릿 관리'에서 받아 줘. 위치: $templates"
    }
    Write-Host "웹으로 내보내는 중 ($actual)"
    Invoke-Godot $godot "--headless --path `"$project`" --import" 'import.log' 180
    # 가져오기가 .import 파일을 고칠 수 있어서 그 뒤 시각을 기준으로 삼는다.
    $started = [DateTime]::UtcNow
    Invoke-Godot $godot "--headless --path `"$project`" --export-debug Web `"$(Join-Path $web 'index.html')`"" 'export.log' 180
    foreach ($name in 'index.html', 'index.js', 'index.wasm', 'index.pck') {
        $file = Get-Item -LiteralPath (Join-Path $web $name) -ErrorAction SilentlyContinue
        if (-not $file) { throw "내보내기 결과에 $name 이 없다. 기록: $(Join-Path $BuildRoot 'export.log')" }
    }
    if ((Get-Item -LiteralPath (Join-Path $web 'index.pck')).LastWriteTimeUtc -lt $started) { throw 'index.pck가 새로 만들어지지 않았다.' }
    Set-Content -LiteralPath $stamp -Value $started.Ticks -Encoding ASCII
    return $web
}
