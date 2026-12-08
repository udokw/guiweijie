@echo off
setlocal EnableExtensions
chcp 65001 >nul
rem 场景 2：直接进骑士飞行棋（Launcher.gd 支持 --mode=knight，不需要场景路径）。
rem 命令行示例：run_knight.bat
set "GL_SCENARIO=knight"
set "GL_GODOT_ARGS=--mode=knight %* %LAUNCH_EXTRA_ARGS%"
call "%~dp0_run.bat"
exit /b %ERRORLEVEL%
