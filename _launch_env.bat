@echo off
rem ============================================================
rem 内部脚本：读取 paths.cfg，校验 Godot / 工程 / 日志目录。
rem 不负责 pause，由 _run.bat 统一决定是否留窗口。
rem ============================================================

set "GL_HOME=%~dp0"

rem 清空可能从外部环境继承的值，确保只认 paths.cfg
set "GODOT_EXE="
set "PROJECT_DIR="
set "ALLOW_VERSION_MISMATCH=0"

if not exist "%GL_HOME%paths.cfg" (
  echo [ERROR] 缺少统一配置文件: "%GL_HOME%paths.cfg"
  echo         请参考 docs/launchers.md 创建 paths.cfg。
  exit /b 1
)

for /f "usebackq eol=# tokens=1,* delims==" %%A in ("%GL_HOME%paths.cfg") do (
  if /i "%%A"=="GODOT_EXE" set "GODOT_EXE=%%B"
  if /i "%%A"=="PROJECT_DIR" set "PROJECT_DIR=%%B"
  if /i "%%A"=="ALLOW_VERSION_MISMATCH" set "ALLOW_VERSION_MISMATCH=%%B"
)

if not defined GODOT_EXE (
  echo [ERROR] paths.cfg 缺少 GODOT_EXE（Godot 可执行文件路径）。
  exit /b 1
)
if not defined PROJECT_DIR (
  echo [ERROR] paths.cfg 缺少 PROJECT_DIR（工程根目录）。
  exit /b 1
)

rem 规范成绝对路径（支持 paths.cfg 里写相对路径）
for %%I in ("%PROJECT_DIR%") do set "PROJECT_DIR=%%~fI"

if not exist "%GODOT_EXE%" (
  echo [ERROR] 找不到 Godot 可执行文件:
  echo         "%GODOT_EXE%"
  echo         请修改 paths.cfg 里的 GODOT_EXE。
  exit /b 1
)
if not exist "%PROJECT_DIR%\project.godot" (
  echo [ERROR] 工程路径无效:
  echo         "%PROJECT_DIR%"
  echo         该目录下没有 project.godot，请修改 paths.cfg 里的 PROJECT_DIR。
  exit /b 1
)

rem ------------------------------------------------------------
rem 版本自检：从 project.godot 读工程版本，从 Godot 可执行文件名读配置版本。
rem 不一致时明确报错；只有 ALLOW_VERSION_MISMATCH=1（4.3 回退）才继续。
rem ------------------------------------------------------------
set "PROJECT_VERSION="
for /f "usebackq tokens=2 delims=()," %%A in (`findstr /C:"config/features=PackedStringArray" "%PROJECT_DIR%\project.godot"`) do (
  if not defined PROJECT_VERSION set "PROJECT_VERSION=%%~A"
)

for %%I in ("%GODOT_EXE%") do set "GODOT_BASE=%%~nxI"
set "GODOT_VERSION="
set "GODOT_VER_TMP=%GODOT_BASE:Godot_v=%"
for /f "tokens=1 delims=-_" %%A in ("%GODOT_VER_TMP%") do set "GODOT_VERSION=%%A"

if not defined PROJECT_VERSION (
  echo [WARN] 无法从 project.godot 读取 config/features，跳过 Godot 版本自检。
  goto :version_check_done
)
echo %GODOT_VERSION%| findstr /R "^[0-9][0-9.]*$" >nul
if errorlevel 1 (
  echo [WARN] 无法从文件名识别 Godot 版本: "%GODOT_BASE%"，跳过版本自检。
  goto :version_check_done
)
if "%GODOT_VERSION%"=="%PROJECT_VERSION%" (
  echo [版本] Godot %GODOT_VERSION% / 工程 %PROJECT_VERSION%
  goto :version_check_done
)

echo [ERROR] Godot 版本与工程当前版本不一致:
echo         配置路径: "%GODOT_EXE%"（检测到 %GODOT_VERSION%）
echo         工程版本: "%PROJECT_DIR%\project.godot"（要求 %PROJECT_VERSION%）
echo         如确需回退旧版本，请在 paths.cfg 设置 ALLOW_VERSION_MISMATCH=1 后重试。
if not "%ALLOW_VERSION_MISMATCH%"=="1" exit /b 1
echo [WARN] ALLOW_VERSION_MISMATCH=1：继续用 Godot %GODOT_VERSION% 启动（工程要求 %PROJECT_VERSION%）。
:version_check_done

set "LOG_DIR=%PROJECT_DIR%\logs"
if not exist "%LOG_DIR%" mkdir "%LOG_DIR%" >nul 2>nul
if not exist "%LOG_DIR%" (
  echo [ERROR] 无法创建日志目录: "%LOG_DIR%"
  exit /b 1
)

exit /b 0
