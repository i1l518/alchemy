# 키와 마우스. 좌표는 게임 기준 640x360이고 화면에서는 2배다.

$ViewScale = 2
$SpecialKeys = @{
    ESC = 'Escape', 'Escape', 27; ENTER = 'Enter', 'Enter', 13; SPACE = ' ', 'Space', 32; TAB = 'Tab', 'Tab', 9
    BACKSPACE = 'Backspace', 'Backspace', 8; DELETE = 'Delete', 'Delete', 46; SHIFT = 'Shift', 'ShiftLeft', 16
    LEFT = 'ArrowLeft', 'ArrowLeft', 37; UP = 'ArrowUp', 'ArrowUp', 38
    RIGHT = 'ArrowRight', 'ArrowRight', 39; DOWN = 'ArrowDown', 'ArrowDown', 40
}

# 이름 → 브라우저 키 정보. 모르는 키면 $null.
function Get-KeyInfo([string]$Name) {
    $upper = $Name.ToUpperInvariant()
    if ($upper -match '^[A-Z]$') { return @{ key = $upper.ToLowerInvariant(); code = "Key$upper"; vk = [int][char]$upper } }
    if ($upper -match '^[0-9]$') { return @{ key = $upper; code = "Digit$upper"; vk = [int][char]$upper } }
    if ($SpecialKeys.ContainsKey($upper)) {
        $k = $SpecialKeys[$upper]
        return @{ key = $k[0]; code = $k[1]; vk = $k[2] }
    }
    return $null
}

function Send-Key([string]$Name, [int]$HoldMs = 80) {
    $k = Get-KeyInfo $Name
    $params = @{ type = 'rawKeyDown'; key = $k.key; code = $k.code; windowsVirtualKeyCode = $k.vk }
    [void](Invoke-DevTools 'Input.dispatchKeyEvent' $params)
    Wait-DevTools $HoldMs
    $params.type = 'keyUp'
    [void](Invoke-DevTools 'Input.dispatchKeyEvent' $params)
    Wait-DevTools 50
}

function Send-Mouse([string]$Type, [double]$X, [double]$Y, [bool]$Down = $false) {
    $params = @{ type = $Type; x = $X * $ViewScale; y = $Y * $ViewScale; button = 'none'; buttons = [int]$Down }
    if ($Type -ne 'mouseMoved') { $params.button = 'left'; $params.clickCount = 1 }
    elseif ($Down) { $params.button = 'left' }
    [void](Invoke-DevTools 'Input.dispatchMouseEvent' $params)
    Wait-DevTools 40   # 게임이 한 프레임 이상 처리할 시간
}

function Send-Move([double]$X, [double]$Y) { Send-Mouse 'mouseMoved' $X $Y }

function Send-Click([double]$X, [double]$Y) {
    Send-Move $X $Y
    Send-Mouse 'mousePressed' $X $Y $true
    Send-Mouse 'mouseReleased' $X $Y
}

function Send-Drag([double]$X1, [double]$Y1, [double]$X2, [double]$Y2) {
    Send-Move $X1 $Y1
    Send-Mouse 'mousePressed' $X1 $Y1 $true
    $steps = 12
    for ($i = 1; $i -le $steps; $i++) {
        Send-Mouse 'mouseMoved' ($X1 + ($X2 - $X1) * $i / $steps) ($Y1 + ($Y2 - $Y1) * $i / $steps) $true
    }
    Send-Mouse 'mouseReleased' $X2 $Y2
}
