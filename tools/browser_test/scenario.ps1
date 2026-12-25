# 조작 순서 읽기와 실행. 실행 전에 전부 검사해서 오타는 게임을 켜기 전에 알려 준다.

function Read-Scenario([string[]]$Lines) {
    $steps = @()
    $number = 0
    foreach ($line in $Lines) {
        $number++
        $text = ($line -replace '#.*$', '').Trim()
        if (-not $text) { continue }
        $words = $text -split '\s+'
        $name = $words[0].ToLowerInvariant()
        $values = @($words | Select-Object -Skip 1)
        $ok = switch ($name) {
            'key' { $values.Count -eq 1 -and $null -ne (Get-KeyInfo $values[0]) }
            'hold' { $values.Count -eq 2 -and $null -ne (Get-KeyInfo $values[0]) -and $values[1] -match '^\d+$' }
            'click' { Test-Points $values 2 }
            'move' { Test-Points $values 2 }
            'drag' { Test-Points $values 4 }
            'wait' { $values.Count -eq 1 -and $values[0] -match '^\d+$' }
            'shot' { $values.Count -eq 1 -and $values[0].IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -lt 0 }
            default { $false }
        }
        if (-not $ok) { throw "조작 $number 번째 줄이 잘못됐다: $text" }
        $steps += , @{ Name = $name; Values = $values }
    }
    if (-not $steps) { throw '조작이 하나도 없다.' }
    return , $steps
}

# x는 0~640, y는 0~360
function Test-Points([string[]]$Values, [int]$Count) {
    if ($Values.Count -ne $Count) { return $false }
    for ($i = 0; $i -lt $Count; $i++) {
        if ($Values[$i] -notmatch '^\d+(\.\d+)?$') { return $false }
        if ([double]$Values[$i] -ge $(if ($i % 2) { 360 } else { 640 })) { return $false }
    }
    return $true
}

function Invoke-Scenario($Steps, [string]$Folder) {
    foreach ($step in $Steps) {
        $v = $step.Values
        switch ($step.Name) {
            'key' { Send-Key $v[0] }
            'hold' { Send-Key $v[0] ([int]$v[1]) }
            'click' { Send-Click $v[0] $v[1] }
            'move' { Send-Move $v[0] $v[1] }
            'drag' { Send-Drag $v[0] $v[1] $v[2] $v[3] }
            'wait' { Wait-DevTools ([int]$v[0]) }
            'shot' { Save-Shot $Folder $v[0] }
        }
    }
}
