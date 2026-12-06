# 课件超级工作台 · 每次使用时运行。这个窗口开着，工作台就在运行；关掉窗口就停止。

$Root = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $Root

function Pause-Exit([int]$Code) {
    Write-Host ''
    Read-Host '按回车关闭这个窗口' | Out-Null
    exit $Code
}
function Say-Ok([string]$Text)   { Write-Host "√ $Text" -ForegroundColor Green }
function Say-Warn([string]$Text) { Write-Host "△ $Text" -ForegroundColor Yellow }
function Say-Fail([string]$Text) { Write-Host "× $Text" -ForegroundColor Red }
function Find-Program([string[]]$Relative) {
    foreach ($base in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:LOCALAPPDATA)) {
        if (-not $base) { continue }
        foreach ($rel in $Relative) {
            $path = Join-Path $base $rel
            if (Test-Path -LiteralPath $path) { return $path }
        }
    }
    return $null
}

$Host.UI.RawUI.WindowTitle = '课件超级工作台（使用期间不要关闭这个窗口）'

# 点到黑色窗口里时，Windows 会暂停窗口里的程序（「快速编辑」），工作台就像卡住了。这里只对本窗口关掉它。
try {
    $Sig = '[DllImport("kernel32.dll")] public static extern IntPtr GetStdHandle(int h);
[DllImport("kernel32.dll")] public static extern bool GetConsoleMode(IntPtr h, out uint m);
[DllImport("kernel32.dll")] public static extern bool SetConsoleMode(IntPtr h, uint m);'
    $K = Add-Type -MemberDefinition $Sig -Name ConsoleMode -Namespace HeyTeacher -PassThru
    $H = $K::GetStdHandle(-10); $M = [uint32]0
    if ($K::GetConsoleMode($H, [ref]$M)) { [void]$K::SetConsoleMode($H, [uint32](($M -bor 0x80) -band 0xFFBF)) }
} catch {}

$VenvPy = Join-Path $Root '.venv\Scripts\python.exe'
if (-not (Test-Path -LiteralPath $VenvPy)) {
    Say-Fail '还没有安装。请先双击「Windows-安装依赖.bat」。'
    Pause-Exit 1
}
$Port = 8792
$Url = "http://127.0.0.1:$Port/"

function Test-Workbench {
    try {
        $req = [System.Net.WebRequest]::Create($Url + 'api/ping')
        $req.Proxy = $null          # 不经过加速器/代理
        $req.Timeout = 2000
        $resp = $req.GetResponse()
        try { $body = (New-Object System.IO.StreamReader($resp.GetResponseStream())).ReadToEnd() } finally { $resp.Close() }
        return $body -match '"app"\s*:\s*"allsubject-local-workbench"'
    } catch { return $false }
}
function Test-PortBusy {
    $client = New-Object System.Net.Sockets.TcpClient
    try { $client.Connect('127.0.0.1', $Port); return $true } catch { return $false } finally { $client.Close() }
}

if (Test-Workbench) {
    Write-Host '工作台已经在运行，正在打开浏览器。'
    Start-Process $Url
    Start-Sleep -Seconds 2
    exit 0
}
if (Test-PortBusy) {
    Say-Fail "端口 $Port 被其他程序占用，工作台没有启动（也没有关闭那个程序）。"
    Write-Host '可以重启电脑后再试；还不行请把这个窗口截图发给作者。'
    Pause-Exit 1
}

$env:PYTHONUTF8 = '1'           # 所有文字文件按 UTF-8 读写，不受 Windows 系统编码影响
$env:PYTHONIOENCODING = 'utf-8'
$Server = Start-Process -FilePath $VenvPy -ArgumentList @('-X', 'utf8', '-u', 'web\local_server.py', "$Port") -WorkingDirectory $Root -NoNewWindow -PassThru
for ($i = 0; $i -lt 75; $i++) {
    if (Test-Workbench) {
        Start-Process $Url
        Write-Host ''
        Say-Ok "工作台已打开：$Url"
        Write-Host '  使用期间请不要关闭这个窗口；用完直接关掉即可。'
        Write-Host '  课程资料保存在本文件夹的 data\local_workbench 里。'
        $Server.WaitForExit()
        exit $Server.ExitCode
    }
    if ($Server.HasExited) {
        Say-Fail '工作台启动失败。请把这个窗口截图发给作者。'
        Pause-Exit 1
    }
    Start-Sleep -Milliseconds 200
}
Say-Fail '工作台没有在预期时间内启动。请把这个窗口截图发给作者。'
try { $Server.Kill() } catch {}
Pause-Exit 1
