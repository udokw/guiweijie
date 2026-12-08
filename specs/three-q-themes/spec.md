# 三款 Q 版世界观主题地图 · 规格说明

## 1. 目标

在现有 14 套主题基础上，新增 3 套与「12 职业 Q 版动漫角色」风格一致的主题地图，且必须真正接入对局，而不是只写配置：

| id | 主题名 | 场景 | 定位 |
|---|---|---|---|
| `sakura` | 樱花小镇 | 城中·春 | 粉白木町、鸟居、纸灯、落樱 |
| `camp` | 星辉营地 | 野外·夜 | 蓝绿夜色、帐篷、篝火、松林、萤火 |
| `windmill` | 风车麦田 | 野外·昼 | 金绿麦浪、风车、谷仓、栅栏、草垛 |

每套必须配齐：场景美术、棋盘材质配色、主题特殊规则、主题独占事件、天灾池、环境音乐、材质命中音、镜头取景、帮助说明，并通过自检 + 真实 `--auto` 对局验证。

## 2. 设计定稿

### 2.1 樱花小镇 `sakura`
- 配色：窗外晴空蓝 + 樱粉雾 `#FFE3EC`；石铺 `#E8DCD6`；木色 `#6A4630`；樱色 `#FF9EC4`。
- 规则「落樱小径」：停稳在 8 的倍数格再前进 2 格。
- 独占事件「樱吹雪」`sakura_drift`：所有对手在场棋子后退 1 格；己方最领先的一枚在场棋子前进 1 格（到终点边界可完成）。
- 天灾池：`storm / tornado / aurora / starlight / meteor / goldwind`。
- 环境音 `amb_sakura.wav`：春风 + 花瓣沙沙 + 远处风铃。
- 命中音 `hit_sakura`：木地板闷响 + 清脆风铃。
- 取景：fov 40、俯角 22°、距离 3400、目标 y≈70。
- 平台外扩 `600`。

### 2.2 星辉营地 `camp`
- 配色：夜空 `#0E1A2E`、雾 `#1A2C40`、松林 `#1E3A2A`、篝火暖光 `#FFB46B`、萤火 `#BFF0A0`。
- 规则「篝火庇护」：停稳在 6 的倍数格获得一层护盾（已有护盾不重复叠加）。
- 独占事件「萤火引路」`firefly_guide`：己方最领先的一枚在场棋子前进 3 格（到终点边界可完成）。
- 天灾池：`starlight / aurora / meteor / storm / tornado / geyser`。
- 环境音 `amb_camp.wav`：夜虫 + 篝火噼啪 + 林间风。
- 命中音 `hit_camp`：泥土/木桩闷响 + 火星爆裂。
- 取景：fov 40、俯角 27°、距离 3400、目标 y≈100（给星空留画面）。
- 平台外扩 `660`。

### 2.3 风车麦田 `windmill`
- 配色：晴空 `#6FA8D8`、麦金 `#E8D8A8` / `#9AA84E`、木仓 `#5A3E26`、风车叶 `#FFE066`。
- 规则「顺风起步」：棋子从基地出发直接落在第 3 格（逻辑格索引 2）。
- 独占事件「风车疾风」`mill_gale`：随机 2 枚己方在场棋子各前进 2 格（到终点边界可完成）。
- 天灾池：`storm / tornado / goldwind / aurora / starlight / meteor`。
- 环境音 `amb_windmill.wav`：麦浪风声 + 风车吱呀 + 鸟鸣。
- 命中音 `hit_windmill`：木结构吱呀 + 麦秆沙沙。
- 取景：fov 40、俯角 24°、距离 3400、目标 y≈80。
- 平台外扩 `640`。

## 3. 精确改动清单

### 3.1 `src/Arena.gd`
1. `THEMES`（`iceland` 条目之后，约 L341）追加 `sakura` / `camp` / `windmill` 三个完整主题字典。
   - 必须包含现有直接索引的所有键：`scene, sky, sky_energy, ambient, exposure, saturation, glow, sun_color, sun_energy, sun_rot, fill_color, fill_energy, fog_color, fog_energy, fog_density, center_color, center_energy, stone_a, stone_b, stone_dark, deck, tint_a, tint_b, tint_dark, tint_deck, gold, gold_em, chevron, chevron_em, trim, motes, ground, soil, wood, leaf_a, leaf_b, leaf_c, water, hill, fog_tint`，并补 `realistic: true, volumetric, ssr: false, cell_shape, nature: true, path_a, path_b`。
   - `sky` 为空字符串，使用程序化天空的 `sky_top/sky_horizon/ground_horizon/ground_bottom`。
2. `PLATFORM_EXT`（L1192）追加 `"sakura": 600.0, "camp": 660.0, "windmill": 640.0`。
3. `event_fx()`（L4993 的 `match id`）追加：
   - `"sakura_drift"`：`_fx_wind(g,color,26)` + `_fx_stars(g,color,14)` + `_fx_runes(g,color,42.0,6)`。
   - `"firefly_guide"`：`_fx_stars(g,color,20)` + `_fx_spiral(g,color,12,50.0,110.0,true)`。
   - `"mill_gale"`：`_fx_wind(g,color,30)` + `_shockwave(g,color,0.0,2.8,0.45)`。
4. `set_theme()` 不新增几何特例；夜空 `camp` 若画面偏暗，仅在 `set_theme`/`_build_environment` 中调高 `ambient/fill`（已写进主题字典，不写硬编码分支）。

### 3.2 `src/WorldBuilder.gd`
1. `build()`（L385 的 `match id`）追加：
   ```gdscript
   "sakura": _sakura()
   "camp": _camp()
   "windmill": _windmill()
   ```
2. 新增三个场景函数（放在 `_lujiazui()` 之后、`_mix_toward()` 之前），所有道具复用现有 helper，不新增贴图依赖：
   - `_sakura()`：草地/樱瓣地面 → 石铺广场与台沿 → 木町屋（`_box` 墙体 + `ROOF_CODE` 斜面瓦顶 + 木格窗）→ 鸟居（朱红立柱 + 横梁）→ 樱树（木干 + 3~5 团粉色球冠）→ 纸灯笼（`_glow`）→ 落樱（`_drift` 小片粉色面片，登记回收边界）→ 远景低丘。
   - `_camp()`：深色林地 → 土/木屑广场 → 三顶帐篷（`_cone` 顶 + 木杆 + `_torus` 门圈）→ 篝火（石圈 + 木柴 + `_glow` 火焰 + `_pulse`）→ 松林（`_night_tree` 或 `_cone` 层叠）→ 萤火（`_drift` 绿色微光球）→ 远山剪影。
   - `_windmill()`：麦田地面（`ground/ground` 贴图金色染色）→ 土路广场 → 风车塔（`_cyl` 塔身 + 木帽 + 4 叶，`_spin` 旋转）→ 谷仓（`_box` + 双坡顶 + 门）→ 草垛（`_cyl`）→ 木栅栏（`_box` 柱 + 横杆）→ 远丘。
   - 三套场景都使用 `rng.seed` 固定随机，保证每次一致；道具放在环道外、`_blocked(a)` 方向留空，避免压住棋盘与相机默认方位。

### 3.3 `src/Main.gd`
1. `EVENT_TITLES / EVENT_COLORS / EVENT_SYMBOLS`（L51-86）追加：
   - `"sakura_drift": "樱 吹 雪"`，`Color("ff9ec4")`，`"樱"`
   - `"firefly_guide": "萤 火 引 路"`，`Color("bff0a0")`，`"萤"`
   - `"mill_gale": "风 车 疾 风"`，`Color("ffe066")`，`"风"`
2. `THEME_EVENT`（L92）追加 `"sakura": "sakura_drift", "camp": "firefly_guide", "windmill": "mill_gale"`。
3. `THEME_LABELS`（L100）追加 `"sakura": "樱花小镇", "camp": "星辉营地", "windmill": "风车麦田"`。
4. `THEME_WEATHER`（L139）追加 2.1/2.2/2.3 的天灾池。
5. `THEME_ACCENT`（L247）追加 `sakura: ffa8c8, camp: bff0a0, windmill: ffe066`。
6. `THEME_RULE_TEXT`（L259）追加：
   - `"sakura": "落樱小径：停稳在 8 的倍数格再前进 2 格"`
   - `"camp": "篝火庇护：停稳在 6 的倍数格获得护盾"`
   - `"windmill": "顺风起步：出基地直接落在第 3 格"`
7. `THEME_PITCH`（L923）追加 `sakura: 22.0, camp: 27.0, windmill: 24.0`。
8. `_fit_camera()` 追加三个 `if theme_id == ...` 块：`fov=40`、`far=60000`、`cam_dist=3400.0*grow`、`cam_pitch=deg_to_rad(22/27/24)`、`cam_target.y=70/100/80`。
9. `_amb_streams`（L1188）追加三行 `load("res://assets/sounds/amb_sakura.wav")` 等。
10. `_theme_settle()`（L4181）：
    - 增加 `var shield_gain := false`；
    - `match` 追加：
      ```gdscript
      "sakura":
          if int(p["cell"]) > 0 and int(p["cell"]) % 8 == 0:
              reason = "落樱小径"
              delta = 2
      "camp":
          if int(p["cell"]) > 0 and int(p["cell"]) % 6 == 0 and not bool(p.get("shield", false)):
              reason = "篝火庇护"
              shield_gain = true
      ```
    - `reason == ""` 早退之后，若 `shield_gain`：设置 `p["shield"] = true`、`arena.add_shield(p["node"])`、`arena.piece_aura?`（用现有 `arena.add_shield` 即可）、`_log("场景规则 · 篝火庇护：%s %d 号获得护盾")`，然后 `return`（不位移）。
    - 其余主题仍走原 `p["cell"] = clamp(...) + _hop_to` 路径。
11. `_advance()` 出基地分支（约 L4116-4125）：把固定落点改为 `var exit_cell := 2 if theme_id == "windmill" else 1`，仅当 `rules_enabled` 时生效；写回 `p["cell"] = exit_cell` 并记录日志（风车主题日志写「顺风起步：出基地直接落在第 3 格」）。
12. `_trigger_event()` 的 `match id`（L6363 起）追加三个分支，逻辑按 2.1-2.3 实现；全部通过现有 `_event_move` / `_finish_piece` 收尾，并在末尾 `_event_banner` + `_log` 走原管线。
13. `_run_audio_selftest()` 的环境音检查列表（L3489）追加 `"sakura", "camp", "windmill"`。
14. `_run_rules_selftest()` 追加断言：
    - `sakura`：`p.lane=-1; p.cell=8; await _theme_settle(p)` → `cell == 10`。
    - `camp`：`p.shield=false; p.cell=12; await _theme_settle(p)` → `cell == 12 && p.shield == true`；再次调用不改变 `cell`。
    - `windmill`：`p.cell=-1; p.lane=-1; await _advance(p,0)` → `cell == 2`。

### 3.4 `src/Hud.gd`
1. `THEME_IDS` / `THEME_NAMES` / `THEME_SHORT`（L54-56）追加：
   - `"sakura"` / `"樱花小镇"` / `"樱花"`
   - `"camp"` / `"星辉营地"` / `"营地"`
   - `"windmill"` / `"风车麦田"` / `"麦田"`
2. `HELP_THEME_RULES`（L81）按相同顺序追加三条规则说明（与 Main 的 `THEME_RULE_TEXT` 文案一致）。
3. `HELP_EVENTS`（L116）追加三条事件说明。
4. 帮助页事件标题计数 `命运事件 · 16 种` 更新为 `命运事件 · 29 种`（新增 3 条后的实际数）。

### 3.5 `src/Sfx.gd`
1. `hit_iceland` 之后追加 `hit_sakura` / `hit_camp` / `hit_windmill`，每条 3 层、峰值在 -30~-1 dBFS：
   - `hit_sakura`：`tri` 木闷响 + `noise` 低频 + `metal` 风铃高频。
   - `hit_camp`：`sine` 低频土响 + `noise` 低通 + `scatter` 火星。
   - `hit_windmill`：`tri` 木吱呀 + `noise` 麦秆沙沙 + `sine` 低频。
2. `ev_basalt_echo` 之后追加 `ev_sakura_drift` / `ev_firefly_guide` / `ev_mill_gale`，每条 3 层、时长 1.0~1.5s，与现有独占事件同风格。

### 3.6 `tools/gen_audio.py`
1. 按现有 `amb_venice` / `amb_iceland` 生成器的写法，新增 3 个生成函数并注册到主流程：
   - `amb_sakura.wav`：轻柔风声 + 稀疏高频铃音 + 花瓣沙沙。
   - `amb_camp.wav`：夜虫鸣 + 篝火噼啪 + 林间低频风。
   - `amb_windmill.wav`：持续麦浪风 + 周期性风车吱呀 + 鸟鸣点缀。
2. 输出统一 `assets/sounds/amb_*.wav`，16-bit PCM、单声道、20~24 秒可无缝循环（与现有 amb 参数一致）。
3. 运行 `python tools\gen_audio.py` 后，仅保留新增三份 wav，基础 5 条 amb 与六主题 amb 若被覆盖必须 `git checkout --` 恢复，避免无关 diff。

## 4. 验证标准

1. 导入：`& $G --headless --import --path .` 无新报错。
2. 自检：`--selftest-rules` / `--selftest-audio` / `--selftest-events` 全部 OK。
3. 真实对局：分别执行
   - `--theme=sakura --auto`
   - `--theme=camp --auto`
   - `--theme=windmill --auto`
   日志中必须出现对应 `[log] 场景规则 · ...`（樱花在 8 倍数触发、营地在 6 倍数获得护盾、风车出基地落在第 3 格）。
4. 事件：扩展 `--selftest-events` 或在真实对局日志中确认三套独占事件可进轮盘、有标题/颜色/符号/`ev_*` 音效。
5. 帮助页：17 张地图名称、简称、规则行与 `HELP_THEME_RULES` 数量一致，无越界。
6. 清理临时日志与测试截图，不提交无关文件。

## 5. 不在本次范围
- 不新增玩家可选角色/职业（本次只做地图）。
- 不修改联机主机权威、快照、意图架构。
- 不重做已有 14 套主题。

## 6. 需要确认
请确认以上三套设计（尤其：樱花 8 倍数 +2、营地 6 倍数护盾、风车出基地第 3 格）。确认后按 `tasks.md` 执行。
