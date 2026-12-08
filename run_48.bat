@echo off
rem 《归位·劫》启动脚本（Godot 4.8 RC2）
rem 4.3 启动器 run.bat 保持不变，作为回退入口。
rem 经外壳启动：run_48.bat --shell [menu / knight / party] [额外参数...]
set "GL_HOME=%~dp0"
if /i "%~1"=="--shell" goto :shell

set "GODOT="
if exist "%~dp0paths.cfg" for /f "usebackq eol=# tokens=1,* delims==" %%A in ("%~dp0paths.cfg") do (
  if /i "%%A"=="GODOT_EXE" set "GODOT=%%B"
)
if not defined GODOT set "GODOT=G:\AI\tools\godot48\Godot_v4.8-rc2_win64.exe"
if not exist "%GODOT%" (
  echo 未找到 Godot 4.8 RC2：%GODOT%
  echo 请修改本脚本中的 GODOT 路径，或用编辑器打开 project.godot 后按 F5。
  pause
  exit /b 1
)
start "" "%GODOT%" --path "%~dp0." %*
exit /b 0

:shell
rem 去掉 --shell 本身，把剩余参数交给外壳启动脚本（第一个参数可为场景）
shift
if "%~1"=="" (
  call "%GL_HOME%run_launcher.bat" menu
) else (
  call "%GL_HOME%run_launcher.bat" %1 %2 %3 %4 %5 %6 %7 %8 %9
)
exit /b %ERRORLEVEL%
