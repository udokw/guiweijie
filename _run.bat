@echo off
setlocal EnableExtensions
chcp 65001 >nul

rem ============================================================
rem 内部脚本：统一执行 Godot，并把 stdout/stderr 同时留在控制台和日志。
rem 调用方式（由各直达脚本设置变量后调用）：
rem   set "GL_SCENARIO=knight"
rem   set "GL_GODOT_ARGS=--mode=knight"
rem   call _run.bat
rem
rem 可选环境变量：
rem   GL_NO_PAUSE=1       结束后不 pause（自动化验证用）
rem   LAUNCH_EXTRA_ARGS   追加给 Godot 的额外参数
rem ============================================================

call "%~dp0_launch_env.bat"
if errorlevel 1 (
  echo.
  if not "%GL_NO_PAUSE%"=="1" pause
  exit /b 1
)

if not defined GL_SCENARIO (
  echo [ERROR] 内部错误：未设置 GL_SCENARIO。
  echo.
  if not "%GL_NO_PAUSE%"=="1" pause
  exit /b 2
)

set "GL_TS="
for /f "delims=" %%I in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd_HHmmss"') do set "GL_TS=%%I"
if not defined GL_TS set "GL_TS=unknown"

set "GL_LOG=%LOG_DIR%\%GL_SCENARIO%_%GL_TS%.log"

echo ============================================================
echo  场景      : %GL_SCENARIO%
echo  Godot     : %GODOT_EXE%
echo  版本      : Godot %GODOT_VERSION% / 工程 %PROJECT_VERSION%
echo  工程      : %PROJECT_DIR%
echo  日志      : %GL_LOG%
echo  命令行    : "%GODOT_EXE%" --path "%PROJECT_DIR%" %GL_GODOT_ARGS% --log-file "%GL_LOG%"
echo ============================================================

rem Godot 的 --log-file 会同时保留控制台输出并写入同一份日志（stdout + stderr）
"%GODOT_EXE%" --path "%PROJECT_DIR%" %GL_GODOT_ARGS% --log-file "%GL_LOG%"
set "GL_RC=%ERRORLEVEL%"

>>"%GL_LOG%" echo.
>>"%GL_LOG%" echo [launcher] exit_code=%GL_RC%
>>"%GL_LOG%" echo [launcher] command="%GODOT_EXE%" --path "%PROJECT_DIR%" %GL_GODOT_ARGS% --log-file "%GL_LOG%"

echo.
if "%GL_RC%"=="0" (
  echo [OK] 已结束（退出码 0）。日志: %GL_LOG%
) else (
  echo [FAIL] Godot 退出码 %GL_RC%。日志: %GL_LOG%
)
echo.
if not "%GL_NO_PAUSE%"=="1" pause
exit /b %GL_RC%
