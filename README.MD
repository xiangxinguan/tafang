# 猴子塔防

双平台移动开发课程项目。玩家在林口到蕉仓的路线旁布置猴塔，拦下进园或携蕉返程的动物。当前可体验 **前三关离线战役**，支持方格布塔、出售返还、自动接波、升级、二倍速、暂停和开波前快照恢复。战场上的三种猴塔和三种动物使用实时 3D 模型。

## Windows 试玩

1. 使用 Godot **4.7.2 stable** 导入 [game/project.godot](game/project.godot)。
2. 按 **F5**，进入「开始战役」，从「竹林小径」开始。
3. 先选右侧猴塔，再点地图上高亮的方格（建造位按 48 像素方格划分）。道路、林口、蕉仓、竹丛、河道、岩石和已有猴塔占据的格子不可建造。点已放置的猴子可以升级，或在右侧按七成返价出售。
4. 点一次「开始守园」。以后每波结束自动倒数 3 秒，期间可补塔或点击倒计时立即开波。暂停也会冻结倒计时。要续玩，在选关页选择「继续」。

本机可双击 `D:\智能终端\试玩猴子塔防.lnk`，或用 PowerShell 运行。

```powershell
& 'D:/智能终端/工具/Godot-4.7.2/Godot_v4.7.2-stable_win64.exe' --path 'D:/智能终端/tafang/game'
```

## Android 调试包

新版 [3D 试玩 APK](build/tafang-3d-playtest.apk) 面向 ARM64 安卓设备，可与阶段二应用并存，两者存档独立。在 Godot 中选择 `Android 3D Playtest` 预设可重新导出此版本。

使用同版导出模板、OpenJDK 17 和 Android SDK，在 Godot 的「项目 → 导出」选择 `Android` 预设。历史调试包可直接下载：[阶段一](build/tafang-phase1-debug.apk)、[阶段二](build/tafang-phase2-debug.apk)。修改游戏后重新导出即可生成对应的调试包。双端真机和发布进度见 [PROGRESS.md](PROGRESS.md)。

## 玩法回归测试

在仓库根目录使用同版 Godot 运行，测试会从首页模拟鼠标点击，并按 1×、2× 跑完三关。

```powershell
& 'D:/智能终端/工具/Godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe' --headless --path game --script (Resolve-Path tests/free_build.gd)
```

## 从哪里读代码

| 目录 | 入口 |
| --- | --- |
| `game/scenes/` | [main.tscn](game/scenes/main.tscn) 挂载游戏入口 |
| `game/data/` | [campaign.gd](game/data/campaign.gd) 定义目前的三关、动物、猴塔和波次 |
| `game/scripts/` | `battle/` 战斗规则，`ui/` 页面与表现，`save/` 本地存档 |
| `game/assets/` | 图标和共用 Theme，PNG 替换位置见视觉规范 |
| `supabase/` | [本地项目配置](supabase/config.jsonc)，用于后续每日挑战 |
| `docs/` | [UI 视觉规范](docs/UI_STYLE_GUIDE.md)、第一阶段流程素材和环境搭建报告 |

接手开发先读 [AGENTS.md](AGENTS.md)，再看 [工程约束](CONSTRAINTS.md) 和 [当前批次](PROGRESS.md)。
