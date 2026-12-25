# 사진 저장, 콘솔 기록 저장, 오류 고르기.

Add-Type -AssemblyName System.Drawing

function Save-Shot([string]$Folder, [string]$Name) {
    $reply = Invoke-DevTools 'Page.captureScreenshot' @{ format = 'png' }
    $bytes = [Convert]::FromBase64String($reply.data)
    $number = @(Get-ChildItem -LiteralPath $Folder -Filter *.png).Count + 1
    $path = Join-Path $Folder ('{0:00}_{1}.png' -f $number, $Name)
    [IO.File]::WriteAllBytes($path, $bytes)
    Write-Host "사진: $path"
    if (Test-BlankImage $bytes) { throw "사진이 한 가지 색뿐이다. 게임 화면이 안 그려졌다: $path" }
}

function Test-BlankImage([byte[]]$Bytes) {
    $stream = New-Object IO.MemoryStream(, $Bytes)
    $image = New-Object Drawing.Bitmap $stream
    try {
        $first = $image.GetPixel(0, 0).ToArgb()
        for ($y = 0; $y -lt $image.Height; $y += 23) {
            for ($x = 0; $x -lt $image.Width; $x += 23) {
                if ($image.GetPixel($x, $y).ToArgb() -ne $first) { return $false }
            }
        }
        return $true
    }
    finally { $image.Dispose(); $stream.Dispose() }
}

# 콘솔 기록을 파일에 덧붙이고 오류 줄만 돌려준다.
function Save-ConsoleLog([string]$Folder) {
    if (-not $script:Dev -or $script:Dev.Log.Count -eq 0) { return }
    $entries = @($script:Dev.Log)
    $lines = $entries | ForEach-Object { "[$($_.Level)] $($_.Text)" }
    Add-Content -LiteralPath (Join-Path $Folder 'console.txt') -Value $lines -Encoding UTF8
    $entries | Where-Object { $_.Level -eq 'exception' -or $_.Text -cmatch '\bERROR:' } | ForEach-Object { $_.Text }
}
