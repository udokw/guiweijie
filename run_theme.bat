@echo off
setlocal EnableExtensions
chcp 65001 >nul
rem 场景 4：指定主题启动骑士飞行棋。
rem 工程只有骑士模式解析 --theme=（Main.gd:626）；岔路决斗没有 --theme，
rem 其主题只能通过自动局的 --autoplay-theme= 指定。
rem 用法：
rem   run_theme.bat              默认 leiyu
rem   run_theme.bat suzhou       指定 suzhou
rem   run_theme.bat --quit-after=5   首参是开关时，用默认 leiyu 并转发该开关
rem 可选主题（Hud.gd THEME_IDS）：cozy dusk frost ember jade void dune clock
rem   suzhou taihe pingyao lujiazui venice iceland camp leiyu
set "GL_THEME=%~1"
set "GL_EXTRA=%LAUNCH_EXTRA_ARGS%"

if not defined GL_THEME goto :default_theme
if "%GL_THEME:~0,2%"=="--" goto :flag_as_theme
goto :build

:default_theme
set "GL_THEME=leiyu"
goto :build

:flag_as_theme
set "GL_EXTRA=%* %LAUNCH_EXTRA_ARGS%"
set "GL_THEME=leiyu"
goto :build

:build
set "GL_SCENARIO=theme_%GL_THEME%"
set "GL_GODOT_ARGS=--mode=knight --theme=%GL_THEME% %GL_EXTRA%"
call "%~dp0_run.bat"
exit /b %ERRORLEVEL%
