@echo off
setlocal EnableExtensions
chcp 65001 >nul
rem 场景 8：验收截图用固定 1600x900 宽屏窗口启动。
rem 使用 Godot 内建参数 --resolution / --windowed。
rem 说明：1920x1080 窗口在 1080p 桌面上会被标题栏/任务栏挤压，客户区达不到 1080；
rem 1600x900 同为 16:9，且能完整落在 1080p 工作区内，截图尺寸稳定。
rem 第一个参数可选 knight 或 party（默认 knight），例如：
rem   run_wide.bat
rem   run_wide.bat party
set "GL_MODE=%~1"
if "%GL_MODE%"=="" set "GL_MODE=knight"
if /i not "%GL_MODE%"=="knight" if /i not "%GL_MODE%"=="party" set "GL_MODE=knight"
set "GL_SCENARIO=wide_%GL_MODE%"
set "GL_GODOT_ARGS=--mode=%GL_MODE% --resolution 1600x900 --windowed %LAUNCH_EXTRA_ARGS%"
call "%~dp0_run.bat"
exit /b %ERRORLEVEL%
