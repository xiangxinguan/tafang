# 猴子塔防

双平台移动开发课程项目。玩家在林口到蕉仓的路线旁布置猴塔，拦下进园或携蕉返程的动物。当前可体验 **前三关离线战役**，支持布塔、升级、二倍速、暂停和开波前快照恢复。

## Windows 试玩

1. 使用 Godot **4.7.2 stable** 导入 [game/project.godot](game/project.godot)。
2. 按 **F5**，进入「开始战役」，从「竹林小径」开始。
3. 先选猴塔，再点圆形塔位，点击「开始下波」。要续玩，在选关页选择「继续」。

本机也可从工作区根目录直接运行。

```powershell
& 'D:/Marika/tools/tafang/godot/Godot_v4.7.2-stable_win64_console.exe' --path game
```

## Android 调试包

使用同版导出模板、OpenJDK 17 和 Android SDK，在 Godot 的「项目 → 导出」选择 `Android` 预设。历史调试包可直接下载：[阶段一](build/tafang-phase1-debug.apk)、[阶段二](build/tafang-phase2-debug.apk)。修改游戏后重新导出即可生成对应的调试包。双端真机和发布进度见 [PROGRESS.md](PROGRESS.md)。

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
