# 三款 Q 版主题地图 · 任务清单

> 依据 `spec.md` 执行。每完成一项即更新 TodoWrite，未完成不得回报。

## T1 场景美术（WorldBuilder.gd）
- [x] `build()` 分发新增 `sakura / camp / windmill`
- [x] 新增 `_sakura()`：樱树、鸟居、木町屋、纸灯、落樱动画
- [x] 新增 `_camp()`：帐篷、篝火、松林、萤火、夜山
- [x] 新增 `_windmill()`：风车（叶片旋转）、谷仓、草垛、栅栏、麦田
- [x] 三套场景不压棋盘、不动默认相机方位，随机种子固定

## T2 棋盘与环境（Arena.gd）
- [x] `THEMES` 追加三套完整主题字典
- [x] `PLATFORM_EXT` 追加 600 / 660 / 640
- [x] `event_fx()` 追加三个独占事件视觉
- [x] 确认 `set_theme` 能正常换色、无缺失键

## T3 规则与事件接入（Main.gd）
- [x] 事件标题/颜色/符号/主题映射追加三条
- [x] `THEME_LABELS`、`THEME_WEATHER`、`THEME_ACCENT`、`THEME_RULE_TEXT`、`THEME_PITCH` 追加
- [x] `_fit_camera()` 追加三套取景
- [x] `_theme_settle()` 实现樱花 +2 与营地护盾
- [x] `_advance()` 实现风车出基地第 3 格
- [x] `_trigger_event()` 实现樱吹雪 / 萤火引路 / 风车疾风
- [x] `_amb_streams` 追加三条环境音
- [x] 自检函数补充三套断言与环境音检查

## T4 UI 文案（Hud.gd）
- [x] `THEME_IDS / THEME_NAMES / THEME_SHORT` 追加
- [x] `HELP_THEME_RULES` 追加三条（顺序与名称一致）
- [x] `HELP_EVENTS` 追加三条
- [x] 帮助页事件计数更新为 29

## T5 音效（Sfx.gd + gen_audio.py）
- [x] `hit_sakura / hit_camp / hit_windmill` 配方
- [x] `ev_sakura_drift / ev_firefly_guide / ev_mill_gale` 配方
- [x] `gen_audio.py` 新增三条环境音生成器
- [x] 生成并导入 `amb_sakura.wav / amb_camp.wav / amb_windmill.wav`
- [x] 恢复被误覆盖的基础 amb 文件

## T6 验证与清理
- [x] `--headless --import`
- [x] `--selftest-rules`
- [x] `--selftest-audio`
- [x] `--selftest-events`
- [x] `--theme=sakura --auto` 日志确认规则触发
- [x] `--theme=camp --auto` 日志确认规则触发
- [x] `--theme=windmill --auto` 日志确认规则触发
- [x] 清理临时日志/截图
- [x] 最终回报
