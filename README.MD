# 猴子塔防

双平台移动开发课程项目。玩家在林口到蕉仓的路线旁布置猴塔，拦下进园或携蕉返程的动物。当前可体验 **六关离线战役**，支持方格布塔、出售返还、自动接波、升级、二倍速、暂停和开波前快照恢复。六种猴塔和六种动物使用实时 3D 模型，黑熊首领在第 6 关末波队尾出现。

首页的「每日守园」按上海日期读取已发布排期。同一天的不同配置版本各自记最佳保蕉数，战役续玩点保存在战役存档。

六关路线依次为竹林宽弧、逆向沿溪 S 弯、石坡回折、双桥折返、环潭回廊和月潭连环急弯。地图各有独立地标、地表材质和战场配色，静态场景使用 1936 × 1072 的高清底图。[查看六关新路线实机](docs/六关新路线实机.jpg)。

关外界面共用一首轻快主题曲，六张地图各有独立背景音乐。音乐、环境音和战斗音效均可离线合成，首页和战斗暂停面板有三路音量设置。[音频清单及复建命令](docs/AUDIO.md)

## Windows 试玩

1. 使用 Godot **4.7.2 stable** 导入 [game/project.godot](game/project.godot)。
2. 按 **F5**，进入「开始战役」。选中「竹林小径」节点，看关卡预览后点「进入战斗」。
3. 先选右侧猴塔，再点地图上高亮的方格（建造位按 48 像素方格划分）。道路、林口、蕉仓、竹丛、河道、岩石和已有猴塔占据的格子不可建造。点已放置的猴子可以升级，或在右侧按七成返价出售。
4. 点一次「开始守园」。以后每波结束自动倒数 3 秒，期间可补塔或点击倒计时立即开波。右侧的「1×」「2×」可在开波前或战斗中单独选择。暂停也会冻结倒计时。要续玩，在选关页选择「继续」。

在仓库根目录也可用 PowerShell 运行。将示例中的 Godot 路径换成你的实际安装位置。

```powershell
& 'C:/Godot/Godot_v4.7.2-stable_win64.exe' --path game
```

## 本地每日守园

在 WSL 的项目根目录操作。本机的 Supabase 容器使用 `tafang-local` Docker 网络。应用迁移后，可载入今天的样例并启动函数。

```bash
sudo -n ~/.local/bin/supabase migration up --agent no
sudo -n docker exec -i supabase_db_tafang psql -U postgres -v ON_ERROR_STOP=1 \
  < supabase/fixtures/daily_challenge.sql
sudo -n ~/.local/bin/supabase functions serve daily-challenge \
  --no-verify-jwt --network-id tafang-local --agent no
```

Windows 上的 Godot 默认请求 `http://127.0.0.1:54321/functions/v1/daily-challenge`。切换联调地址时，可设置环境变量 `TAFANG_DAILY_CHALLENGE_URL`，或设置 Godot 工程项 `daily_challenge/endpoint`。用手机联调时须配置手机可访问的地址。

接口返回上海日期、关卡编号、以动物 ID 为键的逐波数量、初始椰壳币和配置版本。无已发布排期返回 HTTP 404 与 `{"error":"no_schedule"}`。同一天调整已发布关卡、波次或初始资金时，递增配置版本，调整前后的成绩各自保留。

## Android 调试包

在 Godot 中选择 `Android 3D Playtest` 预设可从当前源码导出 ARM64 调试包。仓库中的 [3D 试玩 APK](build/tafang-3d-playtest.apk) 对应较早的三关版本。

使用同版导出模板、OpenJDK 17 和 Android SDK，在 Godot 的「项目 → 导出」选择 `Android` 预设。历史调试包可直接下载：[阶段一](build/tafang-phase1-debug.apk)、[阶段二](build/tafang-phase2-debug.apk)。修改游戏后重新导出即可生成对应的调试包。双端真机和发布进度见 [PROGRESS.md](PROGRESS.md)。

## 玩法回归测试

在仓库根目录使用同版 Windows Godot 运行。脚本检查原网格玩法、战役与终局存档、实体攻击时序，以及分组音效和关键音效并发。

```powershell
$godot = 'C:/Godot/Godot_v4.7.2-stable_win64_console.exe'
foreach ($test in 'free_build', 'ravine_campaign', 'boss_finale', 'projectile_motion', 'battle_audio') {
    & $godot --display-driver headless --audio-driver WASAPI --path game --script (Resolve-Path "tests/$test.gd")
    if ($LASTEXITCODE -ne 0) { break }
}
```

## 从哪里读代码

| 目录 | 入口 |
| --- | --- |
| `game/scenes/` | [main.tscn](game/scenes/main.tscn) 挂载游戏入口 |
| `game/data/` | [campaign.gd](game/data/campaign.gd) 定义六关、动物、猴塔和波次，后三关配置位于 [ravine_levels.gd](game/data/ravine_levels.gd) |
| `game/scripts/` | `battle/` 战斗规则，`ui/` 页面与表现，`save/` 本地存档 |
| `game/assets/` | 图标和共用 Theme，PNG 替换位置见视觉规范 |
| `tools/models/` | GLB 角色、攻击物和塔卡头像的生成脚本 |
| `supabase/` | [每日排期迁移](supabase/migrations/20261130000100_daily_challenge.sql)和[查询函数](supabase/functions/daily-challenge/index.ts) |
| `docs/` | [UI 视觉规范](docs/UI_STYLE_GUIDE.md)、第一阶段流程素材和环境搭建报告 |

接手开发先读 [AGENTS.md](AGENTS.md)，再看 [工程约束](CONSTRAINTS.md) 和 [当前批次](PROGRESS.md)。
