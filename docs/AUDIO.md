# 猴子塔防音频清单

素材位于 [game/assets/audio](../game/assets/audio)。在仓库根目录运行 `python -B tools/audio/build.py`，用 NumPy 和本机 FFmpeg 复建 47 个单声道 WAV 和 14 个循环 Ogg Vorbis。七首旋律配乐为 44.1 kHz 立体声。给命令加 `--music-only` 可只生成七首配乐。

## 默认混音

| Godot 总线 | 默认音量 | 播放内容 |
| --- | ---: | --- |
| Master | −3 dB | 立体声总输出 |
| Music | −9 dB | 关外主题、六关配乐和黑熊低鼓，原速播放 |
| Ambience | −11 dB | 六关环境，原速播放 |
| Combat | −3 dB | 地图定位攻防声、动物声和香蕉事件，经软限幅 |
| UI | −7 dB | 菜单、交易、波次、倍速和结算 |

音效滑块同时调节 Combat 和 UI。首页、选关和每日守园大厅共用一首曲子，切换页面时继续播放。进入关卡时对应配乐渐入，每日守园实战使用所在地图的配乐。黑熊进场时压低关卡配乐并淡入低鼓，离场后恢复。战场暂停时冻结配乐、环境和战斗音效，暂停菜单保留 UI 声。

## 背景音乐

| 场景 | 文件名（.ogg） | 编曲 |
| --- | --- | --- |
| 首页、选关、每日守园大厅 | `home_music` | 126 BPM，木琴、弹拨弦乐和轻沙锤 |
| 竹林小径 | `bamboo_music` | 120 BPM，竹笛和拨弦 |
| 竹溪浅滩 | `stream_music` | 116 BPM，卡林巴和轻敲击，六八拍 |
| 石门竹坡 | `stone_music` | 119 BPM，扬琴音色、拨奏和短敲击 |
| 溪谷栈桥 | `bridge_music` | 123 BPM，摇摆拨弦和木质打击 |
| 雾谷回廊 | `mist_music` | 114 BPM，轻柔气声笛与颤音琴 |
| 月下蕉仓 | `moon_music` | 115 BPM，钢片琴和细碎拨奏 |

## 环境与首领循环

| 场景 | 文件名（.ogg） | 声音 |
| --- | --- | --- |
| 竹林小径 | `bamboo_path` | 干竹叶、远鸟鸣 |
| 竹溪浅滩 | `shallow_stream` | 竹叶、细碎浅水 |
| 石门竹坡 | `stone_pass` | 干竹叶、短石壁回声 |
| 溪谷栈桥 | `ravine_bridge` | 宽水流、零星木板轻响 |
| 雾谷回廊 | `mist_walk` | 收暗的竹林底色、稀疏水滴 |
| 月下蕉仓 | `moon_barn` | 夜虫、远风、留有空隙的拨弦 |
| 黑熊首领在场 | `bear_tension` | 重音逐步收紧的低鼓 |

## 短音效

| 类别 | 文件名（.wav） |
| --- | --- |
| 竹镖猴 | `dart_launch`、`dart_impact` |
| 椰果猴 | `coconut_launch`、`coconut_impact` |
| 藤网猴 | `net_launch`、`net_impact` |
| 穿甲弩猴 | `crossbow_launch`、`crossbow_impact` |
| 雷鼓猴 | `drum_launch`、`drum_impact` |
| 金箍猴王 | `king_swing` |
| 灰尾鼠 | `mouse_spawn`、`mouse_hit`、`mouse_defeat` |
| 疾跑鼬 | `weasel_spawn` |
| 硬壳甲虫 | `beetle_spawn`、`beetle_hit` |
| 背篓浣熊 | `raccoon_spawn` |
| 赤尾狐 | `fox_spawn` |
| 黑熊首领 | `bear_entry`（进场重步和鼻息）、`bear_step`、`bear_charge`（规则挑战的蓄力低吼） |
| 香蕉与战斗奖励 | `banana_taken`、`banana_escaped`、`banana_returning`、`banana_delivered`、`reward` |
| 按钮与交易 | `tap`、`place`、`upgrade`、`sell`、`unaffordable` |
| 波次和暂停 | `wave_start`、`wave_end`、`countdown`、`speed_1`、`speed_2`、`pause`、`resume` |
| 蕉仓模块 | `module_lockbox`、`module_bell`、`module_cart` |
| 首关引导 | `guide_step` |
| 结算与新纪录 | `victory`、`defeat`、`unlock`、`star_rank` |

战斗声使用 20 个常规声部，另给取蕉、失窃、入仓和黑熊进场各留 2 个声部。密集攻击时降低普通动物反应和椰果落地尾音，关键提示出现时压低常规声部。普通高频命中和界面点击以 35 ms 为最短间隔，音高在 0.95 到 1.05 之间微调。椰果按每座塔的一次爆炸播放，雷珠的每一跳跟随落点，金箍棒每次投出播放一次挥棒声，旋转期间只播放怪物的受击反馈。
