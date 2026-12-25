# 기본 브라우저 찾기, 창 없이 켜기, 끄기.
# 조작에는 DevTools 연결이 필요해서 크롬 계열만 쓸 수 있다. 기본 브라우저가 파이어폭스 등이면 Edge로 대신한다.

$ChromiumNames = 'chrome', 'msedge', 'brave', 'whale', 'vivaldi', 'opera', 'chromium'

function Get-DefaultBrowserPath {
    foreach ($scheme in 'https', 'http') {
        $choice = Get-ItemProperty "HKCU:\Software\Microsoft\Windows\Shell\Associations\UrlAssociations\$scheme\UserChoice" -ErrorAction SilentlyContinue
        if (-not $choice) { continue }
        $open = Get-ItemProperty "Registry::HKEY_CLASSES_ROOT\$($choice.ProgId)\shell\open\command" -ErrorAction SilentlyContinue
        if (-not $open) { continue }
        $command = [Environment]::ExpandEnvironmentVariables($open.'(default)')
        if ($command -match '^\s*"([^"]+\.exe)"' -or $command -match '^\s*(.+?\.exe)') {
            if (Test-Path -LiteralPath $Matches[1]) { return $Matches[1] }
        }
    }
    return $null
}

function Get-EdgePath {
    foreach ($base in ${env:ProgramFiles(x86)}, $env:ProgramFiles) {
        $path = Join-Path $base 'Microsoft\Edge\Application\msedge.exe'
        if (Test-Path -LiteralPath $path) { return $path }
    }
    return $null
}

# 시도할 브라우저 순서: 기본 브라우저 → Edge
function Get-BrowserCandidates {
    $list = @()
    $default = Get-DefaultBrowserPath
    if ($default) {
        $name = [IO.Path]::GetFileNameWithoutExtension($default)
        if ($ChromiumNames -contains $name) { $list += $default }
        else { Write-Host "기본 브라우저($name)는 이 도구로 조작할 수 없어 Edge로 대신한다." }
    }
    $edge = Get-EdgePath
    if ($edge -and $list -notcontains $edge) { $list += $edge }
    if (-not $list) { throw '쓸 수 있는 브라우저가 없다. Chrome이나 Edge가 필요하다.' }
    return $list
}

function Start-HiddenBrowser([string]$Url) {
    foreach ($exe in @(Get-BrowserCandidates)) {
        $browserProfile = Join-Path ([IO.Path]::GetTempPath()) ('alchemy_browser_' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory $browserProfile | Out-Null
        $browserArgs = @(
            '--headless=new', '--remote-debugging-port=0', "--user-data-dir=`"$browserProfile`"",
            '--window-size=1280,720', '--no-first-run', '--no-default-browser-check', '--disable-extensions',
            '--mute-audio', '--hide-scrollbars', '--enable-unsafe-swiftshader',
            '--autoplay-policy=no-user-gesture-required', $Url)
        $process = Start-Process -FilePath $exe -ArgumentList $browserArgs -PassThru
        $info = @{ Pid = $process.Id; Started = $process.StartTime.Ticks; Profile = $browserProfile; Exe = $exe; Port = 0 }
        $portFile = Join-Path $browserProfile 'DevToolsActivePort'
        $limit = (Get-Date).AddSeconds(15)
        while ((Get-Date) -lt $limit) {
            if (Test-Path -LiteralPath $portFile) {
                $first = Get-Content -LiteralPath $portFile -TotalCount 1 -ErrorAction SilentlyContinue
                if ($first) { $info.Port = [int]$first; return $info }
            }
            Start-Sleep -Milliseconds 100
        }
        Write-Host "$exe 연결 실패."
        Stop-HiddenBrowser $info
    }
    throw '브라우저를 켜지 못했다.'
}

# 번호가 재사용됐을 수 있으니 시작 시각까지 같을 때만 끈다.
function Stop-OwnProcess([int]$Id, [long]$Started) {
    $process = Get-Process -Id $Id -ErrorAction SilentlyContinue
    if ($process -and $process.StartTime.Ticks -eq $Started) {
        # 먼저 끝난 자식 프로세스 때문에 나오는 메시지는 버린다.
        & cmd.exe /c "taskkill /PID $Id /T /F >nul 2>&1"
        [void]$process.WaitForExit(5000)
    }
}

function Stop-HiddenBrowser($Info) {
    Stop-OwnProcess $Info.Pid $Info.Started
    # 이 도구가 만든 임시 프로필만 지운다.
    if ((Split-Path $Info.Profile -Leaf) -notlike 'alchemy_browser_*') { return }
    for ($i = 0; $i -lt 10 -and (Test-Path -LiteralPath $Info.Profile); $i++) {
        try { Remove-Item -LiteralPath $Info.Profile -Recurse -Force -ErrorAction Stop }
        catch { Start-Sleep -Milliseconds 300 }
    }
    if (Test-Path -LiteralPath $Info.Profile) { Write-Host "임시 프로필이 남았다: $($Info.Profile)" }
}
