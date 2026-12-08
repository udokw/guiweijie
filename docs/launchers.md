# 启动器使用说明（验收 / 回归）

本目录新增了一套命令行启动器，覆盖「模式选择壳、两种模式直达、主题启动、无头跑局、固定窗口验收」六个场景。
所有 Godot 路径与工程路径只维护在 [paths.cfg](../paths.cfg)，其余脚本不再硬编码。

## 1. 脚本清单

| 文件 | 作用 | 双击可跑 |
|---|---|---|
| `launch.bat` | 带编号菜单的总入口，输入序号回车 | 是 |
| `run_menu.bat` | 场景 1：启动到模式选择壳（默认） | 是 |
| `run_knight.bat` | 场景 2：直接进骑士飞行棋（`--mode=knight`） | 是 |
| `run_party.bat` | 场景 3：直接进岔路决斗（`--mode=party`） | 是 |
| `run_theme.bat` | 场景 4：指定主题启动骑士（默认 `leiyu`） | 是 |
| `run_headless_knight.bat` | 场景 5：无头跑骑士，日志出结果 | 是 |
| `run_headless_party.bat` | 场景 6：无头跑岔路，日志出结果 | 是 |
| `run_720p.bat` | 场景 7：固定 1280×720 窗口启动（默认骑士） | 是 |
| `run_wide.bat` | 场景 8：固定 1600×900 宽屏窗口启动（默认骑士） | 是 |
| `paths.cfg` | 唯一路径配置：Godot 可执行文件 + 工程根目录 | - |
| `_launch_env.bat` | 内部：读取 `paths.cfg`、校验路径、创建日志目录 | 否 |
| `_run.bat` | 内部：统一执行 Godot、生成时间戳日志、失败留窗 | 否 |

> 旧入口 `run.bat` 保留为 **Godot 4.3 专用回退入口**（仍按旧行为直接启动 4.3）。
> 新版统一入口用 `launch.bat` / `run_menu.bat`，Godot 路径只读 `paths.cfg`（当前 4.8 RC2）。

所有直达脚本都会把 stdout / stderr 同时留在控制台和 `logs/<场景>_<时间戳>.log`，并在日志末尾追加
`[launcher] exit_code=...` 与完整命令行。失败时默认 `pause`，窗口不会一闪而过。

## 2. 路径只改一处

打开 [paths.cfg](../paths.cfg)：

```ini
# 当前版本：Godot 4.8 RC2
GODOT_EXE=G:\AI\tools\godot48\Godot_v4.8-rc2_win64.exe

# 回退 4.3：注释上一行，取消下一行注释，并把 ALLOW_VERSION_MISMATCH 改为 1
# GODOT_EXE=G:\AI\tools\godot43\Godot_v4.3-stable_win64.exe
ALLOW_VERSION_MISMATCH=0

# 工程根目录（必须包含 project.godot）
PROJECT_DIR=G:\AI\GuiWeiJie
```

换 Godot 版本、移动工程目录时只改这个文件。启动器会自检：

- `GODOT_EXE` 不存在：报「找不到 Godot 可执行文件」并给出实际路径。
- `PROJECT_DIR\project.godot` 不存在：报「工程路径无效」并给出实际路径。
- `logs\` 无法创建：报「无法创建日志目录」。
- **配置的 Godot 版本与工程版本不一致**：读取 `project.godot` 的 `config/features`，
  再从可执行文件名识别版本（如 `Godot_v4.8-rc2_win64.exe` → `4.8`）。
  不一致时明确报错并退出，不会静默用旧版本启动；只有 `ALLOW_VERSION_MISMATCH=1` 才继续并给出警告。
- 文件名无法识别版本：打印 `[WARN]` 并跳过版本检查。

自检失败会返回非 0 退出码并 `pause`，不会静默退出。

### 2.1 两个 Godot 版本与何时用哪个

| 版本 | 路径 | 用途 |
|---|---|---|
| **4.8 RC2（当前）** | `G:\AI\tools\godot48\Godot_v4.8-rc2_win64.exe` | 日常开发、验收、无头回归、截图。`paths.cfg` 默认指向这里 |
| 4.3 stable（回退） | `G:\AI\tools\godot43\Godot_v4.3-stable_win64.exe` | 复现旧版本行为、对照 4.3 下的历史结果 |

- 双击 `run_48.bat`：4.8 的旧式快捷入口，仍然可用。
- 双击 `run.bat`：4.3 专用回退入口，保持旧行为。
- 让整套启动器切到 4.3：按上面 `paths.cfg` 注释切换，并把 `ALLOW_VERSION_MISMATCH` 改成 `1`。
  工程 `project.godot` 当前已标记为 4.8；若要做完整的 4.3 回退，还需要把工程本身回退到 4.3，
  这不在启动器职责内。

## 3. 场景与命令行示例

以下命令都在工程根目录执行；双击脚本等价于不带参数运行。

| 场景 | 脚本 | 实际命令行示例 |
|---|---|---|
| 模式选择壳 | `run_menu.bat` | `run_menu.bat` |
| 骑士飞行棋 | `run_knight.bat` | `run_knight.bat` |
| 岔路决斗 | `run_party.bat` | `run_party.bat` |
| 指定主题（骑士） | `run_theme.bat` | `run_theme.bat suzhou` |
| 无头骑士 | `run_headless_knight.bat` | `run_headless_knight.bat` |
| 无头岔路 | `run_headless_party.bat` | `run_headless_party.bat` |
| 1280×720 窗口 | `run_720p.bat` | `run_720p.bat` / `run_720p.bat party` |
| 1600×900 宽屏 | `run_wide.bat` | `run_wide.bat` / `run_wide.bat party` |

启动器实际展开的 Godot 调用（`_run.bat` 统一拼接）：

```text
Godot_v4.8-rc2_win64.exe --path <PROJECT_DIR> <场景参数> --log-file <logs/场景_时间戳.log>
```

### 3.1 主题启动

工程里只有骑士模式解析 `--theme=`（见 `src/modes/knight/Main.gd` 的参数循环）。
可用主题 id（与 `src/modes/knight/Hud.gd` 的 `THEME_IDS` 一致）：

```text
cozy dusk frost ember jade void dune clock
suzhou taihe pingyao lujiazui venice iceland camp leiyu
```

示例：`run_theme.bat leiyu`、`run_theme.bat dusk`、`run_theme.bat suzhou`。
未知主题会被工程回退为 `dusk`，启动器不额外维护主题白名单。

**岔路决斗没有 `--theme=`**，主题只能通过自动局的 `--autoplay-theme=` 指定，
因此 `run_headless_party.bat` 支持 `AUTOPLAY_THEME` 环境变量；图形界面的岔路主题请在游戏内选择。

### 3.2 无头跑局

骑士（`src/modes/knight/Main.gd` 真实参数）：

```text
--headless --mode=knight --auto --fast --auto-quit --no-loading --cells=40 --quit-after=1800
```

- `--auto`：自动对局；`--fast`：加速动画；`--auto-quit`：分出胜负后退出。
- `--no-loading`：跳过加载遮罩；`--cells=40`：与正式盘一致的 40 格（回归默认值）。
- `--quit-after=` 由 autoload `src/shared/runtime/Smoke.gd` 按**游戏秒**计时。
  `--fast` 会把 `Engine.time_scale` 设为 6，所以默认 `1800` 游戏秒约等于 300 真实秒。

岔路（`src/modes/party/Game.gd` 真实参数）：

```text
--headless --mode=party --autoplay --autoplay-theme=leiyu --quit-after=600
```

- 对局分出胜负时 `Game.gd` 会打印 `AUTOPLAY_RESULT ...` 并自行退出。
- 兜底时长是真实秒（岔路不改 `Engine.time_scale`），默认 600。

可用环境变量覆盖（不写进 `paths.cfg`，按需临时设置）：

```bat
set QUIT_AFTER=120
set CELLS=40
run_headless_knight.bat

set QUIT_AFTER=120
set AUTOPLAY_THEME=suzhou
run_headless_party.bat
```

### 3.3 固定窗口验收

```text
run_720p.bat           -> --resolution 1280x720 --windowed
run_720p.bat party     -> --mode=party --resolution 1280x720 --windowed

run_wide.bat           -> --resolution 1600x900 --windowed
run_wide.bat party     -> --mode=party --resolution 1600x900 --windowed
```

宽屏取 1600×900 而不是 1920×1080：在 1920×1080 桌面上，带标题栏的 1920×1080 窗口会被系统
工作区挤压，客户区达不到 1080，截图尺寸不稳定；1600×900 同为 16:9，且能完整落在工作区内。
实测客户区分别为 `1280×720` 与 `1600×900`。

## 4. 为什么只调用这些参数

先核对过工程代码，确认参数真实存在：

| 参数 | 代码位置 | 说明 |
|---|---|---|
| `--mode=knight/party` | `src/main/Launcher.gd` `_arg("--mode=")` | 直达模式，不需要场景路径 |
| `--shot=` / `--shot-quit` | `src/main/Launcher.gd` | 模式壳截图（本次未封装） |
| `--theme=` | `src/modes/knight/Main.gd` | 骑士主题 |
| `--auto` / `--fast` / `--auto-quit` / `--no-loading` / `--cells=` | `src/modes/knight/Main.gd` | 骑士自动对局 |
| `--autoplay` / `--autoplay-theme=` | `src/modes/party/Game.gd` | 岔路自动对局与主题 |
| `--quit-after=`（带 `=`） | `src/shared/runtime/Smoke.gd` | 秒级兜底退出（游戏时间） |
| `--headless` / `--resolution` / `--windowed` / `--log-file` | Godot 4.8 RC2 内建 `--help` | 无头、窗口尺寸、日志；4.8 下均已实测可用 |

注意：Godot 内建也有一个 `--quit-after <int>`（按帧数、空格分隔），与工程的
`--quit-after=<秒>` 是两个不同参数；启动器只用后者。

## 5. 如何新增一个场景

1. 新建 `run_<场景>.bat`，保持 UTF-8 无 BOM + **CRLF** 换行（Windows `cmd` 对 LF-only 批次文件会解析错行）。
2. 复制以下模板，只改 `GL_SCENARIO` 和 `GL_GODOT_ARGS`：

```bat
@echo off
setlocal EnableExtensions
chcp 65001 >nul
rem 场景说明：一句话写清用途
set "GL_SCENARIO=my_scene"
set "GL_GODOT_ARGS=--mode=knight --theme=leiyu %* %LAUNCH_EXTRA_ARGS%"
call "%~dp0_run.bat"
exit /b %ERRORLEVEL%
```

3. 在 `launch.bat` 菜单里加一行说明和一个 `goto :sN` 分支。
4. 在本文第 3 节补一条命令行示例。
5. 实际跑一次，确认 `logs/my_scene_<时间戳>.log` 出现且末尾有 `[launcher] exit_code=0`。

只使用工程真实存在的参数；如果需要新的模式入口，先在 `Launcher.gd` 里加 `--mode=` 分支，
不要在启动器里伪造开关。

## 6. 可选环境变量 / 自动化

| 变量 | 作用 |
|---|---|
| `GL_NO_PAUSE=1` | 结束后不 `pause`，便于 CI / 脚本连续跑 |
| `LAUNCH_EXTRA_ARGS=...` | 追加给 Godot 的额外参数（所有直达脚本都支持） |
| `QUIT_AFTER=秒` | 覆盖无头跑局兜底时长 |
| `CELLS=格数` | 覆盖无头骑士棋盘格数 |
| `AUTOPLAY_THEME=主题` | 覆盖无头岔路自动局主题 |

示例（不弹窗、跑 20 秒冒烟）：

```bat
set GL_NO_PAUSE=1
set QUIT_AFTER=20
run_headless_knight.bat
```

## 7. 验证记录（2026-12-07）

日志位于 `logs\`。

### 7.1 Godot 4.8 RC2（当前版本）

环境：Windows，`Godot_v4.8-rc2_win64.exe`，工程 `G:\AI\GuiWeiJie`（`config/features` 为 4.8）。

| # | 命令 | 结果 | 日志 |
|---|---|---|---|
| 1 | `run_knight.bat` + `--quit-after=5` | 版本自检 `Godot 4.8 / 工程 4.8`，`LAUNCHER_MODE_LOAD knight`，退出码 0 | `logs/knight_20261207_173836.log` |
| 2 | `run_headless_party.bat`（`QUIT_AFTER=20` 冒烟） | 退出码 0，`SMOKE_QUIT after=20.0s` | `logs/headless_party_20261207_173855.log` |
| 2b | `run_headless_party.bat`（默认兜底 600 秒） | 约 169 秒跑完，`AUTOPLAY_RESULT winner=2 rounds=29 turns=114 ...`，退出码 0 | `logs/headless_party_20261207_174056.log` |
| 3 | `run_720p.bat` + `--quit-after=12` | 退出码 0；实测客户区 `1280×720` | `logs/720p_knight_20261207_173952.log` |
| 4 | 临时把 `GODOT_EXE` 指向 4.3、`ALLOW_VERSION_MISMATCH=0` | 报「Godot 版本与工程当前版本不一致」，退出码 1，未启动 | 控制台 |
| 5 | 临时指向“4.3 文件名”的 4.8 可执行文件、`ALLOW_VERSION_MISMATCH=1` | 打印 `[WARN]` 后继续启动，退出码 0 | `logs/knight_20261207_174035.log` |

### 7.2 Godot 4.3 stable（历史记录，升级前）

| # | 命令 | 结果 | 日志 |
|---|---|---|---|
| 1 | `run_menu.bat` + `--quit-after=5` | 退出码 0，进入模式选择壳 | `logs/menu_20261207_165440.log` |
| 2 | `run_knight.bat` + `--quit-after=5` | 退出码 0，`LAUNCHER_MODE_LOAD knight` | `logs/knight_20261207_165457.log` |
| 3 | `run_party.bat` + `--quit-after=5` | 退出码 0，`LAUNCHER_MODE_LOAD party` | `logs/party_20261207_165506.log` |
| 4 | `run_theme.bat suzhou` + `--quit-after=5` | 退出码 0，参数含 `--theme=suzhou` | `logs/theme_suzhou_20261207_165527.log` |
| 5 | `run_headless_knight.bat`（20 秒冒烟） | 退出码 0，`SMOKE_QUIT after=20.0s` | `logs/headless_knight_20261207_171126.log` |
| 5b | `run_headless_knight.bat`（默认兜底 1800 游戏秒） | 约 189 秒跑完，`AUTO_MATCH turns=198 winner=2 over=true ...`，退出码 0 | `logs/headless_knight_20261207_170721.log` |
| 6 | `run_headless_party.bat`（20 秒冒烟） | 退出码 0，`SMOKE_QUIT after=20.0s` | `logs/headless_party_20261207_165623.log` |
| 6b | `run_headless_party.bat`（默认兜底 600 秒） | 约 176 秒跑完，`AUTOPLAY_RESULT winner=3 ...`，退出码 0 | `logs/headless_party_20261207_165923.log` |
| 7 | `run_720p.bat` + `--quit-after=12` | 退出码 0；实测客户区 `1280×720` | `logs/720p_knight_20261207_165753.log` |
| 8 | `run_wide.bat` + `--quit-after=12` | 退出码 0；实测客户区 `1600×900` | `logs/wide_knight_20261207_165910.log` |
| 9 | `launch.bat` 输入 `2` 再输入 `0` | 菜单进入骑士并退出，退出码 0 | `logs/knight_20261207_165729.log` |
| 10 | 临时把 `GODOT_EXE` 改成不存在的路径 | 明确报错「找不到 Godot 可执行文件」，退出码 1 | 控制台 |
| 11 | 临时把 `PROJECT_DIR` 改成不存在的路径 | 明确报错「工程路径无效」，退出码 1 | 控制台 |

> 4.3 完整无头对局曾在默认兜底时长内跑出结果：
> 骑士 `AUTO_MATCH turns=198 winner=2`，岔路 `AUTOPLAY_RESULT winner=3`，退出码均为 0。
> 若临时缩短 `QUIT_AFTER`，日志可能以 `SMOKE_QUIT after=...` 结束，这是兜底退出而不是对局结果。

### 4.8 下观察到的参数行为

- `--path`、`--headless`、`--resolution`、`--windowed`、`--log-file` 在 4.8 RC2 下均可用；
  `--resolution 1280x720` 实测客户区仍为 1280×720。
- 工程侧 `--mode=`、`--autoplay`、`--autoplay-theme=`、`--quit-after=` 的参数解析逻辑未变，
  4.8 下 `LAUNCHER_MODE_LOAD` 与 `SMOKE_QUIT` 输出正常。
- 4.8 的存档目录随编辑器版本变化（`G:/AI/tools/godot48/saves/...`），这是 `SaveStore` 按引擎路径推导，
  不是启动器改动。
- 4.8 的无头日志明显变干净：同一 20 秒岔路冒烟，4.3 日志约 239 KB / 2026 条
  `mesh_get_surface_count` 类错误，4.8 只有 497 B / 0 条错误；对局 TRACE 与
  `--quit-after` 行为不变。
- `--path` 在 4.8 `--help` 里标记为 `X`（编辑器相关），但实际启动工程仍然生效。

### 维护提醒

- 批次文件必须保持 **CRLF**；用只写 LF 的编辑器改完请转回 CRLF，否则 `cmd` 可能把中文行解析成
  半截命令（本次首次运行就踩到过）。
- 批次文件保存为 **UTF-8 无 BOM**，并在开头 `chcp 65001`，中文菜单才能正常显示。
- `logs/` 是运行产物，不需要提交；每次启动按秒级时间戳新建文件。
