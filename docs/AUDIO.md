# 猴子塔防音频清单

素材位于 [game/assets/audio](../game/assets/audio)。在仓库根目录运行 `python -B tools/audio/build.py`，用 NumPy 和本机 FFmpeg 复建 41 个 44.1 kHz、16 位单声道 WAV 和 8 个已启用循环的 Ogg Vorbis。

## 默认混音

| Godot 总线 | 默认音量 | 播放内容 |
| --- | ---: | --- |
| Master | −3 dB | 立体声总输出 |
| Music | −9 dB | 首页音乐与黑熊低鼓，原速播放 |
| Ambience | −11 dB | 六关环境，原速播放 |
| Combat | −3 dB | 地图定位攻防声、动物声和香蕉事件，经软限幅 |
| UI | −7 dB | 菜单、交易、波次、倍速和结算 |

音效滑块同时调节 Combat 和 UI。黑熊低鼓在进场重步后淡入，离场后淡出。战场暂停时冻结环境、战斗音效和低鼓，暂停菜单保留 UI 声。

## 循环音轨

| 场景 | 文件名（.ogg） | 声音 |
| --- | --- | --- |
| 首页 | `home_music` | 暖木琴、轻拨弦 |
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
| 黑熊首领 | `bear_entry`（进场重步和鼻息）、`bear_step` |
| 香蕉与战斗奖励 | `banana_taken`、`banana_escaped`、`banana_returning`、`banana_delivered`、`reward` |
| 按钮与交易 | `tap`、`place`、`upgrade`、`sell`、`unaffordable` |
| 波次和暂停 | `wave_start`、`wave_end`、`countdown`、`speed_1`、`speed_2`、`pause`、`resume` |
| 结算与新纪录 | `victory`、`defeat`、`unlock` |

战斗声使用 20 个常规声部，另给取蕉、失窃、入仓和黑熊进场各留 2 个声部。密集攻击时降低普通动物反应和椰果落地尾音，关键提示出现时压低常规声部。普通高频命中和界面点击以 35 ms 为最短间隔，音高在 0.95 到 1.05 之间微调。椰果按每座塔的一次爆炸播放，雷珠的每一跳跟随落点，金箍棒一次挥动播放一段完整声音。
