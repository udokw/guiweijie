@echo off
setlocal EnableExtensions
chcp 65001 >nul

rem ============================================================
rem 经外壳启动：先出白底「归位·劫」，等游戏首帧绘制后再淡出交接。
rem 用法：run_launcher.bat [menu / knight / party] [额外 Godot 参数...]
rem   不带场景参数时 = menu（模式选择壳）
rem 说明：本脚本只负责拉起外壳，随即返回；游戏在后台启动。
rem ============================================================

rem shift 会连带改写 %0，路径必须先固定下来
set "GL_HOME=%~dp0"

set "GL_SCENARIO=menu"
if /i "%~1"=="menu" (
  set "GL_SCENARIO=menu"
  shift
) else if /i "%~1"=="knight" (
  set "GL_SCENARIO=knight"
  shift
) else if /i "%~1"=="party" (
  set "GL_SCENARIO=party"
  shift
)

rem 剩余的额外参数原样透传（保留引号）
set "GL_EXTRA="
:extra_loop
if "%~1"=="" goto :extra_done
set "GL_EXTRA=%GL_EXTRA% %1"
shift
goto :extra_loop
:extra_done

call "%GL_HOME%_launch_env.bat"
if errorlevel 1 exit /b 1

set "GL_LAUNCHER=%GL_HOME%tools\boot-launcher\GuiWeiJie_Launcher.exe"
if not exist "%GL_LAUNCHER%" (
  echo [ERROR] 未找到外壳启动器: "%GL_LAUNCHER%"
  echo         请先编译：powershell -ExecutionPolicy Bypass -File "%GL_HOME%tools\boot-launcher\build.ps1"
  exit /b 1
)

set "GL_MODE_ARGS="
if /i "%GL_SCENARIO%"=="knight" set "GL_MODE_ARGS=--mode=knight"
if /i "%GL_SCENARIO%"=="party" set "GL_MODE_ARGS=--mode=party"

set "GL_TS="
for /f "delims=" %%I in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd_HHmmss"') do set "GL_TS=%%I"
if not defined GL_TS set "GL_TS=unknown"

set "GL_LOG=%LOG_DIR%\%GL_SCENARIO%_%GL_TS%.log"
set "GL_LLOG=%LOG_DIR%\shell_%GL_SCENARIO%_%GL_TS%.log"

echo ============================================================
echo  外壳启动 : %GL_SCENARIO%
echo  外壳     : %GL_LAUNCHER%
echo  Godot    : %GODOT_EXE%
echo  版本     : Godot %GODOT_VERSION% / 工程 %PROJECT_VERSION%
echo  工程     : %PROJECT_DIR%
echo  日志     : %GL_LOG%
echo ============================================================

start "" "%GL_LAUNCHER%" --game="%GODOT_EXE%" --path "%PROJECT_DIR%" %GL_MODE_ARGS% %GL_EXTRA% --log-file "%GL_LOG%" --launcher-log="%GL_LLOG%"

echo [OK] 已通过外壳启动。游戏日志: %GL_LOG%
echo      外壳日志（打点）: %GL_LLOG%
exit /b 0
