# 归位·劫 外壳启动器（boot-launcher）

先由外壳画出一张与游戏内启动画面完全一致的白底「归位·劫」，等游戏首帧真正绘制后再淡出交接，用来盖住“窗口已出现、引擎还没出第一帧”的空白。

## 产物

- `GuiWeiJie_Launcher.exe`：单个小 exe（约 255 KB，含内嵌启动图与多尺寸「劫」图标）
- 依赖：**.NET Framework 4.x**（Windows 10/11 系统自带，无需另装运行时）
- 无控制台窗口、无标题栏、不进任务栏、不抢焦点

## 编译

```powershell
python tools\boot-launcher\make_icon.py
powershell -ExecutionPolicy Bypass -File tools\boot-launcher\build.ps1
```

`make_icon.py` 生成 `GuiWeiJie_Launcher.ico`：16/32/48 用品牌简化版单字，64/128/256 用深墨原版，`build.ps1` 通过 `/win32icon` 嵌入。

可选参数：

```powershell
# 换图
powershell -File tools\boot-launcher\build.ps1 -Splash "D:\path\other.png"
# 换输出
powershell -File tools\boot-launcher\build.ps1 -Out "D:\out\GuiWeiJie_Launcher.exe"
```

默认嵌入 `assets\brand\splash\jie_splash_lockA_white_1280x720.png`（由 2560×1440 源图 LANCZOS 预缩放，构图不变）。内嵌图与窗口尺寸一致时不做二次缩放，这是冷启动也能在 300ms 内出字的关键。换图后重新编译即可，尺寸变化不用改代码（按目标窗口等比缩放、白底居中，不裁切）。

## 用法

直接双击 exe 即可（工程根目录或 `tools\boot-launcher\` 下都行），也可以：

```bat
GuiWeiJie_Launcher.exe
GuiWeiJie_Launcher.exe --mode=knight
GuiWeiJie_Launcher.exe --mode=party
GuiWeiJie_Launcher.exe --mode=party --log-file "D:\logs\party.log"
```

- **路径按 exe 自身位置解析，不依赖工作目录**：从 exe 所在目录向上最多 4 级找 `project.godot`；找到后默认启动 `build\` 下带同名 `.pck` 的导出 exe。放在别处（快捷方式、便携目录）也能用。
- `--game=<路径>`：指定游戏 exe（相对路径按 exe 所在目录解析）
- `--root=<路径>`：手动指定工程根（必须含 `project.godot`）
- `--launcher-log=<路径>`：写外壳打点日志（正式使用不需要）
- 其余参数原样透传；`--mode=`、`--log-file`、`--resolution`、`--position`、`--windowed`、`--fullscreen` 都支持
- 找不到游戏 exe、启动图读取失败、进程启动失败都会弹原生错误框并写明查找过的路径，不再静默退出

外壳会自动补 `--position <居中坐标> --resolution 1280x720 --windowed`，并用同样的位置/尺寸显示自己；如果启动脚本已经传了 `--resolution` / `--position`，以外壳收到的为准，不再重复添加。

游戏若带 `--always-on-top`，窗口会在引擎首帧前就盖住外壳（那时引擎只给了白底）。外壳在等待/淡出期间每 10ms 把自己拉回 `HWND_TOPMOST`，保证字一直在最上层。

## 与工程启动脚本集成

工程根目录新增 `run_launcher.bat`，复用 `paths.cfg` 与日志目录：

```bat
run_launcher.bat                 :: 模式选择壳
run_launcher.bat knight          :: 直接进骑士
run_launcher.bat party           :: 直接进岔路
run_48.bat --shell knight        :: 同一功能的另一入口
launch.bat                       :: 菜单 9/10/11 走外壳
```

原有 `run_*.bat`、`run_48.bat`（不带 `--shell`）等直连方式保持不变。

## 交接机制

1. 外壳先解码内嵌图并预缩放到目标尺寸，再显示窗口（无黑闪/白闪，背景就是白）。
2. 拉起游戏时追加 `--boot-ready-file=<临时文件>`。
3. 游戏 `BootSplash.gd` 在第一帧 `frame_post_draw` 之后写这个文件。
4. 外壳轮询到文件存在（≤10ms 延迟）后，把外壳窗口对齐到游戏客户区，然后 200–250ms 淡出并退出。
5. 两边是同一张图、同一位置、同一尺寸，所以交接处看不到缝；游戏内启动画面继续按 3 秒规则停留，再淡出到菜单。

## 实测（RTX 3060 Ti / 2560×1440 / 导出构建）

| 启动方式 | 双击→字可见 | 交接完成 | 结果 |
|---|---|---|---|
| 根目录双击（cwd=工程根） | 114 ms | 3043 ms | 进模式选择菜单 |
| `tools\boot-launcher\` 内运行 | 102 ms | 1919 ms | 进模式选择菜单 |
| 桌面快捷方式（Start in=System32） | 118 ms | 1981 ms | 进模式选择菜单 |

游戏 exe 改名后双击：弹出「归位·劫 启动器」错误框，列出 `build\*.exe`、`GuiWeiJie.exe` 两个查找位置与 `--game=` 用法，点确定后返回码 2。

连续截帧 99 帧（35–67ms 间隔，覆盖双击→菜单）：无白闪、无黑闪、无两个窗口叠加；外壳与游戏内启动画面在切换点前后画面均值完全一致（232.9），肉眼无跳变。

## 异常

- 游戏 exe 不存在：外壳不显示，直接退出（返回码 2）
- 游戏启动失败：关闭外壳退出（返回码 4）
- 游戏在首帧前退出/崩溃：关闭外壳退出（返回码 1）
- 15 秒仍未收到首帧信号：关闭外壳退出（返回码 1）
- 二次双击：命名互斥体保证只存在一个外壳，第二个直接退出（返回码 0）

## 打点日志（`--launcher-log=`）

```
LAUNCHER_LOGO_MS            外壳首帧绘制（相对进程内 Main 起点）
LAUNCHER_LOGO_WALL_MS       墙钟
LAUNCHER_SHOW_MS            窗口 Show 返回
LAUNCHER_GAME_START_MS      游戏进程创建
LAUNCHER_GAME_READY_MS      检测到游戏首帧信号
LAUNCHER_GAME_READY_WALL_MS 墙钟
LAUNCHER_FADE_START_MS      开始淡出
LAUNCHER_FADE_DONE_MS       淡出完成
LAUNCHER_RESULT ok|fail
```

## 注意

- 外壳默认 1280×720 居中，对应工程当前窗口尺寸；如果改了 `project.godot` 的窗口尺寸，用 `--resolution` 或改 `Launcher.cs` 里的默认值。
- 非 16:9 分辨率：外壳按等比缩放 + 白边（不裁切）；游戏内 `STRETCH_KEEP_ASPECT_COVERED` 是铺满裁切，两者会有差异。当前 1280×720 / 1600×900 都是 16:9，无差异。
