@echo off
setlocal EnableExtensions
chcp 65001 >nul
rem 场景 7：验收截图用固定 1280x720 窗口启动。
rem 使用 Godot 内建参数 --resolution / --windowed；
rem 第一个参数可选 knight 或 party（默认 knight），例如：
rem   run_720p.bat
rem   run_720p.bat party
set "GL_MODE=%~1"
if "%GL_MODE%"=="" set "GL_MODE=knight"
if /i not "%GL_MODE%"=="knight" if /i not "%GL_MODE%"=="party" set "GL_MODE=knight"
set "GL_SCENARIO=720p_%GL_MODE%"
set "GL_GODOT_ARGS=--mode=%GL_MODE% --resolution 1280x720 --windowed %LAUNCH_EXTRA_ARGS%"
call "%~dp0_run.bat"
exit /b %ERRORLEVEL%
