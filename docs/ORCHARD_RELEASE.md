# 蕉园整备发布核查

## Windows 回归

在仓库根目录用 Godot 4.7.2 运行。脚本先检验战役、挑战及音频，再分两个进程写入与读取开波快照，最后打开战场跑 30 秒负载。

```powershell
./tools/test_orchard_release.ps1 -Godot 'C:/Godot/Godot_v4.7.2-stable_win64_console.exe'
```

| 检查 | 2026-12-03 结果 |
| --- | --- |
| 香蕉守恒 | 49 项通过。六关战役通关、战役失守、三项挑战胜负和每日守园样例均满足「仓库剩余 + 逃脱 = 20」以及「取走 − 追回 = 逃脱」 |
| 开波续玩 | 进程在第 1 波开始后退出。另一进程从快照恢复已支付的警铃架，140 币保持不变，首只携蕉动物按既有规则减速 |
| 三星保存 | 已有三星后用 15 串结算为一星，重新读盘仍为三星 |
| 战场负载 | Windows、OpenGL、WASAPI，i7-13620H／RTX 4060，1440 × 810 窗口。30.00 秒持续至少 40 只动物、12 座塔和 2× 战斗速度 |
| 负载数据 | 1800 个战斗物理帧，中位 0.122 ms、P95 0.291 ms。渲染均值 224.4 FPS、P95 帧间隔 5.277 ms。战斗音频池 28 个声部，峰值占用 20 个，共启动 2075 次播放 |

战斗物理耗时计量范围为战斗更新函数。渲染帧间隔另列，手机真机测量使用设备自身数据。

## 构建与资源

| 文件 | 核查结果 |
| --- | --- |
| [project.godot](../game/project.godot) | 1280 × 720 基准画布、移动端横屏、GL Compatibility，AudioManager 已注册 |
| [export_presets.cfg](../game/export_presets.cfg) | Android 和 iOS 均导出项目资源并排除 `tests/*`，Android 包名和 iOS Bundle ID 均为 `org.tafang.bananaorchard` |
| [Android 调试 APK](../build/tafang-orchard-debug.apk) | Windows 导出及 v2／v3 签名校验通过。清单核对 ARM64、min SDK 24、target SDK 36 和横屏 |
| [iOS 资源 ZIP](../build/tafang-orchard-ios-resources.zip) | 从 iOS 预设导出资源包，覆盖与 Android 一致的 25 个资源入口及其实际导入目标 |
| iOS 原生构建 | 预设采用 Xcode 项目导出。原生签名及设备安装留待 macOS／Xcode 和项目的 Apple Team ID。 [Godot iOS 导出要求](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html) |

两包已检查六关底图、动态蕉仓与暖光贴图、猴塔配件、装配和挑战数据、黑熊蓄力脚本以及模块、结算和教程音效。实际导入目标随包存在，测试脚本已排除。Android 的签名是本机调试签名，Android 和 iOS 真机安装均待设备验证。
