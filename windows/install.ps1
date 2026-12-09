# 课件超级工作台 · Windows 安装：第一次使用前运行一次。检查电脑、准备 Python 环境、安装依赖。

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

$Host.UI.RawUI.WindowTitle = '课件超级工作台 · 安装'
Write-Host '==== 课件超级工作台 · 安装（Windows）===='
Write-Host ''

# 0. 解除「从网上下载的文件」标记，之后双击不再反复弹出安全提示
Get-ChildItem -LiteralPath $Root -Recurse -File -ErrorAction SilentlyContinue | Unblock-File -ErrorAction SilentlyContinue

# 1. 找一个 3.11 或更新的 Python（优先 3.12，依赖最齐全）
$Check = "import sys; sys.exit(0 if sys.version_info >= (3, 11) else 1)"
# 每一项是「程序|参数」，用 | 分开
$Candidates = @('py|-3.12', 'py|-3.13', 'py|-3.11', 'py|-3', 'python')
foreach ($v in @('312', '313', '311')) {
    $Candidates += "$env:LOCALAPPDATA\Programs\Python\Python$v\python.exe"
    $Candidates += "$env:ProgramFiles\Python$v\python.exe"
}
$Py = $null
foreach ($c in $Candidates) {
    $parts = @($c -split '\|')
    $exe = $parts[0]; $pre = @($parts | Select-Object -Skip 1)
    if (-not (Get-Command $exe -ErrorAction SilentlyContinue)) { continue }
    try {
        & $exe @pre -c $Check 2>$null | Out-Null
        if ($LASTEXITCODE -eq 0) { $Py = $parts; break }
    } catch {}
}
if (-not $Py) {
    Say-Fail '没有找到 Python 3.11 或更新版本。'
    Write-Host ''
    Write-Host '  请这样做：'
    Write-Host '  1. 在马上打开的网页里，下载「Windows installer (64-bit)」（建议 3.12）'
    Write-Host '  2. 双击安装，第一页一定要勾选最下面的「Add python.exe to PATH」，再点「Install Now」'
    Write-Host '  3. 装完后回到工作台文件夹，再双击一次「Windows-安装依赖.bat」'
    Start-Process 'https://www.python.org/downloads/windows/'
    Pause-Exit 1
}
$PyExe = $Py[0]; $PyPre = @($Py | Select-Object -Skip 1)
Say-Ok ("Python：" + (& $PyExe @PyPre --version 2>&1))

# 2. 在本文件夹里建立独立环境，不影响电脑上的其他软件
$VenvPy = Join-Path $Root '.venv\Scripts\python.exe'
if (-not (Test-Path -LiteralPath $VenvPy)) {
    Write-Host '… 正在建立工作台专用的 Python 环境'
    & $PyExe @PyPre -m venv .venv
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $VenvPy)) {
        Say-Fail '建立环境失败。请把这个窗口截图发给作者。'
        Pause-Exit 1
    }
}

# 2b. 微软 VC++ 运行库：读 PDF 的 PyMuPDF 和照片文字识别都要用到其中的 msvcp140.dll。
#     很多电脑已经装过（别的软件会顺带安装），新电脑或刚重装的系统可能没有。
$VcUrl = 'https://aka.ms/vs/17/release/vc_redist.x64.exe'
function Test-VcRuntime {
    $sys = Join-Path $env:WINDIR 'System32'
    return (Test-Path -LiteralPath (Join-Path $sys 'msvcp140.dll')) -and (Test-Path -LiteralPath (Join-Path $sys 'vcruntime140_1.dll'))
}
if (Test-VcRuntime) {
    Say-Ok '微软 VC++ 运行库已安装'
} else {
    Write-Host '… 这台电脑缺少微软 VC++ 运行库，正在从微软官网下载安装（约 25 MB）'
    $VcExe = Join-Path $env:TEMP 'vc_redist.x64.exe'
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        $OldProgress = $ProgressPreference; $ProgressPreference = 'SilentlyContinue'   # 显示进度会让下载慢很多倍
        try { Invoke-WebRequest -Uri $VcUrl -OutFile $VcExe -UseBasicParsing } finally { $ProgressPreference = $OldProgress }
        # 只运行微软签名的安装程序
        $Sig = Get-AuthenticodeSignature -FilePath $VcExe
        if ($Sig.Status -ne 'Valid' -or $Sig.SignerCertificate.Subject -notmatch 'O=Microsoft Corporation') { throw 'not signed by Microsoft' }
        Write-Host '  弹出「你要允许此应用对你的设备进行更改吗？」时，请点「是」。'
        Start-Process -FilePath $VcExe -ArgumentList @('/install', '/passive', '/norestart') -Wait | Out-Null
    } catch {}
    Remove-Item -LiteralPath $VcExe -ErrorAction SilentlyContinue
    if (Test-VcRuntime) {
        Say-Ok '微软 VC++ 运行库已安装'
    } else {
        Say-Fail '没能自动安装微软 VC++ 运行库，工作台需要它才能读 PDF。'
        Write-Host '  请在马上打开的网页里下载「vc_redist.x64.exe」，双击安装（点「安装」，弹出提示点「是」），'
        Write-Host '  装好后再双击一次「Windows-安装依赖.bat」。'
        Start-Process $VcUrl
        Pause-Exit 1
    }
}

# 3. 安装依赖：先用国内的清华镜像（快），失败再用官方源。
#    只装现成的安装包（--only-binary）：不会在这台电脑上从源码编译（编译常常超时失败）。
Write-Host '… 正在下载并安装依赖（约 200 MB，第一次大约 5–20 分钟，取决于网速）'
$Mirror = @('-i', 'https://pypi.tuna.tsinghua.edu.cn/simple')
function Install-From([string]$File, [string[]]$More) {
    $pipArgs = @('-m', 'pip', 'install', '--disable-pip-version-check', '--progress-bar', 'on', '--timeout', '60', '--only-binary=:all:', '-r', $File) + $More
    & $VenvPy @pipArgs | Out-Host   # 只显示，不混进返回值
    return ($LASTEXITCODE -eq 0)
}
function Install-Deps([string]$File) {
    if (Install-From $File $Mirror) { return $true }
    Write-Host ''
    Write-Host '… 镜像下载失败，改用官方源重试'
    return (Install-From $File @())
}
& $VenvPy -m pip install --disable-pip-version-check --quiet --upgrade pip @Mirror 2>$null | Out-Null
if (-not (Install-Deps 'requirements-community.txt')) {
    Write-Host ''
    Say-Fail '依赖安装失败。请检查网络后再双击一次；还不行就把这个窗口截图发给作者，并告诉作者 Windows 版本。'
    Pause-Exit 1
}
$ImportOut = @(& $VenvPy -c "import pymupdf, docx, pptx, PIL, reportlab, playwright" 2>&1 | ForEach-Object { "$_" })
if ($LASTEXITCODE -ne 0) {
    $Reason = $ImportOut | Where-Object { $_ -match 'Error' } | Select-Object -Last 1
    Say-Fail '依赖装完但无法加载。原因：'
    Write-Host "  $Reason" -ForegroundColor Red
    if (($ImportOut -join ' ') -match 'DLL') {
        Write-Host '  这通常是缺少微软 VC++ 运行库。请在马上打开的网页下载「vc_redist.x64.exe」并安装，'
        Write-Host '  装好后再双击一次「Windows-安装依赖.bat」。还不行请把这个窗口截图发给作者。'
        Start-Process $VcUrl
    } else {
        Write-Host '  请把这个窗口截图发给作者。'
    }
    Pause-Exit 1
}
Say-Ok '依赖已安装'

# 3b. 可选：教材照片文字识别。装不上也不影响使用。
function Test-Ocr { & $VenvPy -c "from rapidocr_onnxruntime import RapidOCR" 2>$null | Out-Null; return ($LASTEXITCODE -eq 0) }
Write-Host '… 正在安装教材照片文字识别（可选，约 100 MB）'
$OcrOk = (Install-Deps 'requirements-ocr.txt') -and ((Test-Ocr) -or ((Install-From 'requirements-ocr.txt' ($Mirror + @('numpy<2'))) -and (Test-Ocr)))
if ($OcrOk) {
    Say-Ok '照片文字识别已安装'
} else {
    Say-Warn '这台电脑装不上照片文字识别，工作台照常使用。教材请尽量用文字版 PDF 或 Word。'
}

# 4. 检查另外两个软件（不影响启动，缺了只是部分功能用不了）
Write-Host ''
if (Find-Program @('Google\Chrome\Application\chrome.exe')) {
    Say-Ok 'Google Chrome 已安装'
} else {
    Say-Warn '没找到 Google Chrome：自动操作 Gemini Notebook 需要它。下载：https://www.google.com/chrome/'
}
if (Find-Program @('LibreOffice\program\soffice.exe')) {
    Say-Ok 'LibreOffice 已安装'
} else {
    Say-Warn '没找到 LibreOffice：检查 PPTX 课件、生成逐页预览需要它。下载：https://www.libreoffice.org/download/download/'
}

$Config = Join-Path $Root 'config.local.json'
if (-not ((Test-Path -LiteralPath $Config) -and (Select-String -LiteralPath $Config -Pattern '"deepseek_key"' -Quiet))) {
    Write-Host ''
    Write-Host '还差一步：填写 DeepSeek API key（生成教案和提示词要用）。'
    & (Join-Path $PSScriptRoot 'set_key.ps1') -FromInstall
}

Write-Host ''
Write-Host '==== 安装完成 ===='
Write-Host '以后每次使用，双击「Windows-启动工作台.bat」即可。'
Pause-Exit 0
