@echo off
setlocal EnableExtensions
chcp 65001 >nul
rem 场景 5：无头跑骑士飞行棋（不开窗口，用于回归）。
rem 真实参数来自 Main.gd：--auto --fast --auto-quit --no-loading --cells= --quit-after=
rem --quit-after= 由 autoload Smoke.gd 按“秒”计时；默认 1800 秒兜底。
rem 注意：--fast 会把 Engine.time_scale 设为 6，Smoke 计时也按游戏时间走，
rem 所以 1800 游戏秒约等于 300 真实秒，给完整对局留足时间。
rem 可选环境变量：
rem   QUIT_AFTER=秒   覆盖兜底时长（默认 1800）
rem   CELLS=格数      覆盖棋盘格数（默认 40，与正式盘一致）
rem 命令行示例：run_headless_knight.bat
if not defined QUIT_AFTER set "QUIT_AFTER=1800"
if not defined CELLS set "CELLS=40"
set "GL_SCENARIO=headless_knight"
set "GL_GODOT_ARGS=--headless --mode=knight --auto --fast --auto-quit --no-loading --cells=%CELLS% --quit-after=%QUIT_AFTER% %* %LAUNCH_EXTRA_ARGS%"
call "%~dp0_run.bat"
exit /b %ERRORLEVEL%
