# 冰雪与怪物图鉴核查

## 直立怪物与拿蕉动作

六只用户提供的静态 GLB 各有一套战斗和图鉴资源。原始文件保留在项目外的「混元3D-猴塔建模准备」目录。图鉴每只约 30 万三角面，保留原始 4096 贴图。战斗版普通怪物约 2.2 万三角面，黑熊约 3 万，贴图边长 1024。桌面及移动项目共用新战斗模型，此次仅在 Windows 验证，手机包尚未重建或实测。

战斗按三维地面位移推进步态，按空载、负重和冲刺调整步幅。每个脚掌在支撑期相对地面固定，膝关节按脚掌目标求解。模型手掌绑定一束立体香蕉，实际数量仍由战斗的携带量和头顶图标表示。疾跑鼬用另一侧空手取蕉，浣熊抬手后把香蕉抛向背篓骨骼。点击图鉴的「拿香蕉」可重播动作。

### 复建资源

从仓库根目录运行下列 PowerShell 命令。需要 Python 3 和 NumPy、Node.js、Godot 4.7.2。脚本使用这批模型的朝向和体型，若换用新造型，应重新核对 upright_rig.py 的关节位置与区域划分。旧版 build.py 的战斗及图鉴样例已改写到 build/legacy-wildlife，避免覆盖直立角色。

```powershell
$root = (Get-Location).Path
$source = (Resolve-Path '../混元3D-猴塔建模准备').Path
$godot = (Resolve-Path '../工具/Godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe').Path
$cache = (New-Item -ItemType Directory -Force build/upright-cache).FullName
$tools = "$root/tools/wildlife"
Push-Location $cache
try {
    npm install --no-save meshoptimizer@1.3.0
    python -B "$tools/extract_upright.py" "$source"
    node "$tools/reduce_upright.mjs" mouse weasel beetle raccoon fox bear
    & $godot --headless --path "$root/game" --script "$tools/texture_upright.gd" -- "$cache"
    python -B "$tools/pack_upright.py" "$cache"
} finally {
    Pop-Location
}
& $godot --headless --path game --import
& $godot --path game --script "$root/tools/models/render_portraits.gd" -- --animals-only
& $godot --headless --path game --import
```

### 验证记录

Windows、RTX 4060 Laptop、Godot 4.7.2 OpenGL。图鉴 399 项、战斗 107 项、雪景 74 项、猴塔双形态 44 项通过。检查了手掌与果柄位置、浣熊背篓落点、脚掌支撑与抬脚、静止不走步、无货返程及黑熊冲锋。图鉴连续进出 10 次均释放模型与场景引用。1440 × 810，2 倍速，12 座塔与至少 40 只动物持续 30 秒，标准雪景平均 83.3 FPS，帧耗时 P95 为 16.283 ms。

---

# 历史记录（初版四足模型）

2026-12-15 在 Windows、Godot 4.7.2、OpenGL 和 WASAPI 上验证。基准版本为 `7db7c95`。测试使用独立项目目录与存档。

## 玩法与交互

- 第 3 至 6 关使用战斗的 `command_left` 控制风雪，用每只动物自己的倒计时显示脚下霜纹。标准档 60 片远雪、20 片近雪，轻量档 30 片远雪、8 片近雪。暂停菜单的选择在本次运行内保留。
- 「开始游戏」进入主页，右下角上方是猴塔图鉴，下方是怪物图鉴。转动、缩放和复位复用同一套相机交互。图鉴从 `campaign.gd` 读取数值，依次扫描战役波次查找首遇。
- 黑熊半血蓄力只发生在黑熊试炼。按 60 Hz 核对 48 步蓄力、90 步冲锋。常规战斗按实际移动距离驱动步频，攻击到达时播放受击动作。

## 模型交付

六份原始 GLB 及方案建模提示词在 `tools/wildlife/raw/` 和 `tools/wildlife/prompts.txt`。本批使用本地参数化曲面、程序纹理和骨骼蒙皮制作，未调用混元服务。Python 需要 NumPy、SciPy。运行 `python -B tools/wildlife/build.py` 生成全部模型，也可在命令后指定动物英文名。Godot 导入后，用 `tools/models/render_portraits.gd -- --animals-only` 渲染头像。

战斗版与图鉴版位于 `game/assets/models/wildlife/battle/` 和 `gallery/`，从同一套形体参数分别采样。基础色由顶点配色和纹理组合，另有法线贴图与分材质粗糙度、金属度。动作在 `wildlife_actor.gd` 内驱动骨骼。Cargo 骨骼只负责香蕉，空竹篓为独立部件。

| 动物 | 战斗三角面 | 图鉴三角面 | 首遇 |
| --- | ---: | ---: | --- |
| 灰尾鼠 | 9,680 | 195,200 | 竹林小径第 1 波 |
| 疾跑鼬 | 9,896 | 186,490 | 竹溪浅滩第 2 波 |
| 硬壳甲虫 | 10,206 | 169,730 | 石门竹坡第 2 波 |
| 背篓浣熊 | 13,284 | 215,206 | 溪谷栈桥第 3 波 |
| 赤尾狐 | 11,074 | 202,414 | 雾谷回廊第 3 波 |
| 黑熊首领 | 22,176 | 199,026 | 月下蕉仓第 10 波 |

Blender 5.2.5 的 Python 模块已读入 18 份 GLB，逐种核对骨架命名、蒙皮、UV、材质及脚底高度。战斗普通怪物贴图为 512，黑熊为 1024，图鉴为 2048。修正了灰尾鼠取景裁尾、眼球遮挡虹膜、浣熊环尾接缝和狐狸小腿与脚掌间隙。

本机截图在 `build/wildlife-review/`。`compare1/3/5.png` 三列从左到右分别为原始 GLB、图鉴 GLB 与 Godot 导入场景，同一机位对照。`book-*`、`face-*`、`carry-*` 分别记录全身、特写、带蕉背面。`moon-wave10.png` 为战役末波，`windup.png` 和 `charge.png` 为黑熊试炼时序样例。

## 回归

| 脚本 | 检查数 | 实测 |
| --- | ---: | --- |
| `tests/command_snow.gd` | 74 | 单独藤网、后入场、空场、耗尽、倍速与暂停、放塔升级出售、波末清场 |
| `tests/wildlife_battle.gd` | 71 | 末波同屏、网格共享、原生材质、带蕉、重开、回主页、挑战与每日入口 |
| `tests/wildlife_gallery.gd` | 159 | 六种资料与动作、双指事件、连续切换 30 次、加载失败回调与重试、进出 10 次 |
| 既有回归 | 656 | 猴塔图鉴 134，双形态 44，投射物 234，战术 40，规则挑战 19，布塔 74，音频 62，守恒 49 |

十次返回主页后，模型节点和场景弱引用全部释放。Godot 静态内存依次为 83354、83355、83356、83356、83357、83356、83356、83356、83356、83356 KiB，运行峰值 106153 KiB。失败路径由测试向展示页传入空场景。

守恒脚本对照 14 组对局，新旧版本输出一致。月下蕉仓通关样例失窃 12 串、追回 12 串，剩 20 串。雾谷追回挑战失窃 18 串、追回 16 串、逃脱 2 串，剩 18 串。

## 同机负载

RTX 4060 Laptop，1440 × 810，关闭垂直同步。每组独立进程，月下蕉仓 12 座猴塔，持续补足 40 只动物，2 倍速，预热 1 秒后采集 30 秒。飘雪组由测试脚本在上次号令结束后立即再释放。峰值为 Windows 进程工作集。

| 版本 | 平均 FPS | 平均帧耗时 ms | 帧耗时 P95 ms | 峰值 KiB |
| --- | ---: | ---: | ---: | ---: |
| 旧版 | 110.5 | 9.05 | 12.275 | 243396 |
| 新版无雪 | 88.4 | 11.31 | 14.222 | 260308 |
| 标准雪景 | 81.4 | 12.28 | 16.041 | 262612 |
| 轻量雪景 | 83.7 | 11.94 | 15.356 | 259840 |

首轮标准档为 56.0 FPS。将霜纹、近雪和角霜复用为三张 SVG 后复测得到表中结果。用 Godot 运行 `res://tests/release_stress.gd`，默认无雪，添加 `-- --snow` 或 `-- --snow --light` 切换两档。

## 移动端

本机 `build/tafang-wildlife-playtest.apk` 使用 Android 3D Playtest 预设，ARM64，包名 `org.tafang.bananaorchard.playtest`。v2、v3 签名通过，核对了 12 份模型、6 张头像、3 张雪景图、风铃、背景着色器和 5 个新脚本。包内不含测试脚本。

ADB 未连接手机。同一手机的旧版、新版无雪与两档飘雪性能、触控和内存待验。编辑器、桌面和移动调试包使用新战斗模型。正式移动包仍选用原战斗模型，真机通过后在 `orchard_cast.gd` 切换。
