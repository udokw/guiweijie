# 雷域（骑士飞行棋3） · 增量内容更新架构（v1）

> 适用范围：Windows / Steam / Android / iOS。
> 目标：主题资源、道具与技能定义、数值配置可以走增量内容包更新，不再每次重下整包；
> 同时把「必须走完整包」的边界写死，避免后期整体重做。
>
> 本文是架构与规则文档；最小可行骨架已落在 `src/content/ContentPacks.gd`，
> 验证记录在 `docs/updates/verification/`。
> 现有 `src/Update.gd`（小飞机网盘整包更新）保留，负责完整包；本文内容包负责增量内容。

## 1. 一句话结论

- **数据与原始资源**（JSON、PNG/WEBP/JPG、OGG/MP3/WAV、GLB、字体）可以进增量包。
- **任何可执行逻辑**（GDScript、PCK、DLL/SO、原生插件、场景/着色器）只能走完整包或商店更新。
- 客户端只负责「解释数据」，内容包不携带行为代码；新玩法如果需要新行为，必须发新客户端。
- iOS 只允许下载数据与资源，不能下载可执行代码；因此内容包必须保持纯数据。
- Steam 用 SteamPipe depot 做差分；站外增量包只用于运营数据，不承担可执行内容。

## 2. 内容热更 / 逻辑热更规则（写死）

### 2.1 可以进增量包

| 类别 | 例子 | 格式约束 |
| --- | --- | --- |
| 数值配置 | HP/攻击/伤害上下限、商店价格、AI 权重、回合数 | JSON，按 merge patch 叠加 |
| 道具定义 | 名称、描述、价格、类型、数值、图标引用 | JSON + 原始图片 |
| 技能/角色定义 | 名称、描述、数值、颜色、语音引用 | JSON；行为仍由客户端 effect id 解释 |
| 主题参数 | 天空、光照、雾、石材颜色、cell_shape | JSON |
| 主题资源 | 天空贴图、地面/建筑贴图、环境音、BGM | PNG/WEBP/JPG、OGG/MP3/WAV |
| 3D 资源 | 棋子/道具 GLB（不带动画脚本） | GLB/glTF |
| 文本/本地化 | 名称、描述、提示文案 | JSON/CSV |
| 图标/缩略图 | 道具图标、主题预览图 | PNG/WEBP |

### 2.2 必须走完整包

| 类别 | 原因 |
| --- | --- |
| `.gd` / `.pck` / `.dll` / `.so` / `.dylib` | 可执行代码；iOS 明确禁止下载 |
| `.tscn` / `.tres` / `.gdshader` | 场景、资源编排与着色器属于程序内容，跨版本兼容不可控 |
| 新增 effect 类型 / 新规则分支 | 需要客户端代码解释；内容包只能改参数 |
| 原生插件、SDK、权限、Manifest | 必须走商店或安装包 |
| 资源导入设置（压缩、mipmap、采样） | `.import` 与引擎版本绑定，不跨包替换 |
| 引擎版本升级 | 只能完整包 |

### 2.3 判定规则

1. 内容包内出现上述禁止扩展名 → 整包拒绝，不是「跳过该文件」。
2. 新道具/新技能可以只加数据；但 `effect`/`type` 必须是客户端已实现的枚举。
3. 需要新枚举值时，先在客户端版本中加入空实现与兼容分支，再发内容包。
4. 主题只能覆盖客户端已存在的 theme id；新增主题 id 需要客户端有对应构建逻辑。

## 3. 各平台边界

### Windows（含 Steam）

- 安装目录可能只读（Program Files），可写目录统一用 `user://content`。
- 开发/绿色版可读 exe 同级 `content/`，方便策划直接替换验证。
- 站外更新：下载签名 zip → 解压到 `user://content/packs/<id>/<version>` → 校验 → 写 `state.json` 激活。
- Steam：二进制与基础资源放主 depot；可选内容包放独立 depot（或 DLC depot），由 SteamPipe 做文件级差分。
  运营级热更不要依赖 Steam 客户端逐用户下载私有 CDN 包，Steam 只负责版本分发。
- 不建议在 Program Files 内直接改文件；Steam 会校验/覆盖。

### Android

- AAB 发布时可用 Play Asset Delivery：
  - install-time：基础资源，随安装下发；
  - fast-follow：安装后自动下载，但仍绑定 app 版本；
  - on-demand：进游戏后按需下载。
- PAD 资产包**不能脱离 app 版本单独更新**；需要不发版的热更时，走自有 CDN 的签名内容包到 `user://content`。
- APK 外置资源目录不可依赖；统一写 `user://content`。
- 下载失败必须能回退到内置 `res://` 基线。

### iOS

- App Store 禁止下载可执行代码；内容包只能是数据与资源。
- 不允许把 GDScript、WASM、Lua 等可执行脚本放进包内。
- 内容更新不能改变 App 的主要用途；审核可能要求说明「仅数据/美术资源更新」。
- 建议：
  - 内置完整可玩基线；
  - 远程包只做数值、文案、主题、道具/技能参数；
  - 提供 `min_client` 与服务器开关，审核期间可关闭远程内容；
  - 不在包内做绕过审核的入口或隐藏功能。

### Steam

- 用 SteamPipe 的 depot 差分，不给玩家发 zip 让他手动覆盖。
- 内容 depot 与程序 depot 分开，减少更新体积。
- 上传流程：`steamcmd +run_app_build <app_build.vdf>`；先 beta 分支验证，再 SetLive。
- 站外 CDN 只服务运营数据；不要从 Steam 游戏内下载可执行文件。

## 4. 内容目录结构

运行时可扫描三个根（按顺序）：

```
<exe_dir>/content      # 绿色版 / Steam depot（只读）
user://content         # 下载安装目录（可写）
res://content          # 工程内开发/兜底（导出时打进 pck）
```

包目录：

```
content/
  packs/
    leiyu.core.data/
      1.0.1/
        pack.json
        data/
          board.json             # 对 res://assets/data/board.json 的 merge patch
          items.json             # 道具名称/描述/颜色/池/权重
          skills.json            # 按 id 覆盖职业技能展示字段
        themes/
          dusk/
            theme.json           # 主题参数 patch
            sky.png              # 原始天空贴图（不走 .import）
  state.json                     # 激活版本/回滚钉版本
  revoked.json                   # 下架清单（id + 可选 version）
```

### 4.1 加载顺序与优先级

1. 内置基线：`res://assets/data/*.json`、`Arena.THEMES`、`Main.ITEM_*`、`SkillKit.LIST`。
2. 内容包按 `priority` 从小到大叠加，同 `priority` 按 `id`、版本排序。
3. 同一逻辑路径后加载者覆盖前者。
4. JSON 一律 merge patch：对象递归合并，`null` 删除键，数组整体替换。
5. 同一 `pack id` 只激活一个版本；`state.json` 可钉住旧版本用于回滚。

### 4.2 缺包 / 坏包时的降级

| 情况 | 行为 |
| --- | --- |
| 没有内容包 | 完全使用 `res://` 基线，游戏可玩 |
| 包 manifest 非法 | 整包拒绝，记录 rejected，不影响其他包 |
| 文件 hash 不符 | 整包拒绝，保留上一有效版本 |
| min_client 不满足 | 整包拒绝，提示更新客户端 |
| 主题贴图缺失 | 回退到原 `res://` 贴图或程序化天空 |
| JSON 字段缺失 | 读取方保留默认值；未知字段忽略 |
| 道具/技能 id 不存在 | 不生成，不影响已有内容 |

## 5. manifest 规范

`pack.json` 示例：

```json
{
  "format": 1,
  "game": "leiyu",
  "id": "leiyu.core.data",
  "name": "雷域核心数据",
  "type": "content",
  "version": "1.0.1",
  "min_client": "1.1.1",
  "max_client": "",
  "priority": 50,
  "depends_on": [
    {"id": "leiyu.core.base", "min_version": "1.0.0"}
  ],
  "created_at": "2026-12-07T00:00:00Z",
  "files": [
    {"path": "data/game_config.json", "size": 1234, "sha256": "..."}
  ],
  "signature": {
    "alg": "hmac-sha256",
    "key_id": "content-demo-2026",
    "value": "..."
  }
}
```

字段规则：

| 字段 | 规则 |
| --- | --- |
| `format` | 内容格式版本，当前 1；不兼容时整包拒绝 |
| `game` | 必须是 `leiyu`，防止跨游戏误装 |
| `id` | 稳定包 ID，建议 `<game>.<domain>.<name>`；同 ID 只能一个激活版本 |
| `version` | `x.y.z`（1-4 段数字）；同一 ID 取最高有效版本 |
| `min_client` / `max_client` | 客户端版本门槛；不满足整包拒绝 |
| `priority` | 覆盖顺序；数值越大越后覆盖 |
| `depends_on` | 依赖包及最低版本；缺依赖整包拒绝 |
| `files` | 每个文件必须有 `path`、`size`、`sha256`；路径不允许 `..`/绝对路径 |
| `signature` | 生产环境应为非对称签名；当前骨架为 HMAC 防篡改演示，见风险章 |

### 5.1 版本号规范

- 客户端：`application/config/version`，当前 `1.1.1`。
- 内容包：独立语义化版本，不改客户端版本号。
- 兼容判定：`min_client <= client <= max_client`（`max_client` 为空表示不设上限）。
- 内容 schema 变更必须提升 `format`，旧客户端拒绝而不是猜。

### 5.2 下架旧包

- 服务端下发 `revoked.json`：

```json
{"revoked": [{"id": "leiyu.core.data", "version": "1.0.1"}, {"id": "leiyu.old.theme"}]}
```

- 本地加载器也读取各 root 下的 `revoked.json`。
- `version` 省略表示下架该 ID 全部版本。
- 已安装的旧包不会删除文件，但扫描时被跳过；`state.json` 钉住的版本若被下架，回退到最高有效版本。

### 5.3 强制更新

- 强制更新是**客户端**策略，不放在单个内容包里。
- 服务端 `catalog.json` 提供 `client.min`、`client.latest`、`packs[].mandatory`。
- 客户端版本低于 `client.min` 时，禁止进入联机/新内容，提示走完整包更新。
- 内容包 `min_client` 不满足时只拒绝该包，不强制全量更新。

## 6. 下载 / 安装 / 回滚流程

```
检查 catalog.json
  → 对比本地 state.json 与已安装版本
  → 选择目标包（含依赖）
  → 下载到临时文件 .part
  → 校验 size + sha256 + 签名 + min_client
  → 解压到 user://content/packs/<id>/<new_version>.tmp
  → 整目录 rename 为 <new_version>（原子切换）
  → 写 state.json 的 active[id] = <new_version>
  → 重新 scan + 自检（读关键 JSON/主题贴图）
  → 成功：保留上一版本 N-1；失败：state 回退到旧版本
```

- 安装过程不覆盖正在使用的文件；先写新目录再切状态。
- 启动时若新包加载失败，自动回退到上一有效版本（骨架已支持按 `state.json` 钉版本与扫描拒绝坏包）。
- 建议保留最近 2 个版本，磁盘不足时清理更旧版本。
- 回滚入口：`ContentPacks.rollback(pack_id)`；生产环境可加「连续崩溃 N 次自动回滚」看门狗。

## 7. 骨架实现（本项目）

新增文件：

- `src/content/ContentPacks.gd`：扫描、校验、merge patch、主题资源解析、安装、回滚。
- `tools/content_pack_selftest.gd`：基线/安装/重启验证/坏包回退验证。

最小接入（只动加载层，不重排场景/UI/玩法）：

- `src/Main.gd`
  - `_load_data()` 改为 `ContentPacks.read_json_with_patch("data/board.json", ...)`；
  - `_ready()` 中 `ensure_ready()` + `_apply_content_defs()`；
  - 道具常量 `ITEM_NAMES/ITEM_DESC/ITEM_COLORS/ITEM_POOL/THEME_ITEM/ITEM_WEIGHTS` 由
    `const` 改为 `var`，由 `data/items.json` 覆盖；
  - 新增 `--content-report` 启动参数，只用于验证，正常游戏不触发。
- `src/SkillKit.gd`
  - `LIST` 由 `const` 改为 `static var`；
  - 新增 `apply_content(rows)`，按 `id` 合并技能展示字段。
- `src/Arena.gd`
  - `THEMES` 由 `const` 改为 `static var`；
  - `build()` 开头调用 `ContentPacks.apply_theme_overrides(THEMES)`；
  - 两处天空加载改为 `resolve_theme_asset` + `load_texture_path`，支持包内原始 PNG。
- `src/Hud.gd`
  - 只把 `ITEM_INFO/THEME_IDS/THEME_NAMES/THEME_SHORT` 由 `const` 改为 `var`；
  - `_ready()` 开头按 `data/items.json` 覆盖道具展示文案/颜色；
  - 不触碰布局、动画、页面结构。

未改动：`WorldBuilder.gd`、`Arena.gd` 的场景构建逻辑（只改主题字典与天空加载两行）、
`Hud` 布局与交互、联机、存档、玩法结算。

> 说明：`src/Update.gd` 仍负责完整包下载；内容包不替代它，而是把
> 「主题/道具/技能/数值」从整包更新里分流出来。

## 8. 验证记录

验证目录：`docs/updates/verification/`

| 日志 | 内容 |
| --- | --- |
| `01-reset.log` | 清理演示包，基线无激活包 |
| `02-game-baseline.log` | 真实游戏进程读取基线：pt01_x=-561.15、boost=加速、jianke=青锋破阵、theme_ambient=0.24 |
| `03-install.log` | 安装 `leiyu.content.demo@1.0.1` 成功 |
| `04-game-after-restart.log` | 重启真实游戏进程后读到新内容：pt01_x=-1234.5、boost=加速·改、jianke=青锋破阵·改、theme_ambient=0.99、主题贴图 4x4@ff00ff |
| `05-selftest-verify.log` | 独立进程校验数值/道具/技能/主题/贴图全部生效 |
| `06-install-bad.log` | 写入 hash 错误的 9.9.9 坏包 |
| `07-fallback.log` | 坏包被拒绝，仍激活 1.0.1，旧内容继续生效 |

复现命令（cwd 为工程根）：

```powershell
godot --headless --path . --script tools/content_pack_selftest.gd -- --stage=reset
godot --headless --path . -- --content-report
godot --headless --path . --script tools/content_pack_selftest.gd -- --stage=install
godot --headless --path . -- --content-report
godot --headless --path . --script tools/content_pack_selftest.gd -- --stage=verify
godot --headless --path . --script tools/content_pack_selftest.gd -- --stage=install_bad
godot --headless --path . --script tools/content_pack_selftest.gd -- --stage=verify_fallback
```

## 9. 风险清单

| 风险 | 影响 | 缓解 |
| --- | --- | --- |
| iOS 审核认为在下载可执行内容 | 拒审/下架 | 包内只允许数据与原始资源；禁止脚本/WASM/插件；内置完整基线；审核期可关远程内容 |
| Steam 更新器覆盖/校验冲突 | 玩家文件被覆盖、启动失败 | 站外包写 `user://content`，不写安装目录；Steam 内容走独立 depot |
| 资源格式兼容 | 新包贴图在旧客户端导入失败 | 只发原始 PNG/WEBP/JPG/OGG；不使用 `.import`/`.tres`；客户端按扩展名加载 |
| 包体膨胀 | 下载慢、磁盘占用 | 拆分核心/主题/语音包；只发变更文件；压缩；保留 N-1；CDN 缓存 |
| 玩家本地篡改 | 数值作弊、联机不公平 | 联机以服务端为准；客户端只做表现；关键结算服务端复算；校验和上报 |
| 旧客户端连新内容 | 崩溃/显示错 | `min_client` 门槛；schema `format`；未知字段忽略；新 effect 先发客户端 |
| 签名被绕过 | 恶意包注入 | 生产用非对称签名/平台校验；HTTPS + 服务端下发 catalog；不要依赖客户端 HMAC 密钥 |
| 包互相覆盖 | 内容错乱 | 同 ID 单版本；priority 明确；冲突检测与日志；依赖声明 |
| 下载中断/磁盘满 | 包损坏 | `.part` + 原子 rename；安装后二次校验；失败回退 |
| 回滚后存档不兼容 | 存档损坏 | 内容版本不直接改存档结构；需要时做存档迁移与双读 |

## 10. 落地顺序（避免后期重做）

### P0 规则与骨架（本次）

- 写死内容/逻辑边界、manifest、目录、优先级、降级规则。
- 落地 `ContentPacks` + 验证工具 + 两份工程接入。

### P1 数据外置

- 把 `game_config.json`、角色/技能展示字段、棋盘数值全部改为内容包可覆盖。
- 客户端只保留 effect/type 枚举解释器与默认值。
- CI 生成 `pack.json`、sha256、签名，产出可回滚的版本目录。

### P2 主题与资源包

- 主题参数与贴图改为包内相对路径；保留 `res://` 兜底。
- 建立主题预览/验收截图流程；资源格式只允许原始图片/音频/GLB。
- 主题包按主题拆分，玩家按需下载。

### P3 下载与运营

- 服务端 `catalog.json`：版本、依赖、强制更新、下架、灰度。
- 客户端安装器：断点续传、原子切换、N-1 保留、失败回滚、磁盘管理。
- 运营后台：发布/撤回/灰度/强制更新开关。

### P4 平台分发

- Windows：绿色版/安装版目录规范；Steam 独立内容 depot + beta 分支。
- Android：AAB + Play Asset Delivery 基础包；运营热更走 CDN 内容包。
- iOS：纯数据/资源远程包；审核说明与开关；内置完整基线。

### P5 长期治理

- 内容 schema 版本化与迁移脚本；旧客户端兼容矩阵。
- 联机服务端复算与反作弊；包校验遥测。
- 每季度做一次「旧客户端 + 新内容包」回归，防止兼容债累积。

> 关键原则：**内容包永远不携带行为，行为永远随客户端版本走。**
> 只要这条守住，后续加主题、道具、技能、数值都只是发数据包，不需要重做架构。
