# 游戏大厅 · Win7 x86 完整离线包 构建脚本
# 用法: powershell -NoProfile -ExecutionPolicy Bypass -File 安装制作\build_win7_package.ps1 [-Version 1.7] [-SkipInstaller] [-SkipZip]
# 产物:
#   发布\游戏大厅_v<版本>_完整包\        绿色版目录（解压即用）
#   发布\游戏大厅_v<版本>_完整包.zip     绿色版压缩包
#   发布\游戏大厅_v<版本>_安装程序.exe    NSIS 安装器（当前用户安装，不需要管理员）
#   发布\SHA256SUMS.txt                  上面两个产物的 SHA256
#
# 注意: makensis 在含中文的路径下会报 "Can't open output file"，
#       所以编译在 ASCII 的 build\ 目录里进行，最后再复制成中文发布名。
param([string]$Version = '1.7', [switch]$SkipInstaller, [switch]$SkipZip)

$ErrorActionPreference = 'Stop'
$Root    = Split-Path -Parent $PSScriptRoot
$Release = Join-Path $Root '发布'
$Build   = Join-Path $Root 'build'
$Payload = Join-Path $Build 'payload'
$Stage   = Join-Path $Release "游戏大厅_v${Version}_完整包"
$RuntimeSrc = Join-Path $Root '安装制作\redist\wv2-109\extracted'
# makensis 会把临时 mmap 文件建在自己 exe 旁边；放在 W: 盘会稳定报
# "Internal compiler error #12345: error creating mmap"，所以每次构建都从
# tools\ 复制一份到 C: 的 TEMP 下再跑（tools\ 里那份只作归档/分发用）。
$NsisSrc  = Join-Path $Root 'tools\nsis-3.10'
$NsisHost = Join-Path $env:TEMP 'gh-nsis-3.10'
$Nsis     = Join-Path $NsisHost 'makensis.exe'
$Utf8NoBom = New-Object Text.UTF8Encoding($false)
$Utf8Bom   = New-Object Text.UTF8Encoding($true)

function Step($m) { Write-Host "== $m" -ForegroundColor Cyan }
function RoboCopyChecked($src, $dst, [string[]]$extra) {
    $rcArgs = @($src, $dst, '/E', '/NFL', '/NDL', '/NJH', '/NJS', '/NP', '/R:2', '/W:1') + $extra
    & robocopy @rcArgs | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "robocopy failed ($LASTEXITCODE): $src -> $dst" }
}

Step "清理 build\"
if (Test-Path $Build) { Remove-Item $Build -Recurse -Force }
New-Item -ItemType Directory -Path $Payload -Force | Out-Null

Step "复制大厅与游戏"
$files = '游戏大厅.exe', 'WebView2Loader.dll', 'games.json', 'photo.ico', 'README.md'
foreach ($f in $files) {
    $src = Join-Path $Root "Root\$f"
    if (-not (Test-Path $src)) { throw "缺少文件: $src" }
    Copy-Item $src (Join-Path $Payload $f) -Force
}
# 游戏目录：去掉源码测试与安装脚本，只保留运行所需
RoboCopyChecked (Join-Path $Root 'Root\game') (Join-Path $Payload 'game') @('/XD', 'tests', '/XF', 'install.bat', '打包说明.txt')

Step "复制 WebView2 109 固定版运行时"
RoboCopyChecked $RuntimeSrc (Join-Path $Payload 'runtime\webview2-109-x86') @()
# 只留中/英语言包：84 个语言包约 80 MB，留着纯属浪费（缺的语言会回退 en-US）
$locales = Join-Path $Payload 'runtime\webview2-109-x86\Locales'
if (Test-Path $locales) {
    $keep = 'en-US.pak', 'zh-CN.pak', 'zh-TW.pak'
    Get-ChildItem $locales -File | Where-Object { $keep -notcontains $_.Name } | Remove-Item -Force
}

Step "写版本与说明"
[IO.File]::WriteAllText((Join-Path $Payload 'VERSION.txt'), $Version, $Utf8NoBom)
$verJson = [ordered]@{
    app     = '游戏大厅'
    version = $Version
    channel = 'stable'
    entry   = '游戏大厅.exe'
    builtAt = (Get-Date -Format 'yyyy-MM-dd')
    runtime = 'WebView2 109.0.1518.78 x86 (bundled)'
    minOS   = 'Windows 7 SP1'
}
[IO.File]::WriteAllText((Join-Path $Payload 'version.json'), ($verJson | ConvertTo-Json), $Utf8NoBom)

$readme = @"
游戏大厅 v$Version · 完整离线包
================================

一、这是什么
  本地单机游戏合集，共 12 款：交火（战术射击，含整备 / 战役 / 长街尸潮）、
  贪吃蛇、太空射手、俄罗斯方块、2048、扫雷、弈静（六棋一室）、
  拉斯维加斯（一房三桌：黑杰克 / 比大小 / 斗地主-八位性格 AI 牌友），外加 4 个独立 EXE 小游戏。
  全部离线，不联网、不登录。

二、两种用法
  1) 绿色版（最简单）：把整个文件夹解压到任意位置，双击 游戏大厅.exe。
  2) 安装版：运行 游戏大厅_v${Version}_安装程序.exe，按提示装到当前用户目录，
     自动创建桌面/开始菜单快捷方式和卸载项，不需要管理员。

三、系统要求
  · Windows 7 SP1（32 位 / 64 位均可）、Windows 8 / 8.1、Windows 10 / 11
  · Windows 7 必须先装 SP1 和 KB4474419（SHA-2 代码签名支持）；
    没装这个补丁时，Edge/WebView2 的签名校验会失败，大厅起不来。
  · 不需要 .NET、不需要 VC++ 运行库、不需要联网。
  · 程序本身是 32 位（x86）：32 位系统原生跑，64 位系统用 WOW64 跑。

四、运行时（重要）
  · 包内自带 WebView2 109.0.1518.78 x86 固定版：runtime\webview2-109-x86\
    109 是微软最后一个支持 Windows 7 / 8 / 8.1 的版本。
  · 启动顺序：Win7/8/8.1 先用包内 109；Win10/11 先用系统已装的 WebView2，
    系统没有时自动回退到包内 109。全程不需要联网安装。
  · 不要只把 游戏大厅.exe 拷走：它需要同目录的 game\、games.json、
    WebView2Loader.dll 和 runtime\ 才能运行。

五、存档
  · 进度、设置、排行榜都在 _runtime\profile 里（浏览器 localStorage）。
  · 删掉 _runtime 文件夹 = 清空所有存档；换电脑时把整个文件夹一起拷走即可。

六、卸载
  · 安装版：开始菜单 → 游戏大厅 → 卸载游戏大厅；或 控制面板 → 程序和功能。
    卸载时会询问是否保留 _runtime（存档）。
  · 绿色版：直接删除文件夹；想保留存档就先备份 _runtime。

七、校验
  · 发布目录下的 SHA256SUMS.txt 是安装程序与完整包 zip 的哈希。
  · 校验命令：certutil -hashfile "游戏大厅_v${Version}_安装程序.exe" SHA256

八、常见问题
  · Win7 首次启动慢几秒：109 内核初始化，正常。
  · 杀毒软件拦截 msedgewebview2.exe：把 runtime\webview2-109-x86\ 整个目录加白名单。
  · 提示"未检测到可用的 WebView2 运行时"：确认 runtime\webview2-109-x86\msedgewebview2.exe
    存在，且压缩包是完整解压的。

九、项目
  · https://github.com/EndlessField/EASY-Game-Hall
"@
[IO.File]::WriteAllText((Join-Path $Payload '使用说明.txt'), $readme.Replace("`r`n", "`n").Replace("`n", "`r`n"), $Utf8Bom)

if (-not $SkipInstaller) {
    Step "构建 NSIS 安装程序"
    if (-not (Test-Path (Join-Path $NsisSrc 'makensis.exe'))) { throw "缺少 NSIS: $NsisSrc" }
    if (-not (Test-Path $Nsis)) { Copy-Item $NsisSrc $NsisHost -Recurse -Force }
    if (-not (Test-Path $Nsis)) { throw "复制 makensis 失败: $Nsis" }
    Copy-Item (Join-Path $PSScriptRoot 'installer.nsi') (Join-Path $Build 'installer.nsi') -Force
    $out = Join-Path $Build 'out.exe'
    & $Nsis /V2 /DVERSION=$Version "/DPAYLOAD=$Payload" "/DOUTFILE=$out" (Join-Path $Build 'installer.nsi')
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $out)) { throw "makensis failed: $LASTEXITCODE" }
    Copy-Item $out (Join-Path $Release "游戏大厅_v${Version}_安装程序.exe") -Force
}

Step "生成绿色版目录"
if (Test-Path $Stage) { Remove-Item $Stage -Recurse -Force }
RoboCopyChecked $Payload $Stage @()

if (-not $SkipZip) {
    Step "打包绿色版 zip（GBK 文件名 + 正斜杠，Win7 资源管理器可直接解压）"
    $zipName = "游戏大厅_v${Version}_完整包.zip"
    $zip = Join-Path $Release $zipName
    if (Test-Path $zip) { Remove-Item $zip -Force }
    # 两个坑：
    #   1) Win7 自带 zip 解压只认本地代码页 —— 条目名要用 CP936 写、且不设 UTF-8 标志；
    #   2) .NET 的 ZipFile.CreateFromDirectory 在 Windows 上会写成反斜杠分隔，非标准，
    #      部分解压器会当成文件名的一部分。这里手工建条目，统一用正斜杠。
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    Add-Type -AssemblyName System.IO.Compression
    $enc   = [Text.Encoding]::GetEncoding(936)
    $base  = Split-Path $Stage -Leaf
    $fs    = [IO.File]::Open($zip, 'Create')
    $arch  = New-Object IO.Compression.ZipArchive($fs, [IO.Compression.ZipArchiveMode]::Create, $false, $enc)
    try {
        $root = $arch.CreateEntry("$base/", [IO.Compression.CompressionLevel]::NoCompression)
        foreach ($f in Get-ChildItem $Stage -Recurse -File) {
            $rel = $f.FullName.Substring($Stage.Length + 1).Replace('\', '/')
            $entry = $arch.CreateEntry("$base/$rel", [IO.Compression.CompressionLevel]::Optimal)
            $es = $entry.Open()
            $src = [IO.File]::OpenRead($f.FullName)
            try { $src.CopyTo($es) } finally { $src.Dispose(); $es.Dispose() }
        }
    } finally {
        $arch.Dispose()
        $fs.Dispose()
    }
}

if (-not $SkipInstaller -and -not $SkipZip) {
    Step "计算 SHA256"
    $lines = foreach ($f in @((Join-Path $Release "游戏大厅_v${Version}_安装程序.exe"), (Join-Path $Release "游戏大厅_v${Version}_完整包.zip"))) {
        $h = (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash.ToLower()
        "{0}  {1}" -f $h, (Split-Path $f -Leaf)
    }
    [IO.File]::WriteAllLines((Join-Path $Release 'SHA256SUMS.txt'), @($lines), $Utf8NoBom)
    $lines | ForEach-Object { Write-Host "  $_" }
}

$inst = Join-Path $Release "游戏大厅_v${Version}_安装程序.exe"
$z = Join-Path $Release "游戏大厅_v${Version}_完整包.zip"
$dirSize = (Get-ChildItem $Stage -Recurse -File | Measure-Object Length -Sum).Sum
$parts = @("解压后 {0:N1} MB" -f ($dirSize/1MB))
if (Test-Path $inst) { $parts += "安装程序 {0:N1} MB" -f ((Get-Item $inst).Length/1MB) }
if (Test-Path $z)    { $parts += "zip {0:N1} MB" -f ((Get-Item $z).Length/1MB) }
Write-Host ("完成: " + ($parts -join ' · ')) -ForegroundColor Green
