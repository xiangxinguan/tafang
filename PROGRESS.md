# 开发进度

更新于 2026-11-30。4A、4B 已通过本地联调，当前下一批为 **5A 双端真机回归**。第四阶段按 [第四阶段提示词手册](docs/猴子塔防第四阶段Codex提示词手册.docx) 拆批，后续范围对照 [双平台开发方案](猴子塔防双平台移动游戏开发方案.docx)。

## 已落地

| 范围 | 代码或交付物 | 已有验证 |
| --- | --- | --- |
| 阶段一 | 单地图、单塔、单鼠，首页至结算；本地 UI 流程素材 | Windows 点测追回与逃脱；Android 调试包签名通过 |
| 阶段二 | 三关、三种动物与猴塔、升级、线性解锁、开波快照和战斗动效 | 模拟通关核对 8／8／9 波与 60／76／108 只。Windows 验证胜负、解锁和重启恢复，Android 调试包签名通过 |
| 本地 3D 试玩版 | 三关按 48 像素方格布塔、塔可七成返价出售；首波手动、以后自动接波，六种角色采用实时 3D 模型；另有可并存安装的 ARM64 APK | 无界面回归 61 项通过，覆盖格子吸附、同格选择、旧塔位迁移、出售返还、暂停、1×／2× 通关和失败结算；Windows 图形点测待补。安卓 APK 签名通过，真机待测 |
| 3A | 后三关普通战斗、六节点地图、三个高阶猴塔和对应动效 | Godot 4.7.2 普通波次模拟 126／165／184 只，三关打完。Windows OpenGL 验证选关、地形预览和三种技能绘制。既有回归 62 项通过 |
| 3B | 黑熊首领、分段血条、全战役通关徽章和末关历史最佳 | 六关均模拟通关。后三关 126／165／185 只，末波首领边界 18 项通过。Windows OpenGL 核对首领与终局场景，重启另一个 Godot 进程可读回通关和最佳分数。Android ARM64 调试包签名校验通过，双端真机待测 |
| 4A | Supabase 每日排期迁移、发布读取权限、上海日期查询函数 | WSL Docker 本地迁移已应用。curl 实测已发布 200，未发布和无记录均为 404 `no_schedule`。日期函数按上海 23:59、00:01 及跨年样例通过 |
| 4B | 首页每日守园、发布排期预览、当日缓存、独立挑战成绩 | Windows Godot 4.7.2 OpenGL 从首页验证联网通关、无排期、断连使用当天缓存、断连无有效缓存进入战役，并检查关卡锁定提示。重启读回挑战成绩，战役存档字节一致 |

**待补验**　Android 和 iPhone 真机运行、iOS 导出签名、Figma 在线原型。当前只有 Android 导出预设，手持屏幕方向也未显式配置。真机横屏与安全区在 5A 核对。

## 待开发批次

| 批次 | 本批交付 | 验收点 |
| --- | --- | --- |
| 5A 双端真机回归 | Android 和 iPhone 上验证全战役、接口、暂停与存档 | 覆盖升级、断网、速度时序、同时命中只奖励一次；40 只同屏 30 秒，目标至少 30 FPS |
| 5B 课程交付 | 双端签名材料、UI Flow、接口证据和运维报告 | 五项材料对照课件第 8 页，安装、更新、配置撤回和存档升级记录能复查 |

## 批次交接

2026-11-30｜4A 每日排期与函数｜本地通过｜[迁移](supabase/migrations/20261130000100_daily_challenge.sql)、[Edge Function](supabase/functions/daily-challenge/index.ts)、[本地样例](supabase/fixtures/daily_challenge.sql)｜本地 curl 200／404／404；以 anon 查询验证未发布排期不可读；用生产日期函数验证上海 23:59 和 00:01 分属两天；保留本地已发布样例供 4B 联调｜下一项 4B，Godot 读取排期与成绩隔离。

2026-11-30｜4B 每日守园｜本地通过｜[挑战页](game/scripts/ui/daily_page.gd)、[请求与缓存](game/scripts/services/daily_challenge_client.gd)、[独立成绩](game/scripts/save/daily_scores.gd)｜Windows 图形运行从首页完成四条路径，联网三波保住 20 串，本机不可达端口模拟断连，旧日期缓存被拒绝，无文件时也可回战役。未解锁排期展示前置条件，同日同版本只保留较高分，战役解锁和第 2 波续玩点逐字节保留。62 项原玩法、后三关及 18 项首领回归通过｜下一项 5A，配置设备可访问的接口地址并补双端真机证据。

2026-11-30｜3A 后三关普通战斗｜本地通过｜`game/data/ravine_levels.gd`、`tower_fire.gd`、`campaign_preview.gd`、`tests/ravine_campaign.gd`｜Windows Godot 4.7.2，普通波次全通、穿甲与连锁及猴王上限通过，62 项原玩法回归通过，OpenGL 查看三图和三种技能｜下一项 3B，在月下蕉仓末波队尾接入黑熊。

2026-11-30｜3B 首领与六关闭环｜本地通过，双端真机待测｜[后三关测试](tests/ravine_campaign.gd)、[首领测试](tests/boss_finale.gd)、[Android 调试 APK](build/tafang-stage3-debug.apk)｜Godot 4.7.2 以 1×／2× 确认黑熊在第 10 波 17.6 秒模拟时间作为第 23 只出场，全部战役仅出现一次。只剩两串时取走并归还两串，暂空在途继续，累计失窃 20 串才失败。Windows OpenGL 查看血条、震动、携货和徽章，另进程读回终局记录｜下一项 4A，每日排期与函数。

2026-11-30｜网格布塔与出售｜本地完成，图形点测待补｜`game/data/build_ground.gd`、`game/scripts/battle/orchard_battle.gd`、`game/scripts/ui/tower_dock.gd`、`game/scripts/ui/orchard_board.gd`、`tests/free_build.gd`｜无界面回归 61 项全过：方格吸附、同格选择、旧存档迁移、出售返还七成、三关 1×／2× 通关与失败结算｜下一项为 Windows 与安卓点测网格和出售交互

2026-11-30｜自由布塔与 3D 试玩｜本地完成｜`game/`、`tests/free_build.gd`、`build/tafang-3d-playtest.apk`｜Godot 4.7.2，Windows OpenGL 和无界面回归均通过；Android ARM64 调试包通过 v2/v3 签名校验｜下一项为安卓真机试玩。[战场实录截图](docs/3D战场试玩.png)

每批只记一条，写清通过项、证据和下一步。格式为「日期｜批次｜完成或待补验｜改动入口｜验证环境与结果｜下一项」。范围有变化时同步更新上表。参考 [Anthropic 的跨会话工程实践](https://www.anthropic.com/research/effective-harnesses-for-long-running-agents)。
