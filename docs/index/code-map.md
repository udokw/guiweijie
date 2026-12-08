# 代码地图（自动生成）

> 生成时间：2026-12-07T08:32:36Z　脚本：27
>
> 重新生成：`python tools/refresh_index.py`。不要手改本文件。

## 目录职责

| 目录 | 职责 |
|---|---|
| `src/main/` | 模式选择壳：单实例加载/卸载两个模式 |
| `src/modes/knight/` | 骑士飞行棋（雷域）入口与专属逻辑 |
| `src/modes/party/` | 岔路决斗入口与专属逻辑 |
| `src/shared/pieces/` | 两模式共用的棋子骨骼/动作/动画工具 |
| `src/shared/content/` | 内容包加载与校验 |
| `src/shared/save/` | 共享存档服务（按模式分目录） |
| `src/shared/audio/` | 共享 BGM 服务（autoload） |
| `src/shared/runtime/` | 验收计时器（--quit-after） |

## 共享模块被谁引用

| 共享模块 | 引用方 |
|---|---|
| `src/shared/audio/AudioService.gd` | `project.godot`, `src/main/Launcher.gd`, `src/modes/knight/Main.gd`, `src/modes/party/Game.gd` |
| `src/shared/content/ContentPacks.gd` | `src/modes/knight/Arena.gd`, `src/modes/knight/Hud.gd`, `src/modes/knight/Main.gd`, `src/modes/party/Arena.gd`, `src/modes/party/Game.gd` |
| `src/shared/pieces/PieceActionKit.gd` | `src/modes/knight/Arena.gd`, `src/modes/party/Arena.gd` |
| `src/shared/pieces/PieceAnim.gd` | `src/modes/knight/Arena.gd`, `src/modes/knight/Main.gd`, `src/modes/party/Arena.gd`, `src/modes/party/Game.gd` |
| `src/shared/pieces/PieceRig.gd` | `src/modes/knight/Arena.gd`, `src/modes/knight/PiecePreview.gd`, `src/modes/party/Arena.gd`, `src/shared/pieces/PieceRig.gd` |
| `src/shared/runtime/Smoke.gd` | `project.godot` |
| `src/shared/save/SaveStore.gd` | `src/modes/knight/Main.gd`, `src/modes/party/Game.gd`, `src/modes/party/Hud.gd` |

## 脚本清单

### `src/main/Launcher.gd`

- 职责：《归位·劫》模式选择壳：同一时刻只挂载一个模式子场景。 - 启动先显示模式选择；--mode=knight / --mode=party 可直达（验收/快捷方式）。 - 切换顺序：remove_child → queue_free → 等一帧 → 再实例化新模式， 保证不会同时存在两个主循环、两个 Camera3D、两套 ambient。 - 进入模式后按 F10 返回模式选择。
- 类型：无 class_name
- 继承：`Node3D`　行数：266
- 预加载：`res://src/modes/knight/LoadingScreen.gd`
- 被引用：`main.tscn`

### `src/modes/knight/Arena.gd`

- 职责：天空竞技场：程序化生成的全部场景美术（不依赖原版贴图） - 暮色全景天空 + ACES 色调映射 + 辉光 - 悬浮石台 / 40 格环道 / 四条终点跑道 / 四角阵地 / 中央高台 - 程序化棋子（车削网格）、3D 骰子、落点与吃子特效 音频镜像出口：本机真正播放了一声合成音效 / 角色语音时发出。 房主端由 Main 转成 LAN 事件广播；客机端不本地发声，只回放广播，避免双响。
- 类型：`Arena`
- 继承：`Node3D`　行数：7939
- 预加载：`res://src/modes/knight/Boot.gd`, `res://src/modes/knight/WorldBuilder.gd`, `res://src/shared/content/ContentPacks.gd`, `res://src/shared/pieces/PieceActionKit.gd`, `res://src/shared/pieces/PieceRig.gd`
- 被引用：`src/modes/knight/Hud.gd`, `src/modes/knight/Main.gd`

### `src/modes/knight/Boot.gd`

- 职责：启动分段计时器（仅 --boot-profile 时启用，正式运行零开销）。 时间基准：Time.get_ticks_usec() —— 引擎启动后的微秒数，因此第一条 mark 的绝对值就是「引擎初始化（含窗口/Vulkan 设备）+ 项目与主场景加载」的耗时。
- 类型：无 class_name
- 继承：`RefCounted`　行数：47
- 预加载：—
- 被引用：`src/modes/knight/Arena.gd`, `src/modes/knight/Hud.gd`, `src/modes/knight/Main.gd`

### `src/modes/knight/Hud.gd`

- 职责：2026 重制版 HUD 布局：左上角「≡」特效按钮展开控制台 / 顶部中央队伍状态 / 右上角折叠战报 底部中央骰子提示 / 右下角紧凑道具栏 / 居中事件卡与道具播报
- 类型：`Hud`
- 继承：`CanvasLayer`　行数：4073
- 预加载：`res://src/modes/knight/Boot.gd`, `res://src/modes/knight/Update.gd`, `res://src/shared/content/ContentPacks.gd`
- 被引用：`src/modes/knight/Main.gd`, `src/modes/party/Game.gd`

### `src/modes/knight/Lan.gd`

- 职责：局域网联机通道 v2：一位房主 + 最多三位客机，共 4 个座位。 协议与清弈/麻将房同一套思路： · 房主唯一权威，客机只发意图、只收快照 · TCP 帧 = 4 字节大端长度 + UTF-8 JSON，一条连接一个乘客 · 房号 4 位纯数字，发现用 UDP 广播，失败可填 IP 直连 · 大厅：座位/准备/AI 补位/踢人/开始全部由房主广播 lobby 快照 · 断线保留座位 60 秒，同一令牌可回座；超时后空位交给 AI · 
- 类型：`LanPeer`
- 继承：`Node`　行数：1286
- 预加载：—
- 被引用：`src/modes/knight/Main.gd`

### `src/modes/knight/LoadingScreen.gd`

- 职责：启动加载画面：按当前主题自适应，支持多张插画轮换 + 角色信息展示。 - 背景：按固定顺序读取 res://assets/shared/loadscreen/<theme_id>_1..3.jpg； 后台线程加载、0.5s 交叉淡入淡出；缺失时回退到该主题的渐变底色。 单次加载时间短于轮换间隔时只显示第一张，不强行切换。 - 角色：读取 res://assets/shared/data/characters.json，在左侧信息区展示 
- 类型：无 class_name
- 继承：`CanvasLayer`　行数：780
- 预加载：—
- 被引用：`src/main/Launcher.gd`, `src/modes/knight/Main.gd`

### `src/modes/knight/Main.gd`

- 职责：—
- 类型：无 class_name
- 继承：`—`　行数：12418
- 预加载：`res://src/modes/knight/Boot.gd`, `res://src/modes/knight/Lan.gd`, `res://src/modes/knight/LoadingScreen.gd`, `res://src/modes/knight/Sfx.gd`, `res://src/modes/knight/SkillKit.gd`, `res://src/modes/knight/Update.gd`, `res://src/shared/content/ContentPacks.gd`, `res://src/shared/save/SaveStore.gd`
- 被引用：`src/modes/knight/knight.tscn`

### `src/modes/knight/PiecePreview.gd`

- 职责：12 职业 Q 版棋子预览台 直接运行：godot --path . piece_preview.tscn 自动截图：godot --path . piece_preview.tscn -- --shots 键位：A/D 或 ←/→ 切职业，1-4 切动作，空格播攻击，Q/E 换队伍色， L 全阵容，R 自转开关，F12 手动截图
- 类型：无 class_name
- 继承：`Node3D`　行数：631
- 预加载：`res://src/shared/pieces/PieceRig.gd`
- 被引用：入口/未被静态引用

### `src/modes/knight/Sfx.gd`

- 职责：程序化音效合成器：运行时用 AudioStreamWAV 生成 PCM，不依赖任何外部素材。 - 吃棋慢动作（起跳 / 砸落 / 压扁 / 庆祝 / 护盾格挡） - 18 种道具各自独立的施法音 - 16 种随机事件各自独立的触发音 - 8 个复音槽轮转播放，避免同帧多个特效互相截断
- 类型：`Sfx`
- 继承：`Node`　行数：1270
- 预加载：—
- 被引用：`src/modes/knight/Main.gd`

### `src/modes/knight/SkillKit.gd`

- 职责：—
- 类型：无 class_name
- 继承：`—`　行数：112
- 预加载：—
- 被引用：`src/modes/knight/Main.gd`

### `src/modes/knight/SwordsmanPreview.gd`

- 职责：国风·剑客 新骨架预览台（只用于出图，不接入旧 PiecePreview） 运行：godot --path . swordsman_preview.tscn 出图： godot --path . --resolution 1100x1400 swordsman_preview.tscn -- --shot=out.png --view=hero godot --path . --resolution 1600x1200 swordsma
- 类型：无 class_name
- 继承：`Node3D`　行数：452
- 预加载：`res://src/modes/knight/SwordsmanRig.gd`
- 被引用：入口/未被静态引用

### `src/modes/knight/SwordsmanRig.gd`

- 职责：国风系列 · 剑客 —— 全新骨架（从零搭建，不复用旧 PieceRig 的身体/比例/服装）  设计基准（对齐 cn 概念图）： 白衣红缘、高马尾红发带、持长剑；约 3.3 头身，肩窄腰收、下摆外扩。 骨架约定（Y 向上，面朝 +Z，脚底 y=0）： hips(58) → spine(64) → head(113)；肩 y=102，肘 y=82，腕 y=64； 髋 y=56，膝 y=34，踝 y=14，靴底 y≈0。 只做静态展示姿态
- 类型：无 class_name
- 继承：`RefCounted`　行数：552
- 预加载：—
- 被引用：`src/modes/knight/SwordsmanPreview.gd`

### `src/modes/knight/Update.gd`

- 职责：更新检查：直接走小飞机网盘（feijipan）分享目录的公开接口。 分享目录结构：根 → 「骑士飞行棋」→「安卓」/「ios」/「PC」→ 安装包 · 列表：POST /ws/share/list，公共参数里的 timestamp 由 AES-128-ECB 加密 · 直链：GET /ws/file/redirect 返回 302，Location 即带签名的下载地址 接口来自分享页前端 JS，非官方文档；任何一步失败都返回可读错误给 
- 类型：`UpdateFeed`
- 继承：`Node`　行数：553
- 预加载：—
- 被引用：`src/modes/knight/Hud.gd`, `src/modes/knight/Main.gd`

### `src/modes/knight/WorldBuilder.gd`

- 职责：8 个场景的世界构建器：地形 / 远景体量 / 近景道具 / 专属光源 / 环境动画。 由 Arena 持有；切换主题时整组重建。棋盘、棋子、相机不在本文件内。
- 类型：无 class_name
- 继承：`Node3D`　行数：8005
- 预加载：—
- 被引用：`src/modes/knight/Arena.gd`

### `src/modes/party/Arena.gd`

- 职责：天空竞技场：程序化生成的全部场景美术（不依赖原版贴图） - 暮色全景天空 + ACES 色调映射 + 辉光 - 悬浮石台 / 40 格环道 / 四条终点跑道 / 四角阵地 / 中央高台 - 程序化棋子（车削网格）、3D 骰子、落点与吃子特效 音频镜像出口：本机真正播放了一声合成音效 / 角色语音时发出。 房主端由 Main 转成 LAN 事件广播；客机端不本地发声，只回放广播，避免双响。
- 类型：`PartyArena`
- 继承：`Node3D`　行数：7834
- 预加载：`res://src/modes/party/WorldBuilder.gd`, `res://src/shared/content/ContentPacks.gd`, `res://src/shared/pieces/PieceActionKit.gd`, `res://src/shared/pieces/PieceRig.gd`
- 被引用：`src/modes/party/Game.gd`

### `src/modes/party/Game.gd`

- 职责：岔路决斗（核心循环 v0.2） 飞行棋走格 + 自走棋式背包/装备占位 + 三国杀式 HP/攻击范围/道具。 本阶段规则唯一来源：docs/design/core-loop-design.md；全部数值：assets/data/game_config.json。
- 类型：无 class_name
- 继承：`Node3D`　行数：2658
- 预加载：`res://src/modes/party/Hud.gd`, `res://src/modes/party/PartyData.gd`, `res://src/shared/content/ContentPacks.gd`
- 被引用：`src/modes/party/party.tscn`

### `src/modes/party/Hud.gd`

- 职责：岔路决斗版 HUD：主菜单、四人状态、双骰、路线选择、三秒决斗、结算。 全部用代码搭建，保持原版的金色描边 + 深色半透明面板观感。
- 类型：无 class_name
- 继承：`CanvasLayer`　行数：2100
- 预加载：`res://src/modes/party/PartyData.gd`
- 被引用：`src/modes/party/Game.gd`

### `src/modes/party/PartyData.gd`

- 职责：岔路决斗版共享数据：队伍、主题、角色技能、道具。 只放常量与纯函数，不持有节点。
- 类型：无 class_name
- 继承：`RefCounted`　行数：71
- 预加载：—
- 被引用：`src/modes/party/Game.gd`, `src/modes/party/Hud.gd`

### `src/modes/party/Sfx.gd`

- 职责：程序化音效合成器：运行时用 AudioStreamWAV 生成 PCM，不依赖任何外部素材。 - 吃棋慢动作（起跳 / 砸落 / 压扁 / 庆祝 / 护盾格挡） - 18 种道具各自独立的施法音 - 16 种随机事件各自独立的触发音 - 8 个复音槽轮转播放，避免同帧多个特效互相截断
- 类型：`PartySfx`
- 继承：`Node`　行数：1151
- 预加载：—
- 被引用：`src/modes/party/Game.gd`

### `src/modes/party/WorldBuilder.gd`

- 职责：8 个场景的世界构建器：地形 / 远景体量 / 近景道具 / 专属光源 / 环境动画。 由 PartyArena 持有；切换主题时整组重建。棋盘、棋子、相机不在本文件内。
- 类型：无 class_name
- 继承：`Node3D`　行数：7776
- 预加载：—
- 被引用：`src/modes/party/Arena.gd`

### `src/shared/audio/AudioService.gd`

- 职责：共享音频服务（autoload）：两个模式共用同一个 BGM 播放器。 只负责环境音/BGM；各模式自己的短音效仍由模式内的 Sfx 节点处理， 好处是切换模式时不会残留第二套 ambient，也不会出现两个 BGM 叠加。
- 类型：无 class_name
- 继承：`Node`　行数：63
- 预加载：—
- 被引用：`project.godot`

### `src/shared/content/ContentPacks.gd`

- 职责：内容增量包加载器（纯静态，无 autoload）  目标：把「数值配置 / 道具与技能定义 / 主题参数与贴图」从主包里剥离， 允许通过外置内容包增量替换，而不重新下载整包。  目录约定（root 可以是 exe 同级 content/、user://content 或 res://content）： <root>/packs/<pack_id>/<version>/pack.json <root>/packs/<pack_id>/<v
- 类型：无 class_name
- 继承：`RefCounted`　行数：749
- 预加载：—
- 被引用：`src/modes/knight/Arena.gd`, `src/modes/knight/Hud.gd`, `src/modes/knight/Main.gd`, `src/modes/party/Arena.gd`, `src/modes/party/Game.gd`

### `src/shared/pieces/PieceActionKit.gd`

- 职责：—
- 类型：无 class_name
- 继承：`—`　行数：272
- 预加载：—
- 被引用：`src/modes/knight/Arena.gd`, `src/modes/party/Arena.gd`

### `src/shared/pieces/PieceAnim.gd`

- 职责：统一程序化动作驱动（混元 GLB 无骨骼，全部靠整体位移 + squash & stretch） - 所有棋子共用同一套参数与曲线，职业差异只允许技能二选一（起跳旋转 / 蓄势举武器） - 动作只由 Main 的走棋 / 吃棋 / 技能 / 胜负 / 道具 / 天灾 / 重生钩子显式调用 - 本节点挂在棋子根节点下，只操作 Body（holder）与棋子根节点的局部位移 ---- 全局参数（按身高 175u 标定，改口径只动这里） --
- 类型：`PieceAnim`
- 继承：`Node`　行数：421
- 预加载：—
- 被引用：`src/modes/knight/Arena.gd`, `src/modes/knight/Main.gd`, `src/modes/party/Arena.gd`, `src/modes/party/Game.gd`

### `src/shared/pieces/PieceRig.gd`

- 职责：Q 版棋子原型（12 职业）—— 分部件骨架 + 分层材质 当前用于 PiecePreview 预览；Arena 仍使用旧棋子，确认造型后再切换。 用法： const PR := preload("res://src/shared/pieces/PieceRig.gd") var rig := PR.build(0, 0, Color("e0503f")) PR.apply_pose(rig, "idle", 1.2)  12 职业独立
- 类型：无 class_name
- 继承：`RefCounted`　行数：1924
- 预加载：`res://src/shared/pieces/PieceRig.gd`
- 被引用：`src/modes/knight/Arena.gd`, `src/modes/knight/PiecePreview.gd`, `src/modes/party/Arena.gd`

### `src/shared/runtime/Smoke.gd`

- 职责：统一验收计时器（autoload）：仅在命令行带 --quit-after=<秒> 时生效。 用于无头跑局/截图流水线在固定时长后正常退出；正常游玩零开销。
- 类型：无 class_name
- 继承：`Node`　行数：14
- 预加载：—
- 被引用：`project.godot`

### `src/shared/save/SaveStore.gd`

- 职责：存档仓库：最多 20 个槽位，0 号为自动存档，1..19 为用户手动存档。 文件结构刻意做成「版本号 + 分区字典」： { "fmt": 1, "kind": "auto|manual", "game": {...}, "summary": {...}, "sections": { "turn": {...}, "teams": {...}, ... }, "extra": {...} } 读取时对缺失字段逐个给默认值，未知字段/未知
- 类型：`SaveStore`
- 继承：`RefCounted`　行数：272
- 预加载：—
- 被引用：`src/modes/knight/Main.gd`, `src/modes/party/Game.gd`, `src/modes/party/Hud.gd`
