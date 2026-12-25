# 이 PC 안에서만 열리는 게임 파일 서버. run.ps1이 따로 켠다.
param([Parameter(Mandatory)][string]$Root, [Parameter(Mandatory)][int]$Port)

$ErrorActionPreference = 'Stop'
$base = [IO.Path]::GetFullPath($Root).TrimEnd('\') + '\'
$types = @{ '.html' = 'text/html; charset=utf-8'; '.js' = 'text/javascript'; '.wasm' = 'application/wasm'; '.png' = 'image/png' }
$listener = New-Object Net.HttpListener
$listener.Prefixes.Add("http://localhost:$Port/")
$listener.Start()
while ($listener.IsListening) {
    $context = $listener.GetContext()
    $response = $context.Response
    try {
        $name = [Uri]::UnescapeDataString($context.Request.Url.AbsolutePath).TrimStart('/')
        if (-not $name) { $name = 'index.html' }
        $path = [IO.Path]::GetFullPath((Join-Path $base $name))
        if ($path.StartsWith($base, 'OrdinalIgnoreCase') -and [IO.File]::Exists($path)) {
            $type = $types[[IO.Path]::GetExtension($path).ToLowerInvariant()]
            if (-not $type) { $type = 'application/octet-stream' }
            $response.ContentType = $type
            $response.Headers['Cache-Control'] = 'no-store'
            $file = [IO.File]::OpenRead($path)
            try {
                $response.ContentLength64 = $file.Length
                $file.CopyTo($response.OutputStream, 1MB)
            }
            finally { $file.Dispose() }
        }
        else { $response.StatusCode = 404 }
    }
    catch { Write-Warning $_ }   # 브라우저가 받다가 끊은 경우. 서버는 계속 돈다
    finally { try { $response.Close() } catch { } }
}
