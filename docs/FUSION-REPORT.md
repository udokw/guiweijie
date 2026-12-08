# 《归位·劫》融合报告

- 新工程：`G:\AI\GuiWeiJie`
- 产品名 / 包名 / 版本：`归位·劫` / `com.guiweijie.jie` / `0.1.0`
- 两个模式：骑士飞行棋·雷域（宿主）、岔路决斗·十二人（并入）
- 原则：新目录新建工程；老工程只读；一份资源；共享系统按需调用；按域增量；索引自动生成

---

## 1. 开工前现状检测

| 项 | 结果 |
|---|---|
| 运行中的 Godot / 游戏进程 | 无 |
| 宿主工程体积 | 22.5 GB（含 `build/` 9.2G、`.godot/` 4.2G、`_staging/` 3.1G、`android/` 2.3G、`.git/` 1.2G 等） |
| 实际工程资源 | 资源 1.75 GB / 714 个（不含 `.import`） |
| 岔路决斗资源 | 531 MB / 392 个（不含 `.import`） |
| 脚本 | 宿主 20 个，岔路决斗 10 个 |
| 同名脚本路径 | `Arena.gd`、`Hud.gd`、`WorldBuilder.gd`、`PieceAnim.gd`、`PieceRig.gd`、`PieceActionKit.gd`、`content/ContentPacks.gd` |
| 重复 `class_name` | `Arena`、`Sfx`、`PieceAnim`（`Hud` 同名但岔路决斗版未声明 class_name） |
| 资源哈希比对 | 390 个同名文件完全一致；仅 `sounds/amb_leiyu.wav` 同名不同内容；岔路决斗无独有棋子目录 |

阶段 A 复制时排除 `build/`、`.godot/`、`_staging/`、`android/`、`.git/`、`screenshots/`、`shots/`、
`design-demos/` 等缓存与临时产物，只保留可运行工程本体（1.89 GB / 1644 个文件）。

---

## 2. 阶段结果与验证

所有验收日志在 `docs/verification/`；首轮导入的临时告警在 `docs/verification/transient/`，
最终导入/扫描与全部跑局均为 **SCRIPT ERROR = 0**。

| 阶段 | 内容 | 验证记录 | 结果 |
|---|---|---|---|
| A 基座 | 复制宿主、清理缓存、改名/包名/版本 | `stageA_import2.log`、`stageA_knight_smoke.log` | 340 回合自动对局，`over=true`，0 错误 |
| B 命名空间化 | 宿主 → `src/modes/knight/`；岔路决斗 → `src/modes/party/`；共享棋子/内容包抽出 | `stageB_knight.log`、`stageB_party.log` | 骑士 312 回合；岔路决斗 90s 自动对局；0 错误 |
| C 资源唯一化 | 15 个资源域移入 `assets/shared/`；差异资源进 `assets/modes/party/` | `stageC_knight.log`、`stageC_party.log`、`stageC_asset_dedupe.json` | 骑士 316 回合；岔路决斗 90s；去重 506 MiB；0 错误 |
| D 模式入口 | `main.tscn` → `Launcher`；两个子场景；先卸再装 | `stageD_knight.log`、`stageD_party2.log` | 骑士 206 回合；岔路决斗 75s；0 错误 |
| E 共享服务 | SaveStore 按模式分目录、AudioService 单例、内容包清单、加载画面 12 人过滤 | `stageE_save_selftest.log`、`final_switch.log`、`final_loading_filter.log`、`stageE_catalog.log` | 存档迁移 PASS；切换后模式数=1、主相机=1；加载画面 12 人、别名缺失回退 24 人 |
| F 索引 | 资源索引/代码地图/结构 + 刷新脚本 | `stageF_refresh_index.log`、`docs/index/*.md` | 713 资源、27 脚本全部入索引 |
| 最终 | 双模式与切换复验 | `final_knight.log`、`final_party.log`、`final_switch.log` | 骑士 213 回合；岔路决斗 120s/13 场决斗；0 错误 |

截图（`docs/verification/`）：

- `menu.png`：模式选择壳
- `knight_match.png`：骑士飞行棋对局
- `party_front_menu.png`、`party_setup.png`、`party_board.png`、`party_game_over.png`：岔路决斗关键界面
- 完整 19 张岔路决斗截图序列在 `screenshots/party_*.png`

---

## 3. 风险清单逐条处理

### 3.1 同名棋子目录内容不同

逐文件 SHA-256 比对结果：390 个同名资源完全一致，棋子目录没有内容差异。
唯一同名不同的是 `sounds/amb_leiyu.wav`（内容不同）。

处理：

- 一致资源只保留 `assets/shared/` 一份，两模式改引用。
- `amb_leiyu.wav` 按规则放 `assets/modes/party/sounds/amb_leiyu.wav`，不覆盖 shared。
- 岔路决斗实际使用的是 `amb_leiyu_bgm.wav`（与骑士相同），该旧文件保留但未引用，留作回退。

### 3.2 双 ambient

- 新增 `AudioService`（autoload）作为唯一 BGM 播放器。
- 骑士 `Main._apply_theme_audio()`、岔路决斗 `Game._update_ambient()` 都只调用
  `AudioService.play_bgm(...)`。
- 模式壳卸载时调用 `AudioService.stop_bgm()`。
- `final_switch.log` 显示切换后模式节点数=1、主相机数=1、BGM 只有一首。

### 3.3 user:// 目录随工程名变化

- `config/name` 改为「归位·劫」，`user://` 根目录随之变化。
- 桌面端存档仍在可执行文件同级 `saves/`：
  - 骑士沿用 `saves/`（不破坏老路径）。
  - 岔路决斗使用 `saves/party/`，首次读取自动迁移旧版 `user://save_party.json`。
- 旧内容包不会自动搬家；统一加载器接受旧 game 标识，可重新安装/复制旧包。
- 已写入 `docs/ROLLBACK.md`。

### 3.4 两个 ContentPacks 的 PROJECT_ID 互相拒绝

- 统一为 `PROJECT_ID = "guiweijie"`。
- 新增 `ACCEPTED_GAME_IDS = ["guiweijie", "leiyu", "party"]`，校验时接受三种 game 标识。
- 验证日志：`CONTENT project=guiweijie ... active=0 rejected=0`。

### 3.5 复制 .import 带旧 UID

- 没有复制岔路决斗的任何资源（只复制了 2 个模式专属文件）。
- 宿主资源移动后删除 689 个 `.import`，删除整个 `.godot/`，重新导入生成新 UID。
- 首轮导入有缓存告警，第二次导入与后续跑局均为 0 错误（见 `stageA_import2.log`、`stageC_import2.log`）。

### 3.6 双 Camera3D 抢 current

- 模式壳 `_unload_mode()`：`remove_child` → `queue_free` → `await process_frame`，再实例化新模式。
- `--selftest-switch` 实测：每个模式主视口当前相机数 = 1。
- 骑士 HUD 的角色预览相机位于独立 `SubViewport`，不参与主视口竞争。

### 3.7 同路径脚本 / 同名 class_name

- 路径命名空间化：`src/modes/knight/`、`src/modes/party/`、`src/shared/`。
- `Arena` → 岔路决斗改 `PartyArena`；`Sfx` → `PartySfx`。
- `PieceAnim` 两边完全一致，合并为 `src/shared/pieces/PieceAnim.gd` 唯一一份。
- `PieceRig`、`PieceActionKit`、`ContentPacks` 同样抽出唯一共享副本。
- `Hud.gd` 分属两个模式目录，互不影响。

### 3.8 两套主循环

- 任意时刻只有一个 `Mode_*` 子节点；切换验收打印 `modes=1`。
- 存档、音频、棋子工具、内容包均为共享模块，不在模式内重复实现。

---

## 4. 资源去重统计

| 口径 | 文件 | 体积 |
|---|---:|---:|
| 去重前（宿主 + 岔路决斗，含 `.import`） | 2,178 | 2,372,812,151 B（2.21 GiB） |
| 去重后（`assets/`，不含 `.import`） | 713 | 1,841,662,700 B（1.72 GiB） |
| 节省 | 1,465（其中内容文件 393） | 531,149,451 B（506.5 MiB） |

- 迁移域：`audio / data / figures / fonts / hdri / icons / levels / loadscreen / pbr / pieces / pieces_lod / sounds / textures / theme / voice`
- 模式专属：`assets/modes/party/data/game_config.json`、`assets/modes/party/sounds/amb_leiyu.wav`
- 删除 `.import`：689 个（随后由 Godot 重新生成）

---

## 5. 共享模块与调用关系

| 共享模块 | 被谁调用 |
|---|---|
| `src/shared/save/SaveStore.gd` | 骑士 `Main`；岔路决斗 `Game`、`Hud`（`SaveStore.new("party")`） |
| `src/shared/audio/AudioService.gd` | 骑士 `Main._apply_theme_audio`；岔路决斗 `Game._update_ambient`；模式壳 `_unload_mode` |
| `src/shared/pieces/PieceAnim.gd` | 两个 `Arena`（动作时间轴） |
| `src/shared/pieces/PieceRig.gd` | 两个 `Arena`、`PiecePreview` |
| `src/shared/pieces/PieceActionKit.gd` | 两个 `Arena` |
| `src/shared/content/ContentPacks.gd` | 骑士 `Main/Hud/Arena`；岔路决斗 `Game/Arena` |
| `src/shared/runtime/Smoke.gd` | autoload（仅 `--quit-after` 生效） |
| `src/main/Launcher.gd` | `main.tscn`；装载 `knight.tscn` / `party.tscn` |

自动生成的完整反向引用见 [docs/index/code-map.md](index/code-map.md)。

---

## 6. 内容包清单（按域）

`content/index.json` + `content/catalog/<domain>/pack.json`，每个域含 `version`、`tree_sha256`、
逐文件 `sha256`。`dist/content/` 已预打 7 个小域 zip
（`audio / loadscreen / ui / pbr / gameplay-data / equipment / dice`）；
`characters`（1.60 GB）与 `themes`（67 MB）超过默认 64MB 阈值，未预打，
用 `python tools/pack_content.py --only characters` 或 `--max-mb 99999` 按需生成，
避免在仓库里再放一份 1.8GB 的重复资源。

| 域 | 文件 | 体积 | 说明 |
|---|---:|---:|---|
| characters | 239 | 1.67 GB | 24 名棋子模型/LOD/立绘/人物文案 |
| themes | 152 | 70.7 MB | 主题地表/天空/棋盘场景 |
| audio | 277 | 31.7 MB | BGM/SFX/语音 |
| pbr | 12 | 43.5 MB | PBR 素材 |
| loadscreen | 19 | 13.6 MB | 每主题 3 张加载插画 |
| ui | 10 | 8.5 MB | 主题/字体/图标 |
| gameplay-data | 3 | 14 KB | 棋盘/点数/岔路决斗配置 |
| dice | 1 | 61 KB | 骰子音效 |
| equipment | 0 | 0 | v0.1 由代码与配置驱动，预留域 |
| **合计** | **713** | **1.84 GB** | 与 `assets/` 一一覆盖 |

---

## 7. 已知边界

1. `equipment / talents / weapons` 目前没有独立资源，由代码与 `game_config.json` 驱动；
   内容包清单已预留域，后续可直接增量。
2. `assets/modes/party/sounds/amb_leiyu.wav` 是历史差异文件，当前未被引用；保留用于回退。
3. 通过编辑器/命令行运行时，桌面存档目录跟随 Godot 可执行文件的 `saves/`；
   打包后跟随游戏 exe 的 `saves/`。这是宿主原有行为，本轮未改。
4. 截图使用 OpenGL Compatibility 渲染器，光照观感可能与 Forward+ 有细微差异。
5. 本轮没有修改任何玩法数值、美术资源或既有 UI 布局。
