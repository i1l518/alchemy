# 브라우저와 DevTools(웹소켓)로 주고받기. 명령을 보내고, 그 사이 들어온 콘솔 기록을 모은다.

function Connect-DevTools([int]$Port) {
    $page = $null
    $limit = (Get-Date).AddSeconds(10)
    while (-not $page -and (Get-Date) -lt $limit) {
        # 5.1은 JSON 배열을 한 덩어리로 넘기므로 변수에 받은 뒤 거른다.
        $targets = Invoke-RestMethod "http://127.0.0.1:$Port/json/list" -TimeoutSec 5
        $page = $targets | Where-Object { $_.type -eq 'page' } | Select-Object -First 1
        if (-not $page) { Start-Sleep -Milliseconds 100 }
    }
    if (-not $page) { throw '게임 탭을 찾지 못했다.' }
    $socket = New-Object System.Net.WebSockets.ClientWebSocket
    if (-not $socket.ConnectAsync([Uri]$page.webSocketDebuggerUrl, [Threading.CancellationToken]::None).Wait(10000)) {
        throw 'DevTools 연결 시간이 넘었다.'
    }
    $script:Dev = @{
        Socket = $socket; NextId = 1; Replies = @{}; Log = New-Object Collections.ArrayList
        Receiving = $null; Buffer = New-Object byte[] 65536; Message = New-Object IO.MemoryStream
    }
    [void](Invoke-DevTools 'Runtime.enable')
    [void](Invoke-DevTools 'Page.enable')
}

function Disconnect-DevTools {
    if ($script:Dev) { $script:Dev.Socket.Dispose(); $script:Dev = $null }
}

# 최대 $Ms 동안 기다리며 도착한 메시지를 처리한다. 메시지 하나를 처리하면 $true.
function Receive-DevToolsMessage([int]$Ms) {
    $d = $script:Dev
    if (-not $d.Receiving) {
        $segment = New-Object 'ArraySegment[byte]' -ArgumentList @(, $d.Buffer)
        $d.Receiving = $d.Socket.ReceiveAsync($segment, [Threading.CancellationToken]::None)
    }
    if (-not $d.Receiving.Wait($Ms)) { return $false }
    $result = $d.Receiving.Result
    $d.Receiving = $null
    if ($result.MessageType -eq 'Close') { throw '브라우저 연결이 끊겼다.' }
    $d.Message.Write($d.Buffer, 0, $result.Count)
    if (-not $result.EndOfMessage) { return $true }
    $text = [Text.Encoding]::UTF8.GetString($d.Message.ToArray())
    $d.Message.SetLength(0)
    $message = ConvertFrom-Json $text
    if ($message.id) { $d.Replies[[int]$message.id] = $message }
    elseif ($message.method -eq 'Runtime.consoleAPICalled') {
        $parts = foreach ($a in $message.params.args) { if ($null -ne $a.value) { $a.value } else { $a.description } }
        [void]$d.Log.Add([pscustomobject]@{ Level = $message.params.type; Text = ($parts -join ' ') })
    }
    elseif ($message.method -eq 'Runtime.exceptionThrown') {
        $detail = $message.params.exceptionDetails
        [void]$d.Log.Add([pscustomobject]@{ Level = 'exception'; Text = "$($detail.text) $($detail.exception.description)" })
    }
    return $true
}

function Invoke-DevTools([string]$Method, [hashtable]$Params = @{}, [int]$TimeoutMs = 20000) {
    $d = $script:Dev
    $id = $d.NextId++
    $json = @{ id = $id; method = $Method; params = $Params } | ConvertTo-Json -Depth 10 -Compress
    $segment = New-Object 'ArraySegment[byte]' -ArgumentList @(, [Text.Encoding]::UTF8.GetBytes($json))
    if (-not $d.Socket.SendAsync($segment, 'Text', $true, [Threading.CancellationToken]::None).Wait($TimeoutMs)) {
        throw "$Method 보내기 시간이 넘었다."
    }
    $watch = [Diagnostics.Stopwatch]::StartNew()
    while (-not $d.Replies.ContainsKey($id)) {
        if ($watch.ElapsedMilliseconds -gt $TimeoutMs) { throw "$Method 응답 시간이 넘었다." }
        [void](Receive-DevToolsMessage 100)
    }
    $reply = $d.Replies[$id]
    $d.Replies.Remove($id)
    if ($reply.error) { throw "$Method 실패: $($reply.error.message)" }
    return $reply.result
}

# 기다리는 동안에도 콘솔 기록을 받는다.
function Wait-DevTools([int]$Ms) {
    $watch = [Diagnostics.Stopwatch]::StartNew()
    while (($left = $Ms - $watch.ElapsedMilliseconds) -gt 0) { [void](Receive-DevToolsMessage ([int]$left)) }
}

function Get-PageValue([string]$Expression) {
    $reply = Invoke-DevTools 'Runtime.evaluate' @{ expression = $Expression; returnByValue = $true }
    if ($reply.exceptionDetails) { throw "페이지 확인 실패: $($reply.exceptionDetails.text)" }
    return $reply.result.value
}

# Godot 기본 웹 페이지는 게임이 시작되면 로딩 표시(#status)를 없앤다.
function Wait-GameReady([int]$TimeoutSec = 60) {
    $limit = (Get-Date).AddSeconds($TimeoutSec)
    while ((Get-Date) -lt $limit) {
        $state = Get-PageValue @'
(() => {
  if (document.readyState !== "complete" || !document.getElementById("canvas")) return "loading";
  if (!document.getElementById("status")) return "ready";
  const n = document.getElementById("status-notice");
  return n && n.style.display === "block" ? "error: " + n.textContent : "loading";
})()
'@
        if ($state -eq 'ready') { Wait-DevTools 1000; return }
        if ($state -like 'error:*') { throw "게임이 안 켜졌다. $state" }
        Wait-DevTools 200
    }
    throw "게임이 $TimeoutSec 초 안에 켜지지 않았다."
}
