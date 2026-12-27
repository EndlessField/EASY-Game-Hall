# EASY Game Hall · 游戏大厅

**Windows 本地单机游戏大厅**：一个 32 位 WebView2 宿主窗口，卡片式游戏库；所有游戏离线可玩、零网络依赖。

当前版本：**v1.7**（2026-12-24）· **12 款游戏**（8 款网页 + 4 款本地程序）

## 游戏

| 游戏 | 类型 | 说明 |
|---|---|---|
| 交火 | 网页 · 四页一体 | 战术射击：主页 / 整备大厅 / 战役 / 长街尸潮，共用一份存档（v3.6.4） |
| 弈静 | 网页 · 六棋一室 | 国际象棋 / 中国象棋 / 围棋 / 五子棋 / 军棋 / 中国跳棋合并为一个安静棋室。军棋含翻棋（4×8 暗子）与明棋（5×12 陆战棋），完整规则、AI、悔棋、提示、规则栏、本地双人、自动与手动存档 |
| 拉斯维加斯 | 网页 · 一房三桌 | 大厅只占一张卡；牌房内同一顶栏切换三张牌桌：**黑杰克**（原 21 点，AI / 同屏双人，三张牌桌、加倍、分牌、旧存档迁移）、**比大小**（三枚骰子对掷、筹码下注、豹子、连胜与生涯战绩）、**斗地主**（8 位性格 AI 牌友：狂攻 / 保守 / 均衡 / 快攻 / 精算 / 读心 / 重炮 / 奇袭；牌友簿可选人 / 自动轮换；叫地主、14 种牌型、提示、炸弹与春天倍数）。换桌保留牌局，外层统一音效 / 规则 |
| 贪吃蛇 | 网页 | 多主题皮肤、本地最高分、触屏与键盘双操作 |
| 太空射手 | 网页 | 竖版弹幕射击，三档难度，Boss 战与僚机合成 |
| 俄罗斯方块 | 网页 | 经典方块、等级加速、多套主题、断点续玩 |
| 2048 | 网页 | 数字合成、自动存档、撤销一步、合成音效 |
| 扫雷 | 网页 | 无猜版扫雷，小中盘纯推理可通关 |
| 丧尸末日 / 如果你被困在了同一天 / 狼人杀 / 猫国建设者 | 本地程序 | 4 个独立 32 位 exe，一键启动 |

## 下载与安装

到 [Releases](https://github.com/EndlessField/EASY-Game-Hall/releases/latest) 下载：

| 文件 | 说明 |
|---|---|
| `EASY-Game-Hall_v1.7_Setup.exe` | 安装版（约 123 MB）。装到 `%LOCALAPPDATA%\Programs\游戏大厅`，当前用户，不需要管理员 |
| `EASY-Game-Hall_v1.7_Portable.zip` | 绿色版（约 168 MB）。解压到任意目录，双击 `游戏大厅.exe` |
| `SHA256SUMS.txt` | 上面两个文件的 SHA256 |

系统要求：

- Windows 7 **SP1 + KB4474419** / 8 / 8.1 / 10 / 11，32 位与 64 位均可。
- 包内自带 **WebView2 109.0.1518.78 x86 固定版**；Win7/8/8.1 不联网也能跑，Win10/11 优先用系统 WebView2。
- 不需要 .NET、VC++ 运行库或联网。

## 目录

```text
EASY-Game-Hall/
├── Root/                    游戏大厅运行目录（安装源 / 绿色版内容）
│   ├── 游戏大厅.exe          32 位 x86 WebView2 宿主
│   ├── WebView2Loader.dll
│   ├── games.json           12 款游戏清单（拉斯维加斯内部三桌只占一条）
│   ├── game/                所有游戏（含 弈静.html、拉斯维加斯.html 入口）
│   ├── game/vegas/          拉斯维加斯内部三张嵌入式牌桌（黑杰克 / 比大小 / 斗地主）
│   ├── _dev/                大厅 C++ 源码与 Node 测试
│   └── _runtime/            运行时生成（存档，不提交）
├── 安装制作/                 NSIS 安装器与一键构建脚本
├── README.md
└── CHANGELOG.md
```

`Root/_runtime`、`安装制作/redist`、发布目录与 zip 不提交到仓库；完整离线运行时与安装包见 Releases。

## 从源码构建

需要：Visual Studio 2022 C++ 工具链（x86）、NSIS 3.10、WebView2 109 x86 固定版（放在 `安装制作\redist\wv2-109\extracted`）。

```bat
Root\_dev\cpp\build_game_hall.bat
powershell -NoProfile -ExecutionPolicy Bypass -File 安装制作\build_win7_package.ps1 -Version 1.7
```

产物在 `发布\`：完整包目录、`游戏大厅_v1.7_完整包.zip`、`游戏大厅_v1.7_安装程序.exe`、`SHA256SUMS.txt`。

## 测试

```bat
cd Root\_dev\tests
node hall_check.js         :: 清单 / 页面 / 本地依赖 / 图标
node hall_page_test.js     :: 大厅页卡片、搜索、过滤、宿主消息
node games_smoke_test.js   :: 清单 12 页 + 牌房内部三张嵌入牌桌，共 15 页各跑 90 帧

cd Root\game\breach
node tests\run_all.js      :: 交火 25 个测试
```

v1.7 实测：`hall_check` 143/143、`hall_page_test` 33/33、`games_smoke_test` 15/15；
真实宿主导出 `games=12 available=12 modes=4`，牌房入口 `游戏/拉斯维加斯.html` 与内部三张牌桌真实宿主 `--probe` 均 `errors=0`。
无头 Edge 真实交互：牌房整合 45 项断言 + 斗地主旧回归 64 项 + 性格牌友 / 牌友簿 / 行为统计 24 项新断言全过；覆盖切换/音效/规则/深链/牌局保留及手机 390×844、小屏 360×640。960 局自动对局实测八位性格在叫分率、主动领出、留牌、用炸与抢队友牌权上均有显著区分。

## 许可

游戏与代码见仓库内各目录的 README / LICENSE。交火为 MIT。
