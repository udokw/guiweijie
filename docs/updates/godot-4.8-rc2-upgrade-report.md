# 《归位·劫》Godot 4.3 → 4.8 RC2 升级报告

- 升级日期：2026-12-07
- 源版本：`4.3.stable.official.77dcf97d8`（`G:\AI\tools\godot43\Godot_v4.3-stable_win64.exe`，保持不动）
- 目标版本：`4.8.rc2.official.5ba7e0ac4`（`G:\AI\tools\godot48\Godot_v4.8-rc2_win64.exe`）
- 结论：**Windows 桌面链路升级完成并通过全部验收**；Android/iOS 未做导出（AAR 实际可得，插件与签名链路列为后续待办）。
- 约束遵守：未修改任何玩法数值与美术资源；仅新增 2 处渲染兼容参数（见 §6）。

---

## 1. 工具与模板安装

| 项目 | 路径 / 结果 |
|---|---|
| 4.8 RC2 编辑器 | 解压自 `G:\Download\Godot_v4.8-rc2_win64.exe.zip` → `G:\AI\tools\godot48\` |
| 导出模板 | `https://downloads.godotengine.org/?version=4.8&flavor=rc2&slug=export_templates.tpz`（1,351,007,815 B）→ `%APPDATA%\Godot\export_templates\4.8.rc2`（`version.txt=4.8.rc2`） |
| Windows 模板 | `windows_debug_x86_64.exe` / `windows_release_x86_64.exe` 等齐全 |
| Android 模板 | `android_debug.apk` / `android_release.apk` / `android_source.zip` 齐全 |
| iOS 模板 | `ios.zip` 存在（但 Windows 无法导出 iOS） |
| 4.3 编辑器/启动器 | 未改动，回退入口持续可用 |

> 无头运行注意：Godot 的 GUI 可执行文件在 PowerShell 中用 `&` 调用不会阻塞。本次统一用 `Start-Process -Wait -PassThru` 运行，否则进程会被提前结束、日志只有引擎横幅。

---

## 2. 备份与回退基线

- 冷备份目录：`G:\AI\GuiWeiJie_backup_4.3`
- 备份命令：`robocopy "G:\AI\GuiWeiJie" "G:\AI\GuiWeiJie_backup_4.3" /MIR /COPY:DAT /DCOPY:T /R:1 /W:1`
- 备份后校验：文件数与总字节一致、`project.godot` / `export_presets.cfg` 哈希一致、可正常读取。

**重要说明（并发写入）**：升级过程中检测到外部会话并发新增了 `assets/brand/**`（19 个品牌图标/横幅，保留原 mtime 写入，非本次升级产生）。为保证回退基线正确，已重建回退副本并做哈希校验：

- 回退副本已撤销升级改动（`project.godot` 版本字串、2 处 Glow 兼容参数），并移除 4.8 专属产物（`.uid`、`.godot` 缓存、`build/`、4.8 截图）。
- 用升级前快照 `snapshot_pre.json` 逐文件 SHA256 校验结果：
  - `GDSCRIPT`：27/27 一致
  - `CONFIG`：2/2 一致（`project.godot`、`export_presets.cfg`）
  - `ASSETS`：720/720 一致
  - 合计 **0 缺失、0 不一致**
- 另保留升级后整库镜像：`G:\AI\GuiWeiJie_backup_4.3_mirror_1732`（可选，占空间，可删）。

---

## 3. 迁移步骤与命令

| 步骤 | 命令（4.8） | 结果 |
|---|---|---|
| 资源导入 | `Godot_v4.8-rc2_win64.exe --headless --path G:\AI\GuiWeiJie --import` | exit 0；生成 31 个 `*.uid`；资源重导入 |
| 编辑器扫描 | `... --headless --path G:\AI\GuiWeiJie --editor --quit --verbose` | exit 0；无 SCRIPT ERROR / ERROR |
| 骑士验收 | `... --headless --mode=knight --auto --fast --auto-quit --no-loading --log-file ...` | `over=true` |
| 决斗验收 | `... --headless --mode=party --autoplay --autoplay-theme=leiyu --quit-after=120 --log-file ...` | `SMOKE_QUIT after=120.0s` |
| 切换自检 | `... --headless --selftest-switch --no-loading --log-file ...` | `modes=1/cameras=1`，菜单归零 |
| 骑士截图 | `... --mode=knight --shot=<png> --shot-delay=15 --shot-frames=30 --no-loading` | 1280×720 |
| 决斗截图 | `... --mode=party --shots --shot-prefix=post48_ --no-loading` | 序列截图 |
| Windows 导出 | `... --headless --path G:\AI\GuiWeiJie --export-release "Windows Standard 2048" "G:\AI\GuiWeiJie\build\KnightChess_2048_Standard.exe"` | exe + pck 成功 |

> 导出时预设名含空格，`Start-Process` 的 `-ArgumentList` 数组会被拆词，需把整条参数作为带引号的字符串传入。

---

## 4. 自动改写 vs 手工改动

| 类别 | 内容 |
|---|---|
| 自动生成 | 31 个 `*.uid`（27 个 `.gd` + 1 `.gdshader` + 3 个工具 `.gd`）；新资源的 `.import`；`.godot` 缓存重建 |
| 自动改写 | **无**：本工程 6 个 `.tscn/.tres` 结构简单（仅挂脚本），4.8 导入后字节与结构均未变化 |
| 未按预期自动改写 | `config/features` 在无头 `--import` 与 `--editor --quit` 下**没有**从 `"4.3"` 变为 `"4.8"`（RC2 无头模式未触发版本迁移保存）。已手工置为 `PackedStringArray("4.8", "Mobile")`，仅元数据，不影响运行 |
| 手工改动（渲染兼容） | `src/modes/knight/Arena.gd` 与 `src/modes/party/Arena.gd` 各加 2 行：`glow_blend_mode = SOFTLIGHT`、`glow_levels/5 = 1.0`（原因见 §6） |
| 新增启动器 | `run_48.bat`（指向 4.8，独立于 4.3 的 `run.bat`） |

---

## 5. 无损核对（升级前 → 升级后）

| 对象 | 结果 |
|---|---|
| 原有 720 个内容资源 | SHA256 **全部一致**，0 改动 |
| 690 个 `.import` | **全部一致**（新增 19 个品牌图标 import 除外） |
| 27 个 `.gd` | 仅 2 个因 Glow 兼容参数被有意修改，其余 25 个哈希一致 |
| 6 个场景/资源 | 节点数、连接数、ext/sub resource、脚本挂载、材质计数**全部相等** |
| `export_presets.cfg` | 哈希一致（含 iOS 预设，未被改写） |

结论：**无节点、材质、脚本挂载、信号连接丢失**。

---

## 6. Glow 观感分析与量化

### 6.1 实际渲染后端（与任务前提的偏差）

`project.godot` 未设置 `rendering/renderer/rendering_method`，`config/features` 虽含 `"Mobile"`，但本机 4.3 与 4.8 实测均为 **Forward+（Vulkan）**，并非 Mobile 渲染器。因此“Mobile 下 Glow 重写”的路径在本工程未激活；但 Glow 默认值在 4.8 确有全局变化。

### 6.2 运行时默认值探针（4.3 vs 4.8）

| 属性 | 4.3 默认 | 4.8 默认 | 工程是否显式设置 |
|---|---|---|---|
| `glow_intensity` | 0.8 | 0.3 | 是（主题值 × 0.32） |
| `glow_blend_mode` | **2 = SOFTLIGHT** | **1 = SCREEN** | **否（关键差异）** |
| `glow_levels` | `[-,0,0,1,0,1,0]` | `[-,0,0.8,0.4,0.1,0,0]` | 仅设 2/3/4；**未设 5** |
| `glow_strength` / `glow_hdr_threshold` | — | — | 是（0.9 / 1.15） |

4.8 把默认混合模式改为 SCREEN（更亮），并把 `glow_levels/5` 默认由 1 改为 0。工程恰好缺这两项，故做了最小兼容锁定（2 文件各 2 行）。

### 6.3 截图对比（同机 / 同机位 / 同主题）

![骑士 4.3 vs 4.8](godot-4.8-rc2-evidence/cmp_knight_43_vs_48.png)

![决斗 4.3 vs 4.8](godot-4.8-rc2-evidence/cmp_party_43_vs_48.png)

| 指标 | 骑士 4.3 | 骑士 4.8 | 决斗 4.3 | 决斗 4.8 |
|---|---|---|---|---|
| 平均亮度（0–255） | 158.784 | 158.264 (−0.33%) | 111.457 | 129.332 (+16.0%) |
| 亮度 P95 | 250 | 250 | 225 | 231 |
| 亮度 ≥250 像素占比 | 5.419% | 5.025% | 2.831% | 3.112% |
| 与 4.3 的 MAD | — | 2.728 | — | 21.225 |
| 差值 >24 的像素 | — | 1.727% | — | 31.386% |

**骑士**：亮度与泛光几乎不变（MAD 2.7），无过曝。
**决斗**：整帧看起来变亮，但经有符号差值分析判定为**全屏白色淡入遮罩的截图时刻差异**，不是场景过曝：

- 暗部（4.3 亮度 <60）抬升 **+22.4**，亮部（>200）仅 **+1.55** —— 典型白色叠加 `out = in·(1−a) + 255·a`，而非曝光/泛光乘性提亮。
- 顶部 HUD 同样被抬升（+19）——Environment 影响不到 CanvasLayer UI，进一步证明是屏幕级遮罩。
- 静态前菜单 MAD **1.245**、开局预览 MAD **0.4**，稳态画面一致。
- 决斗主题 `suzhou` 的 Glow 强度仅 `0.18 × 0.32 = 0.058`，泛光贡献可忽略。

**结论：不存在需要重做美术/调数值的过曝。** 决斗截图若要像素级对齐，应在淡入遮罩完全结束后再截图（或对齐淡入时长），而不是调 Glow。加入 Glow 兼容锁定后复测：决斗亮度 129.332 → 128.609（−0.72），进一步证明亮度差异并非 Glow 所致；该锁定仅作预防，覆盖未来高 Glow 主题。

---

## 7. iOS A12 最低性能限制

- `export_presets.cfg` 在升级前后**哈希完全一致**。
- iOS 预设保持 `capabilities/performance_a12=false`、`capabilities/performance_gaming_tier=false`。
- 即 4.8 RC2 未悄悄把现有预设改为启用 A12 限制，**支持设备范围不变**。（4.8 对“新建”iOS 预设的默认值可能不同，但现有显式值优先。）

---

## 8. Android / iOS 当前状态与待办

- Android 模板与 AAR 实际可得：`4.8.rc2` 的 `android_source.zip` 内含
  - `libs/release/godot-lib.template_release.aar`（101,309,479 B）
  - `libs/debug/godot-lib.template_debug.aar`（108,194,573 B）
- 现状：`tools/knight-update-plugin/KnightUpdate/libs/godot-lib.template_release.aar` 仍是 4.3 版本；本次**未**重建 Android 插件、未导出 Android（不在本次验收范围，且需 Gradle/签名链路）。
- 待办（4.8 正式版 AAR 到位后同样适用）：
  1. 从 `android_source.zip` 提取 4.8 的 release AAR，替换插件 `libs/`；
  2. 按 4.8 的 Android 构建模板升级 Gradle/AGP/compileSdk 配置；
  3. 重新构建 `KnightUpdate` / `KnightLan` 插件并验证 manifest；
  4. 生成 keystore 后执行 Android 导出与真机验证。
- iOS：Windows 无法导出，需 macOS + Xcode；本次未执行。

---

## 9. `Image.create()` 弃用清单（不阻塞）

游戏代码共 8 处（另 `tools/content_pack_selftest.gd:224` 有 1 处工具脚本）：

| # | 位置 |
|---|---|
| 1 | `src/modes/knight/SwordsmanPreview.gd:353` |
| 2 | `src/modes/knight/SwordsmanRig.gd:37` |
| 3 | `src/modes/knight/SwordsmanRig.gd:53` |
| 4 | `src/modes/knight/WorldBuilder.gd:794` |
| 5 | `src/modes/party/WorldBuilder.gd:790` |
| 6 | `src/modes/party/WorldBuilder.gd:3769` |
| 7 | `src/shared/pieces/PieceRig.gd:121` |
| 8 | `src/shared/pieces/PieceRig.gd:137` |

说明：4.8 RC2 的无头运行与 `--editor --quit --verbose` 扫描日志中**未复现**弃用告警文本；上述为源码调用点清单，后续可统一改为 `Image.create_empty()`。

---

## 10. 验收结果

| 验收项 | 结果 |
|---|---|
| 骑士自动对局（4.8 无头） | `AUTO_MATCH turns=281 winner=1 over=true`；SCRIPT ERROR **0** / ERROR **0** / WARNING **0** |
| 岔路决斗 autoplay（4.8 无头，120s） | `SMOKE_QUIT after=120.0s`；SCRIPT ERROR **0** / ERROR **0** / WARNING **0**；决斗回合正常推进 |
| 模式切换自检 | 骑士 `modes=1 cameras=1`；决斗 `modes=1 cameras=1`；返回菜单 `modes=0 ui=true`；BGM 单实例 |
| 4.3 基线噪音对比 | 骑士 dummy 渲染噪音 10,533 条；4.8 为 **0**（4.8 修复了 dummy 渲染器 mesh 空指针告警） |
| 两模式窗口截图 | 已产出并与 4.3 并排比对（§6.3） |
| Windows 导出 | `build/KnightChess_2048_Standard.exe`（104,452,608 B）+ `.pck`（291,799,188 B） |
| 导出程序实际启动 | 窗口标题「归位·劫」；`--mode=knight --quit-after=8` 正常退出 0；另用 5 秒窗口存活检查确认可见窗口 |

---

## 11. 4.8 下的启动方式

- 双击 `G:\AI\GuiWeiJie\run_48.bat`；
- 或命令行：
  ```
  "G:\AI\tools\godot48\Godot_v4.8-rc2_win64.exe" --path "G:\AI\GuiWeiJie"
  ```
- 编辑器：用 4.8 RC2 打开 `G:\AI\GuiWeiJie\project.godot` 后按 F5。
- 自动化/无头需用 `Start-Process -Wait`（见 §3 注意）。
- 4.3 的 `run.bat`、`launch.bat`、`paths.cfg` **未改动**。

---

## 12. 回退步骤（4.8 → 4.3）

1. 关闭所有 Godot 4.8 进程。
2. 将回退基线覆盖回工程（任选其一）：
   ```
   robocopy "G:\AI\GuiWeiJie_backup_4.3" "G:\AI\GuiWeiJie" /MIR /COPY:DAT /DCOPY:T /R:1 /W:1
   ```
   或把两目录改名互换。
3. 确认 `project.godot` 中 `config/features=PackedStringArray("4.3", "Mobile")`。
4. 双击 `run.bat`，或用 4.3 编辑器打开；首次打开会重新生成 `.godot` 缓存（回退副本已移除 4.8 缓存）。
5. 回退副本已按升级前快照校验：27 脚本 / 2 配置 / 720 资源全部字节一致。

> 回退副本中保留了并发新增的 `assets/brand/**`（不属于升级改动，删除会破坏用户美术），4.3 打开时不受影响。

---

## 13. 已知问题与风险

1. **导出贴图缺失（既有问题，非 4.8 引入）**
   启动导出程序时 stderr 出现 `ERROR: No loader found for resource: .../final_swordsman_hy3d_0.png` 等。原因是 `export_presets.cfg` 的 `exclude_filter` 含 `assets/shared/pieces/*/gen/*_?.png`，把 GLB 外链贴图排除了。该预设升级前后未变，4.3 导出同样会命中。修复：删除该排除规则或显式 include；本次未改，避免扩大改动面。
2. **`config/features` 仍含 `"Mobile"`，但运行时是 Forward+**
   两版本行为一致（无 `rendering_method` 覆盖）。若确需 Mobile 渲染器，应显式设置 `rendering/renderer/rendering_method.mobile="mobile"` 并重新验收，不能仅靠 features 字串。
3. **决斗截图淡入遮罩**
   属截图时机问题，非渲染回归；稳态像素对齐需延后截图或对齐淡入时长。
4. **RC 版本风险**
   4.8 RC2 为非正式版；正式版发布后建议重跑 §3 验收与 §12 回退校验，并补齐 Android/iOS。

---

## 14. 证据清单

- `docs/updates/godot-4.8-rc2-evidence/`
  - `cmp_knight_43_vs_48.png`、`cmp_party_43_vs_48.png`、`cmp_party_menu_43_vs_48.png`
  - `knight43.png`、`party43_board.png`、`48_knight.png`、`48_party_board.png`
  - `summary_metrics.txt`、`diff_pre_final.txt`
  - `final_knight48.log`、`final_party48.log`、`final_switch48.log`
  - `import48.log`、`export48.log`
- 工程外工作目录：`G:\AI\GuiWeiJie_upgrade_evidence\`（含完整快照 JSON、探针脚本、全量日志、导出程序启动日志）
