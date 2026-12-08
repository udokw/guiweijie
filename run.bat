@echo off
rem 《归位·劫》4.3 专用回退入口（保留旧行为）
rem 新版统一入口请用 launch.bat / run_menu.bat（路径见 paths.cfg，当前 4.8 RC2）。
set "GODOT=G:\AI\tools\godot43\Godot_v4.3-stable_win64.exe"
if not exist "%GODOT%" (
  echo 未找到 Godot 4.3：%GODOT%
  echo 请修改本脚本中的 GODOT 路径，或用编辑器打开 project.godot 后按 F5。
  pause
  exit /b 1
)
start "" "%GODOT%" --path "%~dp0."
