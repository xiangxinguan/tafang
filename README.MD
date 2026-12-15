# 猴子塔防

双平台移动开发课程项目。玩家在林口到蕉仓的路线旁布置猴塔，拦下进园或携蕉返程的动物。当前可体验 **六关离线战役**，支持方格布塔、出售返还、自动接波、升级、二倍速、暂停和开波前快照恢复。六种猴塔和六种动物使用实时 3D 模型，黑熊首领在第 6 关末波队尾出现。

启动页只有「开始游戏」一个入口。进入主菜单后，左侧是战役与续玩，右侧是挑战、蕉园和上下排列的「猴塔图鉴」「怪物图鉴」，顶部提供「蕉园金币」「每日签到」和「音量设置」等独立入口。

主菜单的「每日守园」按上海日期更换挑战。游戏自带三种离线排期，新存档可以直接挑战。守完波次并至少保住 1 串香蕉即通关，获得 60 蕉园金币，失守获得 20。页面展示当日地图、来袭动物及个人最佳保蕉数。内置排期与联机排期的纪录分别保存，联机配置的不同版本也各自保留最佳成绩。

每日守园页的本机时间按秒刷新。「开启定位」后使用设备定位，在游戏内离线匹配省、州或直辖市等地区。离开页面或点「停止定位」会停止更新。Windows 已实测，Android 已接入系统定位，iOS 版目前显示实时钟表。

离线地区表由 `tools/build_device_regions.py` 生成，输入为 `@keremmert/react-world-map@1.1.0` 附带的 `states-default.geo.json`。重新生成时需要 Python 的 Shapely 库。[Natural Earth 行政区数据](https://www.naturalearthdata.com/downloads/10m-cultural-vectors/10m-admin-1-states-provinces/) · [发布包说明](https://www.npmjs.com/package/@keremmert/react-world-map/v/1.1.0)

每关的历史星级显示在选关节点下方。首通第 1、4 关后，可在「我的蕉园」把蕉仓从 20 串升级到 24、28 串。新开的普通战役满仓开始，二星需要至少保住本局容量的八成，三星需要保住全部。原有续玩点沿用该局的容量，每日守园和规则挑战统一使用 20 串。

「怪物图鉴」可直接查看全部六只动物。拖动旋转，双指或滚轮缩放，可切换面部特写、自动旋转和四种动作。黑熊另有「规则挑战冲锋」演示。属性和首次出场波次随战役配置读取。

战役第 3 关起，在波次中点击「守园号令」会飘雪 4 个游戏秒。只有释放时已在场的动物脚下出现冰蓝霜纹，速度减半。暂停菜单可以切换标准或轻量雪景。模型与性能记录见[冰雪与怪物图鉴核查](docs/WILDLIFE.md)。

「猴塔图鉴」开放六种猴塔的基础和升级形态，按需加载高清模型，可拖动旋转、滚轮缩放、自动旋转和演示攻击。点击「面部特写」对准五官，点击「视角复位」回到全身。选择配色和配件后点「应用外观」，配色免费。未拥有的金币配件可免费试戴，点击带有价格的「购买并应用」才扣款。星级配件仍需达到战役星数。外观随本地存档保留，图鉴中切换形态只影响预览。两种形态有独立的攻击外观和命中特效，切换后点「演示攻击」即可比较。

「我的蕉园」分为蕉仓装饰、猴塔装饰和功能模块三个页面，支持昼夜过渡、仓库换装、六种猴塔 3D 试装和模块试演。相应关卡解锁模块后，战役首波前可用本局椰壳币选装一个模块，开波后随续玩点锁定。累计星级可解锁部分仓库部件和猴塔配件。

主菜单及蕉园的「蕉园金币」入口显示余额和最近收支。蕉园金币随本机存档跨局保留。通关得 60，失守得 20，关卡历史最佳每提高一星再得 15，规则挑战首次达成额外得 40。金币可购买装饰及优惠套装，也用于 100 金币的加固仓和 180 金币的守园站。对局内布塔、升级猴塔和装配模块使用椰壳币。

主菜单的「每日签到」按上海时间展示最近 30 天。月历逐日显示已签到或未签到，旧存档无法确定的日期显示无记录。签到一次得 45 金币，连续每三天再得 30，奖励同步计入蕉园金币收支。

主菜单的「规则挑战」有三项任务。双桥限塔最多同时放 4 座猴塔，卖掉可腾出名额。雾谷追回要求通关并追回至少 6 串香蕉。黑熊试炼的末波黑熊在半血时会蓄力冲刺。每局达成得 60 蕉园金币，未达成得 20。每项首次达成额外得 40 金币和对应门牌，可在「我的蕉园 → 蕉仓装饰 → 门牌」装备。

六关路线依次为竹林宽弧、逆向沿溪 S 弯、石坡回折、双桥折返、环潭回廊和月潭连环急弯。地图各有独立地标、地表材质和战场配色，静态场景使用 1936 × 1072 的高清底图。[查看六关新路线实机](docs/六关新路线实机.jpg)。

关外界面共用一首轻快主题曲，六张地图各有独立背景音乐。音乐、环境音和战斗音效均可离线合成，主菜单和战斗暂停面板有三路音量设置。[音频清单及复建命令](docs/AUDIO.md)

## Windows 试玩

1. 使用 Godot **4.7.2 stable** 导入 [game/project.godot](game/project.godot)。
2. 按 **F5**，点「开始游戏」进入主菜单，再点「开始战役」。选中「竹林小径」节点，看关卡预览后点「进入战斗」。
3. 先选右侧猴塔，再点地图上高亮的方格（建造位按 64 × 64 像素方格划分）。道路、林口、蕉仓、竹丛、河道、岩石和已有猴塔占据的格子不可建造。点已放置的猴子可以升级，或在右侧按七成返价出售。
4. 点一次「开始守园」。以后每波结束自动倒数 3 秒，期间可补塔或点击倒计时立即开波。右侧的「1×」「2×」可在开波前或战斗中单独选择。暂停也会冻结倒计时。已有续玩进度时，可在主菜单或选关页选择「继续」。

在仓库根目录也可用 PowerShell 运行。将示例中的 Godot 路径换成你的实际安装位置。

```powershell
& 'C:/Godot/Godot_v4.7.2-stable_win64.exe' --path game
```

## 每日守园排期联调

游戏默认加载内置轮换。在需要验证发布排期时，可以给 Godot 配置联调地址。

在 WSL 的项目根目录操作。本机的 Supabase 容器使用 `tafang-local` Docker 网络。应用迁移后，可载入今天的样例并启动函数。

```bash
sudo -n ~/.local/bin/supabase migration up --agent no
sudo -n docker exec -i supabase_db_tafang psql -U postgres -v ON_ERROR_STOP=1 \
  < supabase/fixtures/daily_challenge.sql
sudo -n ~/.local/bin/supabase functions serve daily-challenge \
  --no-verify-jwt --network-id tafang-local --agent no
```

在启动 Windows Godot 前，把环境变量 `TAFANG_DAILY_CHALLENGE_URL` 设为 `http://127.0.0.1:54321/functions/v1/daily-challenge`，或设置 Godot 工程项 `daily_challenge/endpoint`。用手机联调时须配置手机可访问的地址。联机失败时优先使用当天的联机缓存，其次使用内置排期。服务明确返回当天无排期时，直接使用内置排期。

接口返回上海日期、关卡编号、以动物 ID 为键的逐波数量、初始椰壳币和配置版本。无已发布排期返回 HTTP 404 与 `{"error":"no_schedule"}`。同一天调整已发布关卡、波次或初始资金时，递增配置版本，调整前后的成绩各自保留。

## Android 调试包

在 Godot 中选择 `Android 3D Playtest` 预设可从当前源码导出 ARM64 调试包。仓库中的 [3D 试玩 APK](build/tafang-3d-playtest.apk) 对应较早的三关版本。

使用同版导出模板、OpenJDK 17 和 Android SDK，在 Godot 的「项目 → 导出」选择 `Android` 预设。历史调试包可直接下载：[阶段一](build/tafang-phase1-debug.apk)、[阶段二](build/tafang-phase2-debug.apk)。修改游戏后重新导出即可生成对应的调试包。双端真机和发布进度见 [PROGRESS.md](PROGRESS.md)。

## 玩法回归测试

在仓库根目录使用同版 Windows Godot 运行。脚本包含战役和玩法回归、香蕉收支、跨进程读档及 30 秒同屏负载。[发布核查清单](docs/ORCHARD_RELEASE.md)

```powershell
$godot = 'C:/Godot/Godot_v4.7.2-stable_win64_console.exe'
./tools/test_orchard_release.ps1 -Godot $godot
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
