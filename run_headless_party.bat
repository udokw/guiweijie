@echo off
setlocal EnableExtensions
chcp 65001 >nul
rem 场景 6：无头跑岔路决斗（不开窗口，用于回归）。
rem 真实参数来自 Game.gd：--autoplay --autoplay-theme= ，以及 Smoke.gd 的 --quit-after=
rem 对局分出胜负时 Game.gd 会打印 AUTOPLAY_RESULT 并自行退出。
rem 可选环境变量：
rem   QUIT_AFTER=秒          覆盖兜底时长（默认 600）
rem   AUTOPLAY_THEME=主题    覆盖自动局主题（默认 leiyu）
rem 命令行示例：run_headless_party.bat
if not defined QUIT_AFTER set "QUIT_AFTER=600"
if not defined AUTOPLAY_THEME set "AUTOPLAY_THEME=leiyu"
set "GL_SCENARIO=headless_party"
set "GL_GODOT_ARGS=--headless --mode=party --autoplay --autoplay-theme=%AUTOPLAY_THEME% --quit-after=%QUIT_AFTER% %* %LAUNCH_EXTRA_ARGS%"
call "%~dp0_run.bat"
exit /b %ERRORLEVEL%
