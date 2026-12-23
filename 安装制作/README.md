# 安装制作 · 游戏大厅 v1.6（Win7 x86 完整离线包）

这里只放**打包工程**，不参与游戏运行。

```
安装制作\
├── build_win7_package.ps1   一键构建：payload → NSIS → zip → SHA256
├── installer.nsi            NSIS 安装器脚本（简体中文 / 当前用户安装 / 带卸载）
└── redist\
    └── wv2-109\
        ├── webview2.runtime.x86.109.0.1518.78.nupkg   NuGet 原始包（186 MB）
        ├── extracted\                                解包后的 109 固定版运行时（≈394 MB，裁语言包后 ≈314 MB）
        └── sdk1518\                                  109 的 SDK（备查，最终构建用 Root\_dev\cpp\wv2sdk 2903）
```

## 构建

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File 安装制作\build_win7_package.ps1
# 可选: -Version 1.6  -SkipInstaller  -SkipZip
```

产物（`发布\`）：

| 文件 | 说明 |
|---|---|
| `游戏大厅_v1.6_完整包\` | 绿色版目录（= 安装器 payload） |
| `游戏大厅_v1.6_完整包.zip` | 绿色版压缩包 |
| `游戏大厅_v1.6_安装程序.exe` | NSIS 安装器 |
| `SHA256SUMS.txt` | 上两个产物的 SHA256 |

## payload 是什么

从 `Root\` 取运行所需，从 `redist\wv2-109\extracted` 取运行时：

- `游戏大厅.exe`、`WebView2Loader.dll`、`games.json`、`photo.ico`、`README.md`
- `game\`（8 款网页 + 4 个 EXE，共 12 款：交火、贪吃蛇、太空射手、俄罗斯方块、2048、扫雷、弈静（六棋一室）、拉斯维加斯（入口页 + `vegas\` 内黑杰克 / 比大小 / 斗地主三张嵌入牌桌）、4 个 EXE；
  排除 `tests\`、`install.bat`、`打包说明.txt`）
- `runtime\webview2-109-x86\`（语言包只留 en-US / zh-CN / zh-TW）
- `VERSION.txt`、`version.json`、`使用说明.txt`（脚本生成）

不打包：`_dev\`、`_runtime\`（存档/缓存）、`交火存档_*.json`。

## 安装器

- NSIS 3.10、Unicode、MUI2 简体中文；`RequestExecutionLevel user`，只写 `HKCU`。
- 默认目录 `%LOCALAPPDATA%\Programs\游戏大厅`；检测到已安装会提示覆盖升级。
- 建桌面快捷方式、开始菜单（游戏 + 卸载）、控制面板卸载项；`EstimatedSize` 自动算。
- 卸载时询问是否保留 `_runtime`（存档）。
- 静默安装：`游戏大厅_v1.6_安装程序.exe /S /D=D:\Games\游戏大厅`（`/D` 必须最后）。

## 踩过的坑

1. **makensis 不能在 W: 盘运行**：它把临时 mmap 建在 exe 旁边，W: 上稳定报
   `Internal compiler error #12345: error creating mmap`。脚本会把 `tools\nsis-3.10`
   复制到 `%TEMP%\gh-nsis-3.10` 再调用。
2. **makensis 的输出路径不能含中文**：会报 `Can't open output file`。所以先在 ASCII 的
   `build\` 里产出 `out.exe`，再复制成中文发布名。
3. **`.nsi` / `.ps1` 都要 UTF-8 with BOM**：NSIS 对无 BOM 的中文报 `Bad text encoding`；
   PowerShell 5.1 会把无 BOM 的 UTF-8 当 ANSI，中文直接变乱码、语法报错。
4. `File /r` 不要把 `_runtime` 带进 payload（玩家存档、profile 锁文件）。
5. 109 运行时只留 3 个语言包；缺的语言 Chromium 会回退 en-US。
6. **不要从 W: 盘直接运行安装器**：会弹 `NSIS Error / Error writing temporary file.
   Make sure your temp folder is valid.`，退出码 2。安装器本身没坏，复制到 `C:\Temp`
   再运行即可（本次 v1.4 就是这样装到 K: 的）。

## 版本号怎么改

1. `build_win7_package.ps1` 的默认 `-Version`；
2. `installer.nsi` 的 `!ifndef VERSION` 默认值（脚本会传 `/DVERSION=`，一般不用改）；
3. `Root\VERSION.txt` / `Root\version.json` 由脚本重写，不用手改。

## Win7 前提

Windows 7 **SP1 + KB4474419**（SHA-2 代码签名支持）。缺 KB4474419 时 Edge/WebView2 的
签名校验失败，大厅起不来 —— 这不是包能修的，安装说明里已写明。
