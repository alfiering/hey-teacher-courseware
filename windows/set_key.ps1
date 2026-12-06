# 课件超级工作台 · 填写或更换 DeepSeek API key。key 只保存在本文件夹的 config.local.json，不会上传。
param([switch]$FromInstall)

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

Write-Host '==== 设置 DeepSeek API key ===='
Write-Host '生成教案和逐页提示词需要它。没有的话，到 https://platform.deepseek.com 注册并创建 API key（按用量付费，每节课通常几分钱到几毛钱）。'
Write-Host ''
$VenvPy = Join-Path $Root '.venv\Scripts\python.exe'
if (-not (Test-Path -LiteralPath $VenvPy)) {
    Say-Fail '还没有安装。请先双击「Windows-安装依赖.bat」。'
    Pause-Exit 1
}
$Secure = Read-Host '请粘贴 key（点鼠标右键即可粘贴，屏幕不显示，粘好直接回车；不填直接回车跳过）' -AsSecureString
$Ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($Secure)
try { $Key = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($Ptr) } finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($Ptr) }
$Key = $Key -replace '\s', ''
if (-not $Key) {
    Write-Host '已跳过。以后需要时再双击「Windows-设置DeepSeek密钥.bat」。'
} else {
    $env:DEEPSEEK_KEY = $Key
    $Save = "import json, os, pathlib; p = pathlib.Path('config.local.json'); c = json.loads(p.read_text(encoding='utf-8-sig')) if p.is_file() else {}; c['deepseek_key'] = os.environ['DEEPSEEK_KEY']; p.write_text(json.dumps(c, ensure_ascii=False, indent=2) + chr(10), encoding='utf-8')"
    & $VenvPy -c $Save
    $Saved = $LASTEXITCODE -eq 0
    Remove-Item Env:DEEPSEEK_KEY -ErrorAction SilentlyContinue
    if ($Saved) {
        Say-Ok '已保存。如果工作台正在运行，请关掉它的窗口，再双击「Windows-启动工作台.bat」重新打开。'
    } else {
        Say-Fail '保存失败。请把这个窗口截图发给作者。'
    }
}
if ($FromInstall) { return }
Pause-Exit 0
