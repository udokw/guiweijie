@echo off
setlocal EnableExtensions
chcp 65001 >nul
rem 场景 1：默认模式选择壳（不传 --mode，直接进 main.tscn）。
rem 命令行示例：run_menu.bat
set "GL_SCENARIO=menu"
set "GL_GODOT_ARGS=%* %LAUNCH_EXTRA_ARGS%"
call "%~dp0_run.bat"
exit /b %ERRORLEVEL%
