# 归位·劫 — 品牌资源（水墨飞白）

本目录存放「归位·劫」的水墨飞白 LOGO 成品、各平台图标与生成源码。
来源：`G:\AI\app逆向\KnightChessGodot\design-demos\logo\`，取定稿系列 `jie_shuimo_choice_*`（`shuimo(mask, variant='dark', mode='dry', seed=21)`）。

> **接入状态（2026-12-07）**：已接入。工程已升级为 Godot 4.8 RC2（`config/features=PackedStringArray("4.8", "Mobile")`），`project.godot` 的图标与启动图、`export_presets.cfg` 的图标路径均已更新，并已导出 Windows 包实际启动验证。

---

## 一、目录结构

```
assets/brand/
├─ icon/     单字「劫」图标（深形 / 浅形 / 单色，多尺寸）+ 各平台图标
├─ splash/   16:9 启动图（深底 / 浅底）
├─ lockup/   组合版「归位·劫」
└─ src/      生成源码（可复现）
```

---

## 二、墨色与底色

| 名称 | 色值 | 用途 |
|---|---|---|
| 深墨 dark | `#101819` | 浅色底上的主墨色（图标、组合、浅底启动图） |
| 米白墨 light | `#F2EBDB` | 深色底上的反白墨色 |
| 单色 mono | `#0C1112` | 单色图标 / 压印 / 烫印，保留毛边 alpha |
| 深底启动图底 | `#0D1214` | `banner_darkbg` 的纸底，也是 `boot_splash/bg_color` |
| 浅底启动图底 | `#EFE6D3` | `banner_lightbg` 的纸底（宣纸米白），也用作移动端图标底 |
| 深底描边光晕 | `#F5E6C7` | 仅深底版使用，约 0.004×字高描边 + 0.012×字高极淡外发光 |

笔意：干笔为主，墨少纸白多，断在边缘与收笔处；中心保留实笔骨架，远看仍是「劫」。飞墨 46 点、笔锋分叉 8 支。

---

## 三、icon/ — 单字「劫」图标

### 3.1 原始成品（透明底 RGBA）

字形按预乘 alpha 缩放（非直接拉伸），四周留安全区。

| 文件 | 尺寸 | 用途 / 推荐场景 |
|---|---|---|
| `jie_shuimo_choice_icon_dark_2048.png` | 2048² | **工程 `config/icon` 与 Windows 导出图标（当前使用）**，桌面高分辨率源 |
| `jie_shuimo_choice_icon_dark_1024.png` | 1024² | 桌面中尺寸、宣传图 |
| `jie_shuimo_choice_icon_dark_512.png` | 512² | 启动器 / 商店小图 / 任务栏 |
| `jie_shuimo_choice_icon_dark_256.png` | 256² | 窗口图标、favicon 大图 |
| `jie_shuimo_choice_icon_light_2048.png` | 2048² | 深色底 UI、深色商店横幅、深色主题图标 |
| `jie_shuimo_choice_icon_light_1024.png` | 1024² | 深色底中尺寸 |
| `jie_shuimo_choice_icon_mono_2048.png` | 2048² | 单色压印 / 烫印 / 单色图标源 |
| `jie_shuimo_choice_icon_mono_1024.png` | 1024² | 单色中尺寸 |
| `jie_shuimo_choice_mono_512.png` | 512² | 单色小图 |
| `jie_shuimo_choice_mono_256.png` | 256² | 单色 256 |
| `jie_shuimo_choice_mono_256_simplified.png` | 256² | **简化版（3px 中值滤波）**，清掉贴边孤立墨点，保留轮廓毛边 |

### 3.2 平台图标（由 2048 源高质量缩放生成）

移动端图标必须是不透明方图（iOS App Store 与 Android 启动器均不允许透明），因此统一采用**宣纸底 `#EFE6D3` + 深墨**：40~120px 仍能看清字形，且与 `banner_lightbg` 的品牌观感一致。≤128px 的尺寸用 `mono_256_simplified` 简化版打底，避免墨粒糊成噪点。全部由 2048 源 LANCZOS 直接缩放，**不是小图拉伸**。

| 文件 | 尺寸 | 平台键 / 用途 |
|---|---|---|
| `icon_40.png` | 40² | iOS `spotlight_40x40`（简化版） |
| `icon_76.png` | 76² | iOS `ipad_76x76`（简化版） |
| `icon_80.png` | 80² | iOS `spotlight_80x80`（简化版） |
| `icon_120.png` | 120² | iOS `iphone_120x120`（简化版） |
| `icon_152.png` | 152² | iOS `ipad_152x152` |
| `icon_167.png` | 167² | iOS `ipad_167x167` |
| `icon_180.png` | 180² | iOS `iphone_180x180` |
| `icon_1024.png` | 1024² | iOS `app_store_1024x1024` |
| `android_icon_192.png` | 192² | Android `launcher_icons/main_192x192` |
| `android_adaptive_foreground_432.png` | 432² | Android 自适应前景（透明底，字形缩至约 60%，落在 66% 安全区内） |
| `android_adaptive_background_432.png` | 432² | Android 自适应背景（纯色 `#EFE6D3`） |

### 3.3 尺寸策略

- **桌面 / 主图标**：`config/icon` 与 Windows 导出均指向 `icon_dark_2048`（高分辨率源，由引擎按需使用，不拉伸）。
- **≤256 的位图切片**：`icon_dark_256`；**≤128** 一律用 `mono_256_simplified`。
- **圆形遮罩 / 自适应图标**：字形已留安全区；Android 用上面的 432 前景/背景组合。
- ≤48px 不建议再用飞白版，需另做几何化重绘。
- 旧的 iOS 图标仍在 `assets/shared/icons/ios/`，未删除也未修改，仅导出预设不再引用；Android 旧图标目录原本不存在。

---

## 四、splash/ — 16:9 启动图

| 文件 | 尺寸 | 说明 |
|---|---|---|
| `jie_splash_lockA_white_2560x1440.png` | 2560×1440 | **当前 `boot_splash/image`**：纯白 `#FFFFFF` 底，组合「归位·劫」整体居中，视觉块高 57.99% |
| `jie_splash_lockA_white_1920x1080.png` | 1920×1080 | 同规格 1080p 备选 |
| `source/jie_shuimo_lockA_dark_2048.png` | 2048² | 字形来源（用户指定）：lockA 组合图，整体裁切后缩放，未重新生成笔意 |
| `jie_shuimo_choice_banner_darkbg_16x9.png` | 2560×1440 | 深底版（`#0D1214` + 米白墨），保留作白底方案的备选 |
| `jie_shuimo_choice_banner_lightbg_16x9.png` | 2560×1440 | 浅底版（`#EFE6D3` + 深墨），宣传物料备用 |

### 做法与量化

- 从 lockA 原图按 alpha 取整体视觉块（x 238–1808、y 671–1402，1571×732，含「归位·」与间隔点），LANCZOS 缩放到目标高度后居中贴到纯白画布。
- 按“整体视觉块高 60%”计算时，2560 宽下需要 1855 px，左右只剩 13.8% 留白，与“不小于 15%”冲突；按约定**留白优先**，宽度封顶到 70%（1792 px）。
- 最终 2560×1440：视觉块 1792×835，`h/H = 57.99%`，左右留白各 384 px（15.00%），上下 302/303 px。
- 1920×1080：视觉块 1344×626，`h/H = 57.96%`，左右留白各 288 px（15.00%）。

### 启动链路（应用内启动画面接管）

引擎级 `boot_splash` 只负责“窗口出现 → 首个真实帧”之间的那段空白，因此仍使用**同一张白底图、同一个白色底色**，保证即使引擎先给一块白，也是同一块白，不会出现“白→字→白→菜单”的跳变。

真正的停留改由应用内启动画面负责：

| 环节 | 实现 |
|---|---|
| 主场景 | `run/main_scene="res://src/main/BootSplash.tscn"`（`src/main/BootSplash.gd`） |
| 第一屏 | 纯白 `#FFFFFF` 底 + 居中「归位·劫」（`jie_splash_lockA_white_2560x1440.png`，`STRETCH_KEEP_ASPECT_COVERED`），与引擎启动图同一张 |
| 后台加载 | `ResourceLoader.load_threaded_request("res://main.tscn", "PackedScene", true)` 真线程加载，主菜单实例化后才挂载 |
| 停留规则 | **显示时长 = max(3 秒, 实际加载耗时)**；计时起点是启动画面**首帧真正绘制**（`await RenderingServer.frame_post_draw`），不是进程启动，也不是场景实例化 |
| 加载快于 3 秒 | 显示满 3 秒再淡出，不提前切走 |
| 加载慢于 3 秒 | 继续停留，直到加载完成再淡出；期间用 2.8% 幅度的极缓呼吸（1.6s 正弦往返）避免死帧 |
| 淡出 | 单次 250ms `SINE` 淡出到模式选择（`#05080e` 深色菜单） |
| 超时兜底 | 首帧起 **15 秒**仍未加载完 → 显示“加载时间较长（已超过 15 秒），可先进入菜单”+「直接进入菜单」按钮 |
| 失败兜底 | 加载失败 → 显示可读错误 +「仍要进入菜单」按钮，可同步回退进入菜单 |
| 引擎启动图停留 | `boot_splash/minimum_display_time=0`（不再用 3000 干扰应用内计时） |

> 为什么阈值取 15 秒：本机正常加载约 0.05s（线程取回主菜单），3 秒规则生效；机械硬盘或冷缓存下最坏也在数秒级。15 秒足以覆盖慢盘并留出余量，又不会让用户面对无限等待。

---

## 五、lockup/ — 组合版「归位·劫」

横排：`归位`（约 0.35H，alpha 0.86，墨量略降）＋ 间隔点 ＋ `劫`（1H，同一定稿笔意）。`劫` 为视觉主体，`归位` 轻，靠字号与墨量区分。

| 文件 | 尺寸 | 用途 / 推荐场景 |
|---|---|---|
| `jie_shuimo_choice_lockup_dark_2048.png` | 2048² | 主菜单标题、章节封面、浅色底宣传图 |
| `jie_shuimo_choice_lockup_dark_1024.png` | 1024² | 常规界面标题、网页头图 |
| `jie_shuimo_choice_lockup_light_2048.png` | 2048² | 深色底标题、深色启动后页面 |
| `jie_shuimo_choice_lockup_light_1024.png` | 1024² | 深色底常规标题 |

注：本定稿系列未出组合单色版；若需烫印/压印单色组合，需另行生成。

---

## 六、src/ — 生成源码

| 文件 | 作用 |
|---|---|
| `logo_lib.py` | 字体栅格化、遮罩缩放/定位、噪声、距离场、合成 |
| `ink.py` | 偏枯水墨渲染 `shuimo()` 与材质采样 |
| `build_choice.py` | 定稿成套导出脚本（图标、组合、启动图、验证图、联系表） |
| `ZhiMangXing.ttf` | 志莽行书，字形底稿（SIL OFL 1.1，可商用/嵌入） |
| `tex_ink.jpg` | AI 生成墨/纸材质，仅取高频墨粒 |
| `README.md` | 源码参数表与复现说明 |

复现：在 `src/` 目录执行 `python build_choice.py all`。定稿参数：`dry` 档、`seed=21`、边缘扰动 amp 1.35、核心不透明度 0.88、飞墨 46 点、笔锋分叉 8 支、渗墨 0.0045×字高。

> `build_choice.py` 顶部的 `OUT` 仍是设计稿原路径；如需在本工程重出图，先把 `OUT` 改到本目录。平台图标（3.2）由 2048 源另行缩放生成，不在该脚本内。

---

## 七、配置接入记录（原值 → 新值）

`project.godot`：

| 配置项 | 原值 | 新值 |
|---|---|---|
| `application/config/icon` | `res://icon.png` | `res://assets/brand/icon/jie_shuimo_choice_icon_dark_2048.png` |
| `application/boot_splash/image` | （无此段，引擎默认启动图） | `res://assets/brand/splash/jie_splash_lockA_white_2560x1440.png`（曾用 `...banner_darkbg_16x9.png`、`...lockB...`，均已替换） |
| `application/boot_splash/bg_color` | （无） | `Color(1, 1, 1, 1)` = `#FFFFFF`（与白底图一致，避免启动瞬间闪深色） |
| `application/boot_splash/use_filter` | （无） | `true` |
| `application/boot_splash/show_image` | （无） | `true` |
| `application/boot_splash/fullsize` | （无） | `true` |
| `application/boot_splash/minimum_display_time` | （无） | `0`（应用内启动画面已接管停留，引擎层不再用 3000 干扰计时） |
| `application/run/main_scene` | `res://main.tscn` | `res://src/main/BootSplash.tscn`（应用内启动画面） |

`export_presets.cfg`：

| 位置 | 原值 | 新值 |
|---|---|---|
| preset.2 Windows Desktop `application/icon` | `res://icon.png` | `res://assets/brand/icon/jie_shuimo_choice_icon_dark_2048.png` |
| preset.3 Windows Standard 2048 `application/icon` | `res://icon.png` | 同上 |
| preset.4 Windows Lite 1024 `application/icon` | `res://icon.png` | 同上 |
| preset.0 iOS `icons/*` 共 8 项 | `res://assets/shared/icons/ios/icon_*.png` | `res://assets/brand/icon/icon_*.png` |
| preset.1 Android `launcher_icons/*` 共 3 项 | `res://assets/shared/icons/android/*.png` | `res://assets/brand/icon/android_*.png` |

旧图标归档：`icon.png`（1024×1024，42,042 B）与 `icon.png.import` → `assets/.deprecated/`（未删除）。

> 未改动 `paths.cfg`。

---

## 八、生效验证记录

### 8.1 引擎级空白（硬上限）

本机（Godot 4.8 RC2、Forward+ / Vulkan 1.4.329、RTX 3060 Ti、2560×1440）实测进程启动时间线：

| 事件 | 时刻（进程启动起） |
|---|---|
| 窗口出现 | 0.65–0.94s |
| Vulkan 实例就绪（AccessKit / Vulkan instance） | ≈234ms |
| Vulkan 设备就绪 | ≈690ms |
| 着色器 / 管线初始化 | 815ms → 2510ms（约 1.7s） |
| 首个真实帧呈现 | 2.4–2.9s |

→ **窗口出现到首个真实帧 ≈ 1.7–2.0s，是引擎/驱动层硬上限**。对照测试：关闭 `pipeline_cache`、关闭 `shader_cache`、切 `gl_compatibility` 均未改善（反而 3.0s+）；pck 大小与主场景加载不是瓶颈（`--quit-after 2` 无头 33–38ms、窗口 58–71ms）；启动图 PNG 仅 167KB，不构成瓶颈。因此应用内启动画面只能做到“首帧内容一出现就是字形”，无法把 2 秒级的引擎空白压到 0。

### 8.2 应用内启动画面时间线（导出包实测）

导出 Windows 包实测，引擎内截视口 + `--log-file` 打点；时刻为 `Time.get_ticks_msec()` 绝对毫秒。

**正常加载**

| 事件 | 绝对时刻 ms | 相对首帧 |
|---|---|---|
| 启动画面首帧绘制 | 2828 | 0 |
| 主菜单线程加载完成 | 2872 | +44ms |
| 菜单就绪（adopt） | 2875 | +47ms |
| 淡出开始 | 5839 | **+3011ms** |
| 淡出完成 / 菜单可见 | 6072 | +3244ms |

- 加载仅 44ms，按 `max(3s, load)` 显示满 3 秒；淡出起点相对首帧 +3011ms，误差 **+11ms**。
- 最大单帧 83.3ms：菜单实例化的一次性开销，发生在淡出之前的静态呼吸阶段，不落在淡出动画内，淡出本身平滑。

**人为拖慢（临时钩子 `--boot-delay-ms=5000`，该钩子仅用于验证，最终包已移除）**

| 事件 | 绝对时刻 ms | 相对首帧 |
|---|---|---|
| 启动画面首帧绘制 | 1433 | 0 |
| 加载完成 | 1478 | +45ms |
| 模拟延迟结束 / adopt | 6447 | +5014ms |
| 淡出开始 | 6511 | +5078ms |
| 淡出完成 / 菜单可见 | 6745 | +5312ms |

- 加载拖到 5 秒，启动画面继续挂着（约 5.3s），没有在 3 秒硬切；呼吸动画持续运行，无死帧。

**超时兜底（临时钩子 `--boot-delay-ms=20000`，最终包已移除）**

- `BOOTSPLASH_TIMEOUT_PROMPT_MS 15010`：首帧后 15.01s 出现“加载时间较长”提示与「直接进入菜单」按钮，`03_timeout.png` 已留存。

### 8.3 两模式进入

- `--mode=knight`：`LAUNCHER_MODE_LOAD knight`，进入正常。伴随若干 `No loader found …/gen/final_*_ai3d_*.png`——这是导出预设 `exclude_filter` 中既有的 `assets/shared/pieces/*/*.png` 规则导致（文件在工程内），**与本次启动改造无关**，也非脚本错误。
- `--mode=party`：`LAUNCHER_MODE_LOAD party`，淡出完成 7023ms；无 SCRIPT ERROR。
- 两模式在“启动画面 → 模式选择 → 模式”链路上均进入成功。

### 8.4 观感

- `01_first_frame.png`：白底 + 黑墨「归位·劫」居中 + 底部极细进度线，首帧即完整字形（无渐显、无灰字中间态）。
- 运行时量化（1280×720 客户端，排除 4px 边框）：视觉块外框 896×417 px、`h/H = 57.92%`，中心偏移水平 0.0 px / 垂直 -0.5 px，四边留白 192/188/151/148 px（约 15%），与源图的 57.99% / 15.00% 一致（`STRETCH_KEEP_ASPECT_COVERED` 等比缩放，不裁切）。
- 淡出为白→深色菜单 250ms `SINE` 单次过渡，无“白→字→白→菜单”跳变。
- 临时导出包与截图放在工程外临时目录，不进入版本库。

---

## 九、未复制的内容

按「只要最终成品 + 生成源码」的要求，以下测试/对照产物留在原设计目录，未复制：

- 背景验证图：`verify_choice_{suzhou,iceland,leiyu}.png`、`verify_shuimo_*`、`verify_solid_*`
- 联系表：`contact_*.png`
- 浅墨对照：`compare_shuimo_light.png`、`jie_shuimo_choice_icon_light_dilute_*`（降墨量方案，已判定不采用）
- 未入选方向的全部出图（`jie_yinke_*`、`jie_leiweng_*`、`jie_yingwei_*`、`jie_jihe_*`）
- 旧的非定稿 `jie_shuimo_*`（无 `choice` 字样）除 `lockA_dark_2048`（启动图字形来源）外均未复制；设计说明 `清单.md`、`水墨飞白_定稿说明.md` 也未复制

---

## 十、注意

`assets/brand/` 不在导出 `exclude_filter` 中，成品图会随包体进入构建（两张 2048 图标约 2.5 MB，备用启动图约 7 MB）。若需瘦身，可在导出预设中追加排除规则，或只保留实际引用的尺寸。

另：`assets/brand/icon/` 下现有 90 张 PNG，其中 60 张是同系列变体（crack/dry/wet/solid/base 等），由其他任务额外复制，本任务未采用；清单见第十二节，建议整理时统一去留。

---

## 十一、冷/热启动与缓存实测（2026-12-07）

测量方法：导出包实际启动；窗口出现由外部 EnumWindows 按 PID 轮询，首个真实帧取引擎 `Time.get_ticks_msec()`（`await RenderingServer.frame_post_draw`），“字出现”取墙钟（`Time.get_unix_time_from_system()`，从进程启动算）。

冷启动保证：每次运行前调用 `NtSetSystemInformation(SystemMemoryListInformation=80, MemoryPurgeStandbyList=4)` 清空 Windows standby 文件缓存（等价 EmptyStandbyList，返回 0），并删除 `user://shader_cache` 与 `user://vulkan`。热启动 = 连续运行、缓存保留。

### 11.1 10 次分布（ms）

| 场景 | 窗口出现 最小/中位/最大 | 首个真实帧 最小/中位/最大 | 字出现 最小/中位/最大 |
|---|---|---|---|
| 热启动 | 647 / 674.5 / 766 | 1341 / 1359 / 1499 | 1399 / 1422 / 1617 |
| 冷启动 | 741 / 772.5 / 873 | 2071 / 2115 / 2444 | 2215 / 2278 / 2616 |

复核：另一组 10 次热启动字出现中位 1428ms；`user://` 缓存总量从 71MB 降到 4.3MB 后结果不变，说明起作用的是“启动用到的少量缓存”，不是缓存总量。

### 11.2 缓存位置与是否随包

| 缓存 | 位置 | 启动占用 | 是否随包 | 清空后字出现代价 |
|---|---|---|---|---|
| Godot shader_cache | `%APPDATA%\Godot\app_userdata\归位·劫\shader_cache` | 70 文件 / 1.0MB（跑完整局后 280 文件 / 34MB） | 否（user://，pck 内无） | +563ms |
| Godot Vulkan 管线缓存 | 同目录 `vulkan\pipelines.forward_plus.nvidia_geforce_rtx_3060_ti.cache` | 3.26MB（完整局后 38MB） | 否（文件名含 GPU，pck 内无） | +129ms |
| 系统文件缓存 | Windows standby list | — | 否 | +257ms（Godot 缓存热时） |
| NVIDIA 驱动缓存 | `%LOCALAPPDATA%\NVIDIA\DXCache`（9.5GB）、`GLCache`（766MB） | 冷跑写入 1 文件 0.1MB | 否（本机系统目录） | 未能安全单独清空；其余量约 ≤0.3s |

pck 已做二进制检索：`pipelines.forward_plus`、`shader_cache` 均为 -1，确认缓存不随包；导出过滤无需处理缓存。

### 11.3 冷 → 热中位数对比

| 指标 | 冷（清缓存） | 热（缓存落盘） | 省 |
|---|---|---|---|
| 窗口出现 | 772.5 | 674.5 | 98ms |
| 首个真实帧 | 2115 | 1359 | 756ms |
| 字出现 | 2278 | 1422 | 856ms |

### 11.4 让热启动成为常态

- 两级 Godot 缓存默认已开启并落盘（`rendering/rendering_device/pipeline_cache/enable`、`rendering/shader_compiler/shader_cache/enabled`），第二次起自动复用：字出现 2278→1422ms（-856ms）。单项消融：shader 缓存 +563ms、pipeline 缓存 +129ms、系统文件缓存 +257ms；各项为单独测量，叠加时存在交互，不能直接相加。
- 随包发布缓存不可行：管线缓存文件名含 GPU（`...nvidia_geforce_rtx_3060_ti.cache`），跨 GPU/驱动无效，且必须在引擎启动前写入 user://（需外壳启动器代劳）。仅对同型号 GPU 预热时，理论上可再省约 744ms（冷→热的 Godot 缓存部分），不建议作为通用方案。
- 首次运行仍慢是驱动层缓存的必然：驱动缓存只能本机生成，第二次起才快。缓解办法是外壳启动器：原生窗口先画「归位·劫」，Godot 首帧就绪后交接/淡出；可覆盖实测的“窗口→首帧”空白（热 734ms、冷 1509ms）。本次未实现外壳启动器。
- 调试参数：`--boot-delay-ms` 启动延迟钩子已从代码移除（仅上一轮“人为拖慢”验证使用）。`project.godot`、`export_presets.cfg` 均不引用任何启动调试参数；`--boot-shot=` 截图钩子保留但只在显式传参时生效，默认包不触发。

---

## 十二、logo 目录入库清单（全量）

目录：`G:\AI\app逆向\KnightChessGodot\design-demos\logo\`（含 `src/` 子目录）。共 182 张 PNG。状态统计：已入库 18、已入库（额外副本） 60、待定 1、未采用 103。

「已入库」= 复制进 `assets/brand/` 的本任务采用项，同名同图、无第二套命名；「已入库（额外副本）」= 同系列变体被其他任务额外复制到 `assets/brand/icon/`，本任务未采用；「未采用」= 留在设计目录、不参与工程；「待定」= 同笔意备选，未决定。平台派生图标（`icon_*.png`、`android_*.png`）由 2048 源生成，不在源目录，见 3.2。

| 文件名 | 相对路径 | 尺寸 | 大小 | SHA-256 | 底色 | 类型 | 笔意 | 变体 | 状态 | 建议用途 |
|---|---|---|---|---|---|---|---|---|---|---|
| `compare_shuimo_light.png` | `compare_shuimo_light.png` | 1580×900 | 535.2 KB | `33398a8acf530d90bb654d47d7f6d3d7966f2ab5da0dfa3106daf559201f4370` | 深底 | 对照图 | 水墨飞白 | light | 未采用 | 仅对照，不用于发布 |
| `contact_icons.png` | `contact_icons.png` | 1968×2704 | 915.1 KB | `b7766e78f6b94a9e6765e3c383db68b82e1bea2e0d744a9bdfec4fafdf0897c5` | 浅底 | 联系表 | - | - | 未采用 | 仅选型，不用于发布 |
| `contact_lockups.png` | `contact_lockups.png` | 2914×3204 | 775.8 KB | `be3c8c2ebfbc3bff7737939ad65c708c29dc7ead660d543353411d835c536714` | 浅底 | 联系表 | - | - | 未采用 | 仅选型，不用于发布 |
| `contact_overview.png` | `contact_overview.png` | 2538×1904 | 1248.8 KB | `ecbc9ffe4854e3e7b1cb9470cbd63406d6b412dc028f5d5d23b3553c0bcbe2ff` | 浅底 | 联系表 | - | - | 未采用 | 仅选型，不用于发布 |
| `contact_shuimo_choice.png` | `contact_shuimo_choice.png` | 2850×740 | 599.1 KB | `170d6d86dfeb3d02c05169e87e3fcd1d0caf5ac87fce978f28611913116f34e5` | 浅底 | 联系表 | 水墨飞白（定稿·choice） | - | 未采用 | 仅选型，不用于发布 |
| `contact_shuimo_solid.png` | `contact_shuimo_solid.png` | 2876×760 | 405.6 KB | `2074ff2df31d3f5f512be6ecac0bc0e9383771a3d929223c7606b377db66197f` | 浅底 | 联系表 | 水墨飞白 | - | 未采用 | 仅选型，不用于发布 |
| `jie_jihe_banner_darkbg_16x9.png` | `jie_jihe_banner_darkbg_16x9.png` | 2560×1440 | 3375.1 KB | `eac7509a302ca6ea4b8a9a75e0d3d232bc5a2a2d5c4e9bf08fd37adb6706ae2e` | 深底 | 启动图 | 极简几何 | darkbg | 未采用 | 启动图备选 |
| `jie_jihe_banner_lightbg_16x9.png` | `jie_jihe_banner_lightbg_16x9.png` | 2560×1440 | 2782.9 KB | `73a8985476a65bf5636bec9b1694c01f4d31b87f0b785d5c44f1527b57c22db6` | 浅底 | 启动图 | 极简几何 | lightbg | 未采用 | 启动图备选 |
| `jie_jihe_icon_dark_1024.png` | `jie_jihe_icon_dark_1024.png` | 1024×1024 | 13.1 KB | `a0e9d81efca71159f887b9bd6b2c1e7647fa5bb22472e767b8fd3fa9cf6a46a8` | 透明底 | 单字 | 极简几何 | dark | 未采用 | 图标备选 |
| `jie_jihe_icon_dark_2048.png` | `jie_jihe_icon_dark_2048.png` | 2048×2048 | 37.7 KB | `0999a3f42f437cdd1b641f466f4ae460b7b8bd2585c0334accf72e381bed8fe4` | 透明底 | 单字 | 极简几何 | dark | 未采用 | 图标备选 |
| `jie_jihe_icon_light_1024.png` | `jie_jihe_icon_light_1024.png` | 1024×1024 | 14.7 KB | `7a433e65ce1114fb7cee5b7824f0f3f33004a9d2faed6a7b4a776c25be056c87` | 透明底 | 单字 | 极简几何 | light | 未采用 | 图标备选 |
| `jie_jihe_icon_light_2048.png` | `jie_jihe_icon_light_2048.png` | 2048×2048 | 39.4 KB | `4e35f1b7704459af57e74b8a766ef9524543d57c8f063655df835ea8a85ea6c8` | 透明底 | 单字 | 极简几何 | light | 未采用 | 图标备选 |
| `jie_jihe_icon_mono_1024.png` | `jie_jihe_icon_mono_1024.png` | 1024×1024 | 12.7 KB | `d4a9f2f19fe53ef86edbe1f2436ebca48a4cd894618081283f573515cc1d4f2e` | 透明底 | 单字 | 极简几何 | mono | 未采用 | 压印 / 水印备选 |
| `jie_jihe_icon_mono_2048.png` | `jie_jihe_icon_mono_2048.png` | 2048×2048 | 37.2 KB | `e0fef60d9f59f6ee19905b4375cb97a6c73ba186cfab3b5a4f86f7dbde7d3109` | 透明底 | 单字 | 极简几何 | mono | 未采用 | 压印 / 水印备选 |
| `jie_jihe_lockA_dark_1024.png` | `jie_jihe_lockA_dark_1024.png` | 1024×1024 | 12.3 KB | `1f19b2754da32960e5928eda9933be410dc50357ce6bff9a05583f2089ec222e` | 透明底 | - | 极简几何 | dark | 未采用 | 图标备选 |
| `jie_jihe_lockA_dark_2048.png` | `jie_jihe_lockA_dark_2048.png` | 2048×2048 | 33.0 KB | `5f0c1b7177e24752e0035b37479cd6eca7c8bc0363883769413edaf2c9d69e1b` | 透明底 | - | 极简几何 | dark | 未采用 | 图标备选 |
| `jie_jihe_lockA_light_1024.png` | `jie_jihe_lockA_light_1024.png` | 1024×1024 | 14.6 KB | `6758de621d75fc85c843b4c2ab0325ac23fb1df09f32b29c184b9ac7220adb4f` | 透明底 | - | 极简几何 | light | 未采用 | 图标备选 |
| `jie_jihe_lockA_light_2048.png` | `jie_jihe_lockA_light_2048.png` | 2048×2048 | 36.0 KB | `4116d72c677b5f68efdf3d630bde945289c65b51431091bef8e723da65d348eb` | 透明底 | - | 极简几何 | light | 未采用 | 图标备选 |
| `jie_jihe_lockA_mono_1024.png` | `jie_jihe_lockA_mono_1024.png` | 1024×1024 | 11.5 KB | `74f1c60fd10ebe94dc0c5684a1a4fece90b20d98468be01d4224110ff689f037` | 透明底 | - | 极简几何 | mono | 未采用 | 压印 / 水印备选 |
| `jie_jihe_lockA_mono_2048.png` | `jie_jihe_lockA_mono_2048.png` | 2048×2048 | 32.2 KB | `5d8ccb6cf22ba2b9ad9a5fd51263e00532fd017b01ac119c3028168ed49c0cfd` | 透明底 | - | 极简几何 | mono | 未采用 | 压印 / 水印备选 |
| `jie_jihe_lockB_dark_1024.png` | `jie_jihe_lockB_dark_1024.png` | 1024×1024 | 12.4 KB | `d484e8bda2b36065f9e53218bc1f9ad950e9ee16649129709604a8f968148b72` | 透明底 | - | 极简几何 | dark | 未采用 | 图标备选 |
| `jie_jihe_lockB_dark_2048.png` | `jie_jihe_lockB_dark_2048.png` | 2048×2048 | 33.5 KB | `3af508d9c0c57bb456bfd1aa0a80a1671662d8b096b642fb67f8b821f325eea2` | 透明底 | - | 极简几何 | dark | 未采用 | 图标备选 |
| `jie_jihe_lockB_light_1024.png` | `jie_jihe_lockB_light_1024.png` | 1024×1024 | 14.6 KB | `9d895d3e8f1a3348ff31ed95a8f4ecbfdb3027200881f39d7aba0a3cdf0f3d78` | 透明底 | - | 极简几何 | light | 未采用 | 图标备选 |
| `jie_jihe_lockB_light_2048.png` | `jie_jihe_lockB_light_2048.png` | 2048×2048 | 36.1 KB | `ed8651bdb4c748d813ae2b83c4c2e103d56b6d368c76fa150819cc4b82194ad9` | 透明底 | - | 极简几何 | light | 未采用 | 图标备选 |
| `jie_jihe_lockC_dark_1024.png` | `jie_jihe_lockC_dark_1024.png` | 1024×1024 | 12.9 KB | `8be925cc60e40a10e3887244076901527dbbb057f5b3aa24621e1bdc178a99da` | 透明底 | - | 极简几何 | dark | 未采用 | 图标备选 |
| `jie_jihe_lockC_dark_2048.png` | `jie_jihe_lockC_dark_2048.png` | 2048×2048 | 34.5 KB | `c3a1b5a8aa02d5889e1d5e587fc10c64c16303686679044be9a16632a5c1f903` | 透明底 | - | 极简几何 | dark | 未采用 | 图标备选 |
| `jie_jihe_lockC_light_1024.png` | `jie_jihe_lockC_light_1024.png` | 1024×1024 | 15.4 KB | `1bdbf36cfb116e9d6c57e5774ea195b9cb936d62528720face58589c717b94b2` | 透明底 | - | 极简几何 | light | 未采用 | 图标备选 |
| `jie_jihe_lockC_light_2048.png` | `jie_jihe_lockC_light_2048.png` | 2048×2048 | 37.3 KB | `126108869f8a200eaecdf2a9304bf29ee8ffeacdb0836da476cef593c19a6d7f` | 透明底 | - | 极简几何 | light | 未采用 | 图标备选 |
| `jie_leiweng_banner_darkbg_16x9.png` | `jie_leiweng_banner_darkbg_16x9.png` | 2560×1440 | 3946.3 KB | `428e4ff9baa376c5c099d82a029682dc69b13247c351684ecde7ecd4f8d7e58d` | 深底 | 启动图 | 雷纹金属 | darkbg | 未采用 | 启动图备选 |
| `jie_leiweng_banner_lightbg_16x9.png` | `jie_leiweng_banner_lightbg_16x9.png` | 2560×1440 | 3855.2 KB | `f8d23d282b307a6d9da14b527a52818eecd1cb85d08242b8f8c4842684422213` | 浅底 | 启动图 | 雷纹金属 | lightbg | 未采用 | 启动图备选 |
| `jie_leiweng_icon_dark_1024.png` | `jie_leiweng_icon_dark_1024.png` | 1024×1024 | 607.0 KB | `5bbe06ceaa2e05ef052cb53518c49cab46c6986d18afd8e724bbfc7311b8f6cb` | 透明底 | 单字 | 雷纹金属 | dark | 未采用 | 图标备选 |
| `jie_leiweng_icon_dark_2048.png` | `jie_leiweng_icon_dark_2048.png` | 2048×2048 | 2024.6 KB | `8cd4ecee306927fd72d31f7c33126b5c91a9b3b6642bc1ece9aaa3449149607d` | 透明底 | 单字 | 雷纹金属 | dark | 未采用 | 图标备选 |
| `jie_leiweng_icon_light_1024.png` | `jie_leiweng_icon_light_1024.png` | 1024×1024 | 585.3 KB | `65535f4a64c0f8c07a47d6ebd8a5b5d711b408d4f0fb8cbeb5c805b7788065d1` | 透明底 | 单字 | 雷纹金属 | light | 未采用 | 图标备选 |
| `jie_leiweng_icon_light_2048.png` | `jie_leiweng_icon_light_2048.png` | 2048×2048 | 1923.2 KB | `e7bb7142699867a058538f4319416862819b0d6b1b82f91dec4f038cb2bca2f4` | 透明底 | 单字 | 雷纹金属 | light | 未采用 | 图标备选 |
| `jie_leiweng_icon_mono_1024.png` | `jie_leiweng_icon_mono_1024.png` | 1024×1024 | 118.7 KB | `ae81e9dce725cec84674ad0e38129fb1c32c642da5a3f4a86e300a4adfaaa6f9` | 透明底 | 单字 | 雷纹金属 | mono | 未采用 | 压印 / 水印备选 |
| `jie_leiweng_icon_mono_2048.png` | `jie_leiweng_icon_mono_2048.png` | 2048×2048 | 311.8 KB | `43c99ee66e22be49b52e003a9662b141a16e6c9e6ec22bbbadb3f7d2958b1f65` | 透明底 | 单字 | 雷纹金属 | mono | 未采用 | 压印 / 水印备选 |
| `jie_leiweng_lockA_dark_1024.png` | `jie_leiweng_lockA_dark_1024.png` | 1024×1024 | 240.8 KB | `18ce609fd60eb6cde4cda9664a369bf5cba4e61dd12638246282fe47c1022eb8` | 透明底 | - | 雷纹金属 | dark | 未采用 | 图标备选 |
| `jie_leiweng_lockA_dark_2048.png` | `jie_leiweng_lockA_dark_2048.png` | 2048×2048 | 821.0 KB | `b521a44b53fde6f4a4d65c12c7650a5d31406d47e2bc40f11b58af2b7143a23b` | 透明底 | - | 雷纹金属 | dark | 未采用 | 图标备选 |
| `jie_leiweng_lockA_light_1024.png` | `jie_leiweng_lockA_light_1024.png` | 1024×1024 | 240.7 KB | `df6f0bd6117608254046f2db7e5750c5939dc6e51fa3d8ceb9382071db3b79b9` | 透明底 | - | 雷纹金属 | light | 未采用 | 图标备选 |
| `jie_leiweng_lockA_light_2048.png` | `jie_leiweng_lockA_light_2048.png` | 2048×2048 | 805.9 KB | `862336c1e1b098c3f505073271a056c5138b8301035f2b0a7030d035fcee988b` | 透明底 | - | 雷纹金属 | light | 未采用 | 图标备选 |
| `jie_leiweng_lockA_mono_1024.png` | `jie_leiweng_lockA_mono_1024.png` | 1024×1024 | 69.8 KB | `a577e71ef7283df5cc43391fb2b7b0d4082b9f1ad58b3c8ba4ffc5339b76b411` | 透明底 | - | 雷纹金属 | mono | 未采用 | 压印 / 水印备选 |
| `jie_leiweng_lockA_mono_2048.png` | `jie_leiweng_lockA_mono_2048.png` | 2048×2048 | 187.9 KB | `1500e90fb1a3d9e9fc40407298c5f17fff113d853d1f9d9801e0ae31305a55fd` | 透明底 | - | 雷纹金属 | mono | 未采用 | 压印 / 水印备选 |
| `jie_leiweng_lockB_dark_1024.png` | `jie_leiweng_lockB_dark_1024.png` | 1024×1024 | 240.8 KB | `f5a80b739b5151ae9df8fd554885d7bdb11c8b87b67ed27ec7f2b120db50e90e` | 透明底 | - | 雷纹金属 | dark | 未采用 | 图标备选 |
| `jie_leiweng_lockB_dark_2048.png` | `jie_leiweng_lockB_dark_2048.png` | 2048×2048 | 821.1 KB | `ce8011a9c25e290446b457278e9a61ae103b4698c85f0b98ea8ce1d2b601bdbe` | 透明底 | - | 雷纹金属 | dark | 未采用 | 图标备选 |
| `jie_leiweng_lockB_light_1024.png` | `jie_leiweng_lockB_light_1024.png` | 1024×1024 | 240.5 KB | `09637ccbfb45b7f13b42e79ac2e511b695678159a2508dabb65e5931d6244f22` | 透明底 | - | 雷纹金属 | light | 未采用 | 图标备选 |
| `jie_leiweng_lockB_light_2048.png` | `jie_leiweng_lockB_light_2048.png` | 2048×2048 | 806.0 KB | `f5cc2a7aed70f6e97b55ec5612479690a724d61bf8f0c28f5a377235eb1e0f5f` | 透明底 | - | 雷纹金属 | light | 未采用 | 图标备选 |
| `jie_leiweng_lockC_dark_1024.png` | `jie_leiweng_lockC_dark_1024.png` | 1024×1024 | 392.6 KB | `9900aa1bb6a0b7b68bf2fe8cc11a3563f813fadea8197f1b34d4a4bba3bbb0ab` | 透明底 | - | 雷纹金属 | dark | 未采用 | 图标备选 |
| `jie_leiweng_lockC_dark_2048.png` | `jie_leiweng_lockC_dark_2048.png` | 2048×2048 | 1297.7 KB | `7543087aa2e0ef7ed30cb4e9ed3bb03f2e2efacbd4b47d4838c6f718747d4177` | 透明底 | - | 雷纹金属 | dark | 未采用 | 图标备选 |
| `jie_leiweng_lockC_light_1024.png` | `jie_leiweng_lockC_light_1024.png` | 1024×1024 | 383.9 KB | `95e1ef71cfaa2dd4a65e89a877d90d0e63a32f08e5c3b5e9d681f7bffdb3b588` | 透明底 | - | 雷纹金属 | light | 未采用 | 图标备选 |
| `jie_leiweng_lockC_light_2048.png` | `jie_leiweng_lockC_light_2048.png` | 2048×2048 | 1249.7 KB | `251cc4100726555c1b5cb13c05340e992344e5c9474cd4c739b4b0cbdb20f5db` | 透明底 | - | 雷纹金属 | light | 未采用 | 图标备选 |
| `jie_shuimo_banner_darkbg_16x9.png` | `jie_shuimo_banner_darkbg_16x9.png` | 2560×1440 | 3441.3 KB | `e10926bba879a5a728dfbf8c0042a397f0b4c3683973cc4fe45d81878f1f7a60` | 深底 | 启动图 | 水墨飞白 | darkbg | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_banner_lightbg_16x9.png` | `jie_shuimo_banner_lightbg_16x9.png` | 2560×1440 | 3568.8 KB | `cbf189f1a84309f0291fc22ebf42886d101e3c4d6f3ac5f68e6d00e72ee887a7` | 浅底 | 启动图 | 水墨飞白 | lightbg | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_choice_banner_darkbg_16x9.png` | `jie_shuimo_choice_banner_darkbg_16x9.png` | 2560×1440 | 3484.6 KB | `f094cf09738caafd8beb8a96af80e23c7c901a5b025c130485230760848571b2` | 深底 | 启动图 | 水墨飞白（定稿·choice） | darkbg | 已入库 | 启动图备选 / 商店图 |
| `jie_shuimo_choice_banner_lightbg_16x9.png` | `jie_shuimo_choice_banner_lightbg_16x9.png` | 2560×1440 | 3558.9 KB | `8c847ff14fe9cf79dadf017ca40e7f6f6144dd781a1cd35942cc7358c3cc51b8` | 浅底 | 启动图 | 水墨飞白（定稿·choice） | lightbg | 已入库 | 启动图备选 / 商店图 |
| `jie_shuimo_choice_icon_dark_1024.png` | `jie_shuimo_choice_icon_dark_1024.png` | 1024×1024 | 319.3 KB | `bf3440c5a9aaa0fc47aa1ce8ab48e1e096647beae10a0e45b26d998ba1383cb1` | 透明底 | 单字 | 水墨飞白（定稿·choice） | dark | 已入库 | 图标（浅色底） |
| `jie_shuimo_choice_icon_dark_2048.png` | `jie_shuimo_choice_icon_dark_2048.png` | 2048×2048 | 1068.4 KB | `2a5ce5261de65d3611719b9f65626e000902e174775c9327082913b065ea369f` | 透明底 | 单字 | 水墨飞白（定稿·choice） | dark | 已入库 | 工程图标（config/icon 与 Windows 导出） |
| `jie_shuimo_choice_icon_dark_256.png` | `jie_shuimo_choice_icon_dark_256.png` | 256×256 | 25.9 KB | `fef1f108376f83166e5e6f3348ecb8026fcdba2491fc4ffd690ab5e4fec4b601` | 透明底 | 单字 | 水墨飞白（定稿·choice） | dark | 已入库 | 图标（浅色底） |
| `jie_shuimo_choice_icon_dark_512.png` | `jie_shuimo_choice_icon_dark_512.png` | 512×512 | 88.5 KB | `2a184e8612e093ce0bf1d83192df31a8b2cfc67d0e519aa0a31633b90e4e51ca` | 透明底 | 单字 | 水墨飞白（定稿·choice） | dark | 已入库 | 图标（浅色底） |
| `jie_shuimo_choice_icon_light_1024.png` | `jie_shuimo_choice_icon_light_1024.png` | 1024×1024 | 457.6 KB | `77232a3c3cb03f0f554f251b196881ed3597b7679668f9418534dc97c999c126` | 透明底 | 单字 | 水墨飞白（定稿·choice） | light | 已入库 | 深色底素材 |
| `jie_shuimo_choice_icon_light_2048.png` | `jie_shuimo_choice_icon_light_2048.png` | 2048×2048 | 1571.6 KB | `8d00bf652692dfbfa6b00ca277a14b219b4bc0e7c4b61e7693cdddf351633b84` | 透明底 | 单字 | 水墨飞白（定稿·choice） | light | 已入库 | 深色底素材 |
| `jie_shuimo_choice_icon_light_dilute_1024.png` | `jie_shuimo_choice_icon_light_dilute_1024.png` | 1024×1024 | 289.3 KB | `5eb07af7d5073a690b6b1e2f65409840cba86797b866596c415a6421ed973163` | 透明底 | 单字 | 水墨飞白（定稿·choice） | light | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_choice_icon_light_dilute_2048.png` | `jie_shuimo_choice_icon_light_dilute_2048.png` | 2048×2048 | 955.8 KB | `19cfbe3d171c1c57fb7dd9403df4da24b1925d6c8c5594733799890889c87932` | 透明底 | 单字 | 水墨飞白（定稿·choice） | light | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_choice_icon_mono_1024.png` | `jie_shuimo_choice_icon_mono_1024.png` | 1024×1024 | 389.2 KB | `17fcc1ae2d325ea62a5b2002715247cb8109870d470d8ff5a8b0413d56670a4f` | 透明底 | 单字 | 水墨飞白（定稿·choice） | mono | 已入库 | 单色图标 / 压印 / 水印 |
| `jie_shuimo_choice_icon_mono_2048.png` | `jie_shuimo_choice_icon_mono_2048.png` | 2048×2048 | 1384.7 KB | `b466df2f19d5acfc4ab13f057787be23a503b4071a8a8331985c98198c5996b0` | 透明底 | 单字 | 水墨飞白（定稿·choice） | mono | 已入库 | 单色图标 / 压印 / 水印 |
| `jie_shuimo_choice_lockup_dark_1024.png` | `jie_shuimo_choice_lockup_dark_1024.png` | 1024×1024 | 137.3 KB | `a9a42ffd61e2ac8863fd72bf6a93d4fda183219d2c78346012d1236b592cb3e8` | 透明底 | 组合 | 水墨飞白（定稿·choice） | dark | 已入库 | 主菜单标题、章节封面 |
| `jie_shuimo_choice_lockup_dark_2048.png` | `jie_shuimo_choice_lockup_dark_2048.png` | 2048×2048 | 461.0 KB | `6a62a719baea4e15f97585a6f5df69a3be61aa1850471ebf55d3256d1fb9440c` | 透明底 | 组合 | 水墨飞白（定稿·choice） | dark | 已入库 | 主菜单标题、章节封面 |
| `jie_shuimo_choice_lockup_light_1024.png` | `jie_shuimo_choice_lockup_light_1024.png` | 1024×1024 | 192.2 KB | `50974f7e9e9c1fa7775ad0e26087211718b0cecb9fafe4d2c8bfc13c13abfe51` | 透明底 | 组合 | 水墨飞白（定稿·choice） | light | 已入库 | 主菜单标题、章节封面 |
| `jie_shuimo_choice_lockup_light_2048.png` | `jie_shuimo_choice_lockup_light_2048.png` | 2048×2048 | 647.5 KB | `c8cfa8f05563e3af7a94cfe435db917893cf78307848adc1d8b8787687395d10` | 透明底 | 组合 | 水墨飞白（定稿·choice） | light | 已入库 | 主菜单标题、章节封面 |
| `jie_shuimo_choice_mono_256.png` | `jie_shuimo_choice_mono_256.png` | 256×256 | 29.3 KB | `80f6246f4e3a32515fa7c6498af493a1650b78e80aad2ba5228b6d14f7884978` | 透明底 | - | 水墨飞白（定稿·choice） | mono | 已入库 | 单色图标 / 压印 / 水印 |
| `jie_shuimo_choice_mono_256_simplified.png` | `jie_shuimo_choice_mono_256_simplified.png` | 256×256 | 56.1 KB | `08b1429a10fd1ae7c69de1adb3362dec4bf9e269577c48fa4fbae0b93c056ef2` | 透明底 | - | 水墨飞白（定稿·choice） | mono | 已入库 | 单色图标 / 压印 / 水印 |
| `jie_shuimo_choice_mono_512.png` | `jie_shuimo_choice_mono_512.png` | 512×512 | 104.5 KB | `8420b2b501b5283236e9f286b629772d5bfc16c88cac54b6aceaefa445663660` | 透明底 | - | 水墨飞白（定稿·choice） | mono | 已入库 | 单色图标 / 压印 / 水印 |
| `jie_shuimo_crack_icon_dark_1024.png` | `jie_shuimo_crack_icon_dark_1024.png` | 1024×1024 | 316.4 KB | `8f629546ac8d313f35590aaad571b76483136957ee528a08b50820442c301a1e` | 透明底 | 单字 | 水墨飞白 | dark | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_crack_icon_dark_2048.png` | `jie_shuimo_crack_icon_dark_2048.png` | 2048×2048 | 1038.2 KB | `773f54514484598a2e60e45794be405da90b0a4c257ef7a634ab6156c55b5389` | 透明底 | 单字 | 水墨飞白 | dark | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_crack_icon_light_1024.png` | `jie_shuimo_crack_icon_light_1024.png` | 1024×1024 | 480.3 KB | `ad5613fe6d7a7007ce05d4255f1f993e54151183d4519239d7d59e5da0f7f043` | 透明底 | 单字 | 水墨飞白 | light | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_crack_icon_light_2048.png` | `jie_shuimo_crack_icon_light_2048.png` | 2048×2048 | 1618.6 KB | `23cc76665cca79fa9911b8758f3ed5fbd66431b1c11e031f12d2533d31fb4162` | 透明底 | 单字 | 水墨飞白 | light | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_crack_icon_mono_1024.png` | `jie_shuimo_crack_icon_mono_1024.png` | 1024×1024 | 336.7 KB | `744f453d8413b5323373b72c95f067146b301beaeebf6034cd36a2f64f091044` | 透明底 | 单字 | 水墨飞白 | mono | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_crack_icon_mono_2048.png` | `jie_shuimo_crack_icon_mono_2048.png` | 2048×2048 | 894.2 KB | `fb86145398e6a46408ea4d005b3fe534fc9b8a74e0bd0ce8ff61c3023a579533` | 透明底 | 单字 | 水墨飞白 | mono | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_dry_icon_dark_1024.png` | `jie_shuimo_dry_icon_dark_1024.png` | 1024×1024 | 327.1 KB | `7a905f9e6c372be381cf0d69a0674afccc284481b0b73fb113d5442289f88254` | 透明底 | 单字 | 水墨飞白 | dark | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_dry_icon_dark_2048.png` | `jie_shuimo_dry_icon_dark_2048.png` | 2048×2048 | 1082.3 KB | `cd3e515e652b2d723e8df2ef2f3465d80b8b9247b82d8b0cf045272a06a27ade` | 透明底 | 单字 | 水墨飞白 | dark | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_dry_icon_light_1024.png` | `jie_shuimo_dry_icon_light_1024.png` | 1024×1024 | 472.0 KB | `93b97ddb4fd39e26061309b988d8c6069dd88b5da874a13c3d394c73ef84eecd` | 透明底 | 单字 | 水墨飞白 | light | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_dry_icon_light_2048.png` | `jie_shuimo_dry_icon_light_2048.png` | 2048×2048 | 1604.0 KB | `091831343f1e9ad21ad5a775803329710c6364efdb77085461949dd5ac3e33b9` | 透明底 | 单字 | 水墨飞白 | light | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_dry_icon_mono_1024.png` | `jie_shuimo_dry_icon_mono_1024.png` | 1024×1024 | 341.2 KB | `c8b52ea3d2c218c96f5440cea391c42925ab6f899f7737275aafe9bb6d9c6709` | 透明底 | 单字 | 水墨飞白 | mono | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_dry_icon_mono_2048.png` | `jie_shuimo_dry_icon_mono_2048.png` | 2048×2048 | 981.5 KB | `0b6bb71869562df67c01906ce2861202ebd75f0c12cf449de94acb367d1844ee` | 透明底 | 单字 | 水墨飞白 | mono | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_icon_dark_1024.png` | `jie_shuimo_icon_dark_1024.png` | 1024×1024 | 109.9 KB | `1799f6b5aedc48b28b9e343f7f77fbb2ec013ef49a58670f41a03643ca8e3d1a` | 透明底 | 单字 | 水墨飞白 | dark | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_icon_dark_2048.png` | `jie_shuimo_icon_dark_2048.png` | 2048×2048 | 274.6 KB | `dbe50f8f912dbf95899b1e20ffb02bc1825530d87dd0e98345dffb98fb4da110` | 透明底 | 单字 | 水墨飞白 | dark | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_icon_light_1024.png` | `jie_shuimo_icon_light_1024.png` | 1024×1024 | 263.2 KB | `85e9644f83ea85747d2d02de8e3f371bc24180fc0260a932f03decf4877a8f6e` | 透明底 | 单字 | 水墨飞白 | light | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_icon_light_2048.png` | `jie_shuimo_icon_light_2048.png` | 2048×2048 | 757.4 KB | `9779fe0d31033f475ccd5c5f987398b0c8998e95519759d67d34dbeac7021994` | 透明底 | 单字 | 水墨飞白 | light | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_icon_mono_1024.png` | `jie_shuimo_icon_mono_1024.png` | 1024×1024 | 40.1 KB | `088b4324effcecbb07bbd4bae69b18f80678dfb54042d993abac66662f09b8e1` | 透明底 | 单字 | 水墨飞白 | mono | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_icon_mono_2048.png` | `jie_shuimo_icon_mono_2048.png` | 2048×2048 | 93.4 KB | `4cb37f85ce25e6f3915abd83f62b9d709d538620f89fda4c8743f5daa58c62d6` | 透明底 | 单字 | 水墨飞白 | mono | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_lockA_dark_1024.png` | `jie_shuimo_lockA_dark_1024.png` | 1024×1024 | 69.1 KB | `6dd75205333391cf690f17eabac2b2d5b7c4593cc81df09037a74f4e188e2e73` | 透明底 | - | 水墨飞白 | dark | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_lockA_dark_2048.png` | `jie_shuimo_lockA_dark_2048.png` | 2048×2048 | 167.6 KB | `451e42bdf354b4d954f8ffc424bd33204c6ed9466d71c2e89a8d61350ed16f39` | 透明底 | - | 水墨飞白 | dark | 已入库 | 启动图字形来源（已生成白底启动图） |
| `jie_shuimo_lockA_light_1024.png` | `jie_shuimo_lockA_light_1024.png` | 1024×1024 | 128.0 KB | `959a61d743534c1b69883f511193d3dcb1d17f67e43d6a2673c961c66b773de2` | 透明底 | - | 水墨飞白 | light | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_lockA_light_2048.png` | `jie_shuimo_lockA_light_2048.png` | 2048×2048 | 355.6 KB | `8bb36765317b3eb09d917b0a446d2fc7835fbdaa226f2f472700544817031e83` | 透明底 | - | 水墨飞白 | light | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_lockA_mono_1024.png` | `jie_shuimo_lockA_mono_1024.png` | 1024×1024 | 31.6 KB | `bcc598753bda090209774b0cf89f38197d71acaaa1466251748cae39421a1521` | 透明底 | - | 水墨飞白 | mono | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_lockA_mono_2048.png` | `jie_shuimo_lockA_mono_2048.png` | 2048×2048 | 71.3 KB | `b4154bca208c61124465dbda67e5ad2afb078e722c2a59f6894592e3e59c196f` | 透明底 | - | 水墨飞白 | mono | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_lockB_dark_1024.png` | `jie_shuimo_lockB_dark_1024.png` | 1024×1024 | 69.1 KB | `03c5f142ccc20c01666f8e756cbc3c779dcdeb127bc55b4792071a706854c0c8` | 透明底 | - | 水墨飞白 | dark | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_lockB_dark_2048.png` | `jie_shuimo_lockB_dark_2048.png` | 2048×2048 | 168.1 KB | `8e17432dc6237bcc926cf4895560cd0e8979695384a9f3051ff3034b36e21b6a` | 透明底 | - | 水墨飞白 | dark | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_lockB_light_1024.png` | `jie_shuimo_lockB_light_1024.png` | 1024×1024 | 128.1 KB | `849179959e97e92403a0be9e89ce759dd5f6b9a1fabaaebc3185bef50e401f1a` | 透明底 | - | 水墨飞白 | light | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_lockB_light_2048.png` | `jie_shuimo_lockB_light_2048.png` | 2048×2048 | 356.5 KB | `18e41ee64ec817555e238a106f333d250597ab3565d5dca227e61e774daa95d4` | 透明底 | - | 水墨飞白 | light | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_lockC_dark_1024.png` | `jie_shuimo_lockC_dark_1024.png` | 1024×1024 | 101.7 KB | `264c50fa71b33789c06ee391e7857ae92475f8cc16e39d24c1650958268333d9` | 透明底 | - | 水墨飞白 | dark | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_lockC_dark_2048.png` | `jie_shuimo_lockC_dark_2048.png` | 2048×2048 | 244.7 KB | `63737bfdb230ed43e3c85416f9bfbbe826918c50377a0c6d76d941d7e002b032` | 透明底 | - | 水墨飞白 | dark | 待定 | 同笔意备选组合 |
| `jie_shuimo_lockC_light_1024.png` | `jie_shuimo_lockC_light_1024.png` | 1024×1024 | 217.2 KB | `c59ce254ca857392867c1326ce4ab65360d0da337f0de01654dbb008dc169199` | 透明底 | - | 水墨飞白 | light | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_lockC_light_2048.png` | `jie_shuimo_lockC_light_2048.png` | 2048×2048 | 600.6 KB | `6a2af7d55a215061b4bfcccb56cbebb14d6d1d10a7d1cd3a0a3a5e03b2368ad7` | 透明底 | - | 水墨飞白 | light | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_lockup_dark_1024.png` | `jie_shuimo_lockup_dark_1024.png` | 1024×1024 | 133.9 KB | `bbe2415449f76cbf6a0cb05180c18fb28c5e642a675ef2c0525e9c1d7aa473a7` | 透明底 | 组合 | 水墨飞白 | dark | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_lockup_dark_2048.png` | `jie_shuimo_lockup_dark_2048.png` | 2048×2048 | 438.6 KB | `93aee45cb86e0442da3266f5badaf04ecd94385d7b70d7fcac2196b985e0948f` | 透明底 | 组合 | 水墨飞白 | dark | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_lockup_light_1024.png` | `jie_shuimo_lockup_light_1024.png` | 1024×1024 | 190.2 KB | `781e4fc23b4a924fa4a04b8f8ad1d9615d5d4feaee212b349546b1b68eeb19cf` | 透明底 | 组合 | 水墨飞白 | light | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_lockup_light_2048.png` | `jie_shuimo_lockup_light_2048.png` | 2048×2048 | 627.4 KB | `23b0412dd36d5dfd50a62509bbe685b854779d00e78d7a1163b8f88e403be461` | 透明底 | 组合 | 水墨飞白 | light | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_lockup_mono_1024.png` | `jie_shuimo_lockup_mono_1024.png` | 1024×1024 | 133.9 KB | `f47a82f06824296606180c381428aa94172e1b0549efa0bc6d899f1d411bb08b` | 透明底 | 组合 | 水墨飞白 | mono | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_lockup_mono_2048.png` | `jie_shuimo_lockup_mono_2048.png` | 2048×2048 | 390.5 KB | `64333ab87212aca1974ae9b7b861ed426922ce5a91b4293659571711e7c754f1` | 透明底 | 组合 | 水墨飞白 | mono | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_solid_banner_darkbg_16x9.png` | `jie_shuimo_solid_banner_darkbg_16x9.png` | 2560×1440 | 3195.1 KB | `f63f26949ebb2e1535b09497c2f1d8baa30ea59a7c5e6ed51002ff02e5e182aa` | 深底 | 启动图 | 水墨飞白 | darkbg | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_solid_banner_lightbg_16x9.png` | `jie_shuimo_solid_banner_lightbg_16x9.png` | 2560×1440 | 3298.5 KB | `d30ecc4cd9b01a74c331750a1f5721e9be34c37a7caf1f04cd06a5df94451414` | 浅底 | 启动图 | 水墨飞白 | lightbg | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_solid_icon_dark_1024.png` | `jie_shuimo_solid_icon_dark_1024.png` | 1024×1024 | 85.2 KB | `0a683dbeae4a2102a941fe050f77862fc405a2ba948351983df68f3c7a5ad8e8` | 透明底 | 单字 | 水墨飞白 | dark | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_solid_icon_dark_2048.png` | `jie_shuimo_solid_icon_dark_2048.png` | 2048×2048 | 238.2 KB | `1f8999f940f09f14cf88d72ac95539e7ea6e095f25f37533c1d0217e6087b482` | 透明底 | 单字 | 水墨飞白 | dark | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_solid_icon_light_1024.png` | `jie_shuimo_solid_icon_light_1024.png` | 1024×1024 | 186.6 KB | `236fa3befef35c7a9693cf0ce144fa61913f3b2a4f3e1013b1cdc0ac79948bb6` | 透明底 | 单字 | 水墨飞白 | light | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_solid_icon_light_2048.png` | `jie_shuimo_solid_icon_light_2048.png` | 2048×2048 | 509.0 KB | `81eb233f62b10328600d38ab1b434ef668d84397eb944da56e9a94449a6b184e` | 透明底 | 单字 | 水墨飞白 | light | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_solid_icon_mono_1024.png` | `jie_shuimo_solid_icon_mono_1024.png` | 1024×1024 | 87.6 KB | `55fa3a17b4335f2f872f9a4bb3e08b114e7ced5ca2263566ef49f1a017e43d71` | 透明底 | 单字 | 水墨飞白 | mono | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_solid_icon_mono_2048.png` | `jie_shuimo_solid_icon_mono_2048.png` | 2048×2048 | 244.5 KB | `c0095a007b32fa0e667c057fa1aa7e1f07e784a6fc9e9f72e64facd05499b5ba` | 透明底 | 单字 | 水墨飞白 | mono | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_solid_lockup_dark_1024.png` | `jie_shuimo_solid_lockup_dark_1024.png` | 1024×1024 | 43.1 KB | `59d60caa1d3b88d9475343aa1cc42f5ca13ff1c7a2ec9ef210d93443fb29f4e0` | 透明底 | 组合 | 水墨飞白 | dark | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_solid_lockup_dark_2048.png` | `jie_shuimo_solid_lockup_dark_2048.png` | 2048×2048 | 118.2 KB | `f4346a524d442252dfb2a9983bb530b44a3f817c6431db06bc6bf8940d46a86c` | 透明底 | 组合 | 水墨飞白 | dark | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_solid_lockup_light_1024.png` | `jie_shuimo_solid_lockup_light_1024.png` | 1024×1024 | 93.2 KB | `013c1e0932b5bdc8dfa29a51a396e4c24b6e26fcfe7bb987ffc75e34fe0e1607` | 透明底 | 组合 | 水墨飞白 | light | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_solid_lockup_light_2048.png` | `jie_shuimo_solid_lockup_light_2048.png` | 2048×2048 | 262.7 KB | `6521c96b279d00fd556d3df649a90077e0448422c34e07621ebe78145684761e` | 透明底 | 组合 | 水墨飞白 | light | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_solid_lockup_mono_1024.png` | `jie_shuimo_solid_lockup_mono_1024.png` | 1024×1024 | 43.3 KB | `7e8fc4c01d5ea909a4853addda2015e425684ea75f208df22fc563c7b2a1b13c` | 透明底 | 组合 | 水墨飞白 | mono | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_solid_lockup_mono_2048.png` | `jie_shuimo_solid_lockup_mono_2048.png` | 2048×2048 | 114.5 KB | `d4431b83cb3a1d971ec992209aa967cbe17e3d1e11b6c4f521d57daa9a8ebbc7` | 透明底 | 组合 | 水墨飞白 | mono | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_wet_icon_dark_1024.png` | `jie_shuimo_wet_icon_dark_1024.png` | 1024×1024 | 280.7 KB | `7c986eaf81c6105ef50ef38aa807e0db58d96a6885c9d1056ba7b761b622899e` | 透明底 | 单字 | 水墨飞白 | dark | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_wet_icon_dark_2048.png` | `jie_shuimo_wet_icon_dark_2048.png` | 2048×2048 | 909.7 KB | `fe889647a6ae3b96ef23d6c8ef9416acd10b950a29b9eb5b0f4f7295f46da3f5` | 透明底 | 单字 | 水墨飞白 | dark | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_wet_icon_light_1024.png` | `jie_shuimo_wet_icon_light_1024.png` | 1024×1024 | 460.4 KB | `b17d63df27e2c490367cbca99556a2982c55c1288a662b106988b3e49fff0f39` | 透明底 | 单字 | 水墨飞白 | light | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_wet_icon_light_2048.png` | `jie_shuimo_wet_icon_light_2048.png` | 2048×2048 | 1548.3 KB | `857d5d7483e70d3d69049a50a8999f07b70fe71e17ebf8939d9e81575a78ce41` | 透明底 | 单字 | 水墨飞白 | light | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_wet_icon_mono_1024.png` | `jie_shuimo_wet_icon_mono_1024.png` | 1024×1024 | 281.8 KB | `758044be5397d1ba754066166d3242cd15975de26c931581c96b980f80db6a28` | 透明底 | 单字 | 水墨飞白 | mono | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_shuimo_wet_icon_mono_2048.png` | `jie_shuimo_wet_icon_mono_2048.png` | 2048×2048 | 703.4 KB | `3a45e391b81bdb5fa8a89dca55c2032779283dc09068ca985ded7bd21a60f6e5` | 透明底 | 单字 | 水墨飞白 | mono | 已入库（额外副本） | 另有副本在 assets/brand/icon（非本任务复制） |
| `jie_yingwei_banner_darkbg_16x9.png` | `jie_yingwei_banner_darkbg_16x9.png` | 2560×1440 | 3543.8 KB | `369071a3dedbd85b68a8bdf17e99ffe58a56f46ca84d9978014808d5985a5fdd` | 深底 | 启动图 | 影卫特染 | darkbg | 未采用 | 启动图备选 |
| `jie_yingwei_banner_lightbg_16x9.png` | `jie_yingwei_banner_lightbg_16x9.png` | 2560×1440 | 3173.6 KB | `990e2073b6309c77f91c471e7ff032f9dd95d6a069a3bdf52e417674d08efcae` | 浅底 | 启动图 | 影卫特染 | lightbg | 未采用 | 启动图备选 |
| `jie_yingwei_icon_dark_1024.png` | `jie_yingwei_icon_dark_1024.png` | 1024×1024 | 268.7 KB | `7a51e95296077a9f305cda40edd09ef3d0e94038bc0154ba8c158020affa96e5` | 透明底 | 单字 | 影卫特染 | dark | 未采用 | 图标备选 |
| `jie_yingwei_icon_dark_2048.png` | `jie_yingwei_icon_dark_2048.png` | 2048×2048 | 787.2 KB | `02d9bc36ff79a10b691ecfced85485d09c4d27013a19bb13555ea7f80b5c7890` | 透明底 | 单字 | 影卫特染 | dark | 未采用 | 图标备选 |
| `jie_yingwei_icon_light_1024.png` | `jie_yingwei_icon_light_1024.png` | 1024×1024 | 214.3 KB | `c5dc93a95d2ba5643976ec161e4e450213d329b81c209b6126290457579bd254` | 透明底 | 单字 | 影卫特染 | light | 未采用 | 图标备选 |
| `jie_yingwei_icon_light_2048.png` | `jie_yingwei_icon_light_2048.png` | 2048×2048 | 610.7 KB | `8c2d2803d6a96bdf9324feb36a91e361b2b57059a94e151810a358139712507e` | 透明底 | 单字 | 影卫特染 | light | 未采用 | 图标备选 |
| `jie_yingwei_icon_mono_1024.png` | `jie_yingwei_icon_mono_1024.png` | 1024×1024 | 41.6 KB | `adb52ad3094b59cfd3a8bae10e083f80830a553ef876a0dbf1a17e239eb4da99` | 透明底 | 单字 | 影卫特染 | mono | 未采用 | 压印 / 水印备选 |
| `jie_yingwei_icon_mono_2048.png` | `jie_yingwei_icon_mono_2048.png` | 2048×2048 | 97.9 KB | `b477694dd008dffa8a3ed7970e5952d4ba69861236042a410c30769bf8e54eea` | 透明底 | 单字 | 影卫特染 | mono | 未采用 | 压印 / 水印备选 |
| `jie_yingwei_lockA_dark_1024.png` | `jie_yingwei_lockA_dark_1024.png` | 1024×1024 | 155.5 KB | `91f9ac3422c62a7aa2722cabfe5cb3b8c073e7de8a31995a11552da5f3b7cf99` | 透明底 | - | 影卫特染 | dark | 未采用 | 图标备选 |
| `jie_yingwei_lockA_dark_2048.png` | `jie_yingwei_lockA_dark_2048.png` | 2048×2048 | 455.1 KB | `51b50e4bc4255c9b3b0525b985107bb368930b60dd7e0a59f95589b2ae911a8b` | 透明底 | - | 影卫特染 | dark | 未采用 | 图标备选 |
| `jie_yingwei_lockA_light_1024.png` | `jie_yingwei_lockA_light_1024.png` | 1024×1024 | 128.6 KB | `4b22fe11cc5f154ca6adc3163d74eae459f2959781953263d838a52a4f3c2db5` | 透明底 | - | 影卫特染 | light | 未采用 | 图标备选 |
| `jie_yingwei_lockA_light_2048.png` | `jie_yingwei_lockA_light_2048.png` | 2048×2048 | 364.4 KB | `697e1ccba90245d5b71a5f837e79b116ddd24589859e4672ef7dc32cc4f1c89c` | 透明底 | - | 影卫特染 | light | 未采用 | 图标备选 |
| `jie_yingwei_lockA_mono_1024.png` | `jie_yingwei_lockA_mono_1024.png` | 1024×1024 | 31.6 KB | `218897478c9cb610160b32e146a3bfd503e0790e23098b7b57a0d070afe951b4` | 透明底 | - | 影卫特染 | mono | 未采用 | 压印 / 水印备选 |
| `jie_yingwei_lockA_mono_2048.png` | `jie_yingwei_lockA_mono_2048.png` | 2048×2048 | 76.7 KB | `48ead1dc721ceb0562508d2d305cc8e41d6b65f1ccf7dbc78977888873785c5d` | 透明底 | - | 影卫特染 | mono | 未采用 | 压印 / 水印备选 |
| `jie_yingwei_lockB_dark_1024.png` | `jie_yingwei_lockB_dark_1024.png` | 1024×1024 | 155.7 KB | `6682d6b25741ae5ccbdf59a1e4a6d2d84489f2c1587d175ce1dc6410bbb60481` | 透明底 | - | 影卫特染 | dark | 未采用 | 图标备选 |
| `jie_yingwei_lockB_dark_2048.png` | `jie_yingwei_lockB_dark_2048.png` | 2048×2048 | 455.6 KB | `c7130f8e0cb817b1837bf1d80a27ac7333a28d350a54ca9c4e9d48ec6df230b0` | 透明底 | - | 影卫特染 | dark | 未采用 | 图标备选 |
| `jie_yingwei_lockB_light_1024.png` | `jie_yingwei_lockB_light_1024.png` | 1024×1024 | 128.5 KB | `5a5ce0f6b44601861a4210930ef7378f59e2d1f26f0bb31ed9a762a9705eea33` | 透明底 | - | 影卫特染 | light | 未采用 | 图标备选 |
| `jie_yingwei_lockB_light_2048.png` | `jie_yingwei_lockB_light_2048.png` | 2048×2048 | 363.9 KB | `28a8f8a5363d0159dba2af9b734a24e4922f9421601fef74faee55f6b9581850` | 透明底 | - | 影卫特染 | light | 未采用 | 图标备选 |
| `jie_yingwei_lockC_dark_1024.png` | `jie_yingwei_lockC_dark_1024.png` | 1024×1024 | 236.3 KB | `d5dd48b4f3078aef4f82c9080661bdec1daa2dc822b34a1314bbbac88f095f63` | 透明底 | - | 影卫特染 | dark | 未采用 | 图标备选 |
| `jie_yingwei_lockC_dark_2048.png` | `jie_yingwei_lockC_dark_2048.png` | 2048×2048 | 679.2 KB | `58c9a968b6c0f8b0f60492258e122c263b10306fa2e6d5c18e9df011b1b6a453` | 透明底 | - | 影卫特染 | dark | 未采用 | 图标备选 |
| `jie_yingwei_lockC_light_1024.png` | `jie_yingwei_lockC_light_1024.png` | 1024×1024 | 185.7 KB | `3549fd57293da049fa0998057e1b0f9ea250a3189b90602b279f80d3a8387844` | 透明底 | - | 影卫特染 | light | 未采用 | 图标备选 |
| `jie_yingwei_lockC_light_2048.png` | `jie_yingwei_lockC_light_2048.png` | 2048×2048 | 534.3 KB | `1d9532641f3a38ce17bd19d0fa1d3b1d755350bf678b325e3a22c90f49ee7c2f` | 透明底 | - | 影卫特染 | light | 未采用 | 图标备选 |
| `jie_yinke_banner_darkbg_16x9.png` | `jie_yinke_banner_darkbg_16x9.png` | 2560×1440 | 3537.1 KB | `12e9107d6e8833d7919ff7abd05ec7507bede953c88500e30c1969181712b5c7` | 深底 | 启动图 | 篆刻封泥 | darkbg | 未采用 | 启动图备选 |
| `jie_yinke_banner_lightbg_16x9.png` | `jie_yinke_banner_lightbg_16x9.png` | 2560×1440 | 3411.0 KB | `e1eb97a07f8f4b10f5937ca1634c6ea07741bd98e92c4db6fbc12608e21cc91c` | 浅底 | 启动图 | 篆刻封泥 | lightbg | 未采用 | 启动图备选 |
| `jie_yinke_icon_dark_1024.png` | `jie_yinke_icon_dark_1024.png` | 1024×1024 | 159.1 KB | `5ec82614f67f59787490c44145bcc1afae3accf7d1b136a83fa8b650d5ec1580` | 透明底 | 单字 | 篆刻封泥 | dark | 未采用 | 图标备选 |
| `jie_yinke_icon_dark_2048.png` | `jie_yinke_icon_dark_2048.png` | 2048×2048 | 393.2 KB | `cbf3ffb6eb6d1b6b526f1dbb3b340c35cd6499573e1a7eb553c0814a04bd7ab3` | 透明底 | 单字 | 篆刻封泥 | dark | 未采用 | 图标备选 |
| `jie_yinke_icon_light_1024.png` | `jie_yinke_icon_light_1024.png` | 1024×1024 | 232.4 KB | `3d23c265981da57aec2acf451b21674b2cfe0e47201ae83f874a64dff3271571` | 透明底 | 单字 | 篆刻封泥 | light | 未采用 | 图标备选 |
| `jie_yinke_icon_light_2048.png` | `jie_yinke_icon_light_2048.png` | 2048×2048 | 646.5 KB | `77447de5cb066deab4e4ae25170a2315584b0078e3e41a101788dba802b0f3bf` | 透明底 | 单字 | 篆刻封泥 | light | 未采用 | 图标备选 |
| `jie_yinke_icon_mono_1024.png` | `jie_yinke_icon_mono_1024.png` | 1024×1024 | 54.3 KB | `54a3bb4889ca2041f1d21e1fe226e20806138e0302f1f46fb3501801b209447f` | 透明底 | 单字 | 篆刻封泥 | mono | 未采用 | 压印 / 水印备选 |
| `jie_yinke_icon_mono_2048.png` | `jie_yinke_icon_mono_2048.png` | 2048×2048 | 130.9 KB | `308254f9c7f8a41217039006966a282c7191aa396b811d50f926b1a49fcd483d` | 透明底 | 单字 | 篆刻封泥 | mono | 未采用 | 压印 / 水印备选 |
| `jie_yinke_lockA_dark_1024.png` | `jie_yinke_lockA_dark_1024.png` | 1024×1024 | 84.2 KB | `40a126256f0a5c5672dcf20c1919fd3520c21ec757ed4da56d4af2651bfc145f` | 透明底 | - | 篆刻封泥 | dark | 未采用 | 图标备选 |
| `jie_yinke_lockA_dark_2048.png` | `jie_yinke_lockA_dark_2048.png` | 2048×2048 | 209.9 KB | `d04fec4f254ee50d23f6ed20a11d8d8de981aac4a1b2a02d4265def19a5af408` | 透明底 | - | 篆刻封泥 | dark | 未采用 | 图标备选 |
| `jie_yinke_lockA_light_1024.png` | `jie_yinke_lockA_light_1024.png` | 1024×1024 | 113.2 KB | `52fd1abe92b696346ed9c9286365908d8cf1bc393d3b2a3edf261b8b31b36443` | 透明底 | - | 篆刻封泥 | light | 未采用 | 图标备选 |
| `jie_yinke_lockA_light_2048.png` | `jie_yinke_lockA_light_2048.png` | 2048×2048 | 305.7 KB | `b25c448be91292f48147a1bc3b6c455cb0fa2734d47cf86bb6d0e1d743fcd846` | 透明底 | - | 篆刻封泥 | light | 未采用 | 图标备选 |
| `jie_yinke_lockA_mono_1024.png` | `jie_yinke_lockA_mono_1024.png` | 1024×1024 | 44.8 KB | `9f6f215dc1499f9e05d34936f0b359ab86990697b5f9bbd6e046916cbbf5c1a4` | 透明底 | - | 篆刻封泥 | mono | 未采用 | 压印 / 水印备选 |
| `jie_yinke_lockA_mono_2048.png` | `jie_yinke_lockA_mono_2048.png` | 2048×2048 | 106.2 KB | `8954b70ae7ef4799902c024c956f974a77d71772602f63603b06cacf019b3d70` | 透明底 | - | 篆刻封泥 | mono | 未采用 | 压印 / 水印备选 |
| `jie_yinke_lockB_dark_1024.png` | `jie_yinke_lockB_dark_1024.png` | 1024×1024 | 84.2 KB | `13f0a2ca71c26e94504fbe4b0910751b43e78f6644bbf460d11544f1e584bdc7` | 透明底 | - | 篆刻封泥 | dark | 未采用 | 图标备选 |
| `jie_yinke_lockB_dark_2048.png` | `jie_yinke_lockB_dark_2048.png` | 2048×2048 | 210.0 KB | `eaa2dfadde21f17d46dfaaf70db536eb33e1dfec7e048285caff627d221ec391` | 透明底 | - | 篆刻封泥 | dark | 未采用 | 图标备选 |
| `jie_yinke_lockB_light_1024.png` | `jie_yinke_lockB_light_1024.png` | 1024×1024 | 113.3 KB | `35f3da1975a4154967cd96871e8b5a5c47b9a344cac0000d25e5f3217a7f3c8d` | 透明底 | - | 篆刻封泥 | light | 未采用 | 图标备选 |
| `jie_yinke_lockB_light_2048.png` | `jie_yinke_lockB_light_2048.png` | 2048×2048 | 306.0 KB | `4e107891e0dcbadf7707c8c605d43abdbd97f7000cbff2502daf95ff6b7a1734` | 透明底 | - | 篆刻封泥 | light | 未采用 | 图标备选 |
| `jie_yinke_lockC_dark_1024.png` | `jie_yinke_lockC_dark_1024.png` | 1024×1024 | 133.2 KB | `035eb0c7d4937804bf25b9136da3da4fa45e06a35d7f3d2a7f9ce5467719c108` | 透明底 | - | 篆刻封泥 | dark | 未采用 | 图标备选 |
| `jie_yinke_lockC_dark_2048.png` | `jie_yinke_lockC_dark_2048.png` | 2048×2048 | 328.0 KB | `e82ed677f87dfe24c6579ca88152b8139979f175a8191eed46d358cc36b3d39b` | 透明底 | - | 篆刻封泥 | dark | 未采用 | 图标备选 |
| `jie_yinke_lockC_light_1024.png` | `jie_yinke_lockC_light_1024.png` | 1024×1024 | 182.9 KB | `631c76d87d0fb77c2ddb6bb3073c360482d8ef940d086700af385137094ecd6b` | 透明底 | - | 篆刻封泥 | light | 未采用 | 图标备选 |
| `jie_yinke_lockC_light_2048.png` | `jie_yinke_lockC_light_2048.png` | 2048×2048 | 489.4 KB | `4d8fec07e75060fdd97d3661a0223d866f18549c7b6fbc4fd0cf055ecce1252b` | 透明底 | - | 篆刻封泥 | light | 未采用 | 图标备选 |
| `verify_choice_iceland.png` | `verify_choice_iceland.png` | 2560×1440 | 2181.0 KB | `29a7915c29b566157e7484b44bf5f56325608b6970f728fd6b3135ba581e15ad` | 浅底 | 背景验证 | - | - | 未采用 | 仅验证，不用于发布 |
| `verify_choice_leiyu.png` | `verify_choice_leiyu.png` | 2560×1440 | 2772.5 KB | `a67bd35cdb895f041021be0c1f0f5a93bb0abaed710e495d5bdd80afaa5f8192` | 深底 | 背景验证 | - | - | 未采用 | 仅验证，不用于发布 |
| `verify_choice_suzhou.png` | `verify_choice_suzhou.png` | 2560×1440 | 3143.8 KB | `1fed86a4de3dd512815f6d1f9050bc7265d1ee784e4af9e9209b2898b836ab11` | 浅底 | 背景验证 | - | - | 未采用 | 仅验证，不用于发布 |
| `verify_shuimo_iceland.png` | `verify_shuimo_iceland.png` | 2560×1440 | 2205.8 KB | `5257b0df219b5c8a4036bceff92ad74edc87f2ba6cc69360f144150702880e9a` | 浅底 | 背景验证 | 水墨飞白 | - | 未采用 | 仅验证，不用于发布 |
| `verify_shuimo_leiyu.png` | `verify_shuimo_leiyu.png` | 2560×1440 | 2743.0 KB | `8f44f6bedc64f64cee83219f116667938e6dd44b6c3629a81735b779b5fa134c` | 深底 | 背景验证 | 水墨飞白 | - | 未采用 | 仅验证，不用于发布 |
| `verify_shuimo_suzhou.png` | `verify_shuimo_suzhou.png` | 2560×1440 | 3126.0 KB | `5a53dd2e5f9ecab2859d3efad34da0f51bf785e0ed5de333b7aadec0be79d0a4` | 浅底 | 背景验证 | 水墨飞白 | - | 未采用 | 仅验证，不用于发布 |
| `verify_solid_iceland.png` | `verify_solid_iceland.png` | 2560×1440 | 1781.7 KB | `655b04dcbe11ac813c1ea176cffe42db31d730508b0ebc65af91710141450104` | 浅底 | 背景验证 | - | - | 未采用 | 仅验证，不用于发布 |
| `verify_solid_leiyu.png` | `verify_solid_leiyu.png` | 2560×1440 | 2435.5 KB | `8df33a8a68cac29aa9af7783b4542171e17c984fd20821dda28a0b42a23576de` | 深底 | 背景验证 | - | - | 未采用 | 仅验证，不用于发布 |
| `verify_solid_suzhou.png` | `verify_solid_suzhou.png` | 2560×1440 | 2767.6 KB | `6b05721c747680ddb4cb50413d9dd29160bc98479483fd090746a5d983c81e2f` | 浅底 | 背景验证 | - | - | 未采用 | 仅验证，不用于发布 |
