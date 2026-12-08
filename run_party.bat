@echo off
setlocal EnableExtensions
chcp 65001 >nul
rem 场景 3：直接进岔路决斗（Launcher.gd 支持 --mode=party，不需要场景路径）。
rem 命令行示例：run_party.bat
set "GL_SCENARIO=party"
set "GL_GODOT_ARGS=--mode=party %* %LAUNCH_EXTRA_ARGS%"
call "%~dp0_run.bat"
exit /b %ERRORLEVEL%
