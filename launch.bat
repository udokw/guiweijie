@echo off
setlocal EnableExtensions
chcp 65001 >nul

rem ============================================================
rem 《归位·劫》验收启动总入口
rem 直接双击本文件，输入序号回车即可。路径统一在 paths.cfg。
rem ============================================================

call "%~dp0_launch_env.bat"
if errorlevel 1 (
  echo.
  pause
  exit /b 1
)

:menu
cls
echo ============================================================
echo   归位·劫 · 验收启动菜单
echo ============================================================
echo   1. 模式选择壳（默认启动，选择骑士 / 岔路）
echo   2. 直接进骑士飞行棋 · 雷域
echo   3. 直接进岔路决斗 · 十二人
echo   4. 指定主题启动骑士（默认 leiyu，可输入 suzhou / dusk 等）
echo   5. 无头跑局：骑士飞行棋（不开窗口，日志出结果）
echo   6. 无头跑局：岔路决斗（不开窗口，日志出结果）
echo   7. 验收窗口 1280×720（骑士；参数 party 可切岔路）
echo   8. 验收窗口 1600×900 宽屏（骑士；参数 party 可切岔路）
echo   9. 经外壳启动（先见「归位·劫」，默认模式选择）
echo  10. 经外壳启动 · 骑士
echo  11. 经外壳启动 · 岔路
echo   0. 退出
echo ============================================================
echo  提示：日志统一写到 %PROJECT_DIR%\logs\ 下（每次启动带时间戳）
echo        无头跑局可用 QUIT_AFTER / CELLS / AUTOPLAY_THEME 覆盖默认值
echo ============================================================

set "choice="
set /p "choice=请输入序号后回车: "
if not defined choice goto :end

if "%choice%"=="1" goto :s1
if "%choice%"=="2" goto :s2
if "%choice%"=="3" goto :s3
if "%choice%"=="4" goto :s4
if "%choice%"=="5" goto :s5
if "%choice%"=="6" goto :s6
if "%choice%"=="7" goto :s7
if "%choice%"=="8" goto :s8
if "%choice%"=="9" goto :s9
if "%choice%"=="10" goto :s10
if "%choice%"=="11" goto :s11
if "%choice%"=="0" goto :end

echo.
echo [提示] 无效序号：%choice%
pause
goto :menu

:s1
call "%~dp0run_menu.bat"
goto :menu

:s2
call "%~dp0run_knight.bat"
goto :menu

:s3
call "%~dp0run_party.bat"
goto :menu

:s4
set "GL_THEME="
set /p "GL_THEME=输入主题 id（直接回车=leiyu）: "
if not defined GL_THEME set "GL_THEME=leiyu"
call "%~dp0run_theme.bat" "%GL_THEME%"
goto :menu

:s5
call "%~dp0run_headless_knight.bat"
goto :menu

:s6
call "%~dp0run_headless_party.bat"
goto :menu

:s7
call "%~dp0run_720p.bat"
goto :menu

:s8
call "%~dp0run_wide.bat"
goto :menu

:s9
call "%~dp0run_launcher.bat" menu
goto :menu

:s10
call "%~dp0run_launcher.bat" knight
goto :menu

:s11
call "%~dp0run_launcher.bat" party
goto :menu

:end
echo 已退出。
exit /b 0
