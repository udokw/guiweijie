# 归位·劫（GuiWeiJie）

《归位·劫》是一款 Godot 4.8 RC2 双模式棋盘游戏：骑士飞行棋（雷域）与岔路决斗（十二人）。本仓库公开源码、资源与内容，并提供 Android / iOS 两条 **仅构建、不发布** 的 GitHub Actions 流水线。

## 目录结构

| 路径 | 职责 |
|---|---|
| `project.godot`、`main.tscn` | Godot 4.8 工程入口 |
| `src/main/` | 模式选择壳、启动/切换逻辑 |
| `src/modes/knight/` | 骑士飞行棋（雷域） |
| `src/modes/party/` | 岔路决斗（十二人） |
| `src/shared/` | 棋子、内容包、存档、音频、运行时等共享模块 |
| `assets/shared/` | 两模式共享资源（角色、主题、声音、贴图、字体等） |
| `assets/modes/` | 模式专属资源 |
| `content/` | 内容包清单与按域数据 |
| `tools/` | 资源索引、内容包、Android 插件源码、外壳启动器 |
| `docs/` | 设计、升级、CI 与验收记录 |
| `specs/` | 规格与任务文档 |
| `.github/workflows/android.yml` | Android debug APK 构建 |
| `.github/workflows/ios.yml` | iOS 未签名构建 |

`build/`、`.godot/`、`logs/`、`screenshots/`、`dist/`、导出的 exe/pck/apk/ipa、签名文件均已排除，不入库。

## 本地启动（Windows）

要求：Godot **4.8 RC2**（`Godot_v4.8-rc2_win64.exe`）。

1. 复制路径模板并按本机修改：
   ```powershell
   Copy-Item paths.cfg.example paths.cfg
   # 编辑 paths.cfg，把 GODOT_EXE 指向本机 Godot 4.8 RC2
   ```
2. 直接启动：
   ```powershell
   .\run_48.bat
   ```
   `run_48.bat` 会优先读取 `paths.cfg` 的 `GODOT_EXE`，未配置时回退到脚本内默认路径。
3. 经外壳启动（白底启动画面淡出交接）：
   ```powershell
   # 首次先编译外壳（需要 .NET Framework 4.x 的 csc.exe）
   powershell -ExecutionPolicy Bypass -File tools\boot-launcher\build.ps1
   .\run_launcher.bat menu
   .\run_launcher.bat knight
   .\run_launcher.bat party
   ```
   外壳可执行文件 `tools/boot-launcher/GuiWeiJie_Launcher.exe` 是构建产物，不入库。

## Git LFS

仓库对约 573 MB 的 24 个高模 GLB 使用 Git LFS；`assets/brand`、`assets/shared/textures`、`assets/shared/icons`、`assets/.deprecated` 下的 PNG 也走 LFS（合计约 116 MB）。`assets/shared/pieces` 与 `assets/shared/pieces_lod` 下的 PNG 约 1.02 GB，为不超过免费 LFS 配额，保留在普通 Git 中；这些文件单个体积均远小于 GitHub 的 100 MB 单文件上限。

当前 LFS 实际占用约 **690 MB**：24 个 GLB（573.2 MB）、274 个 PNG（115.6 MB）、15 个 bin（1.5 MB），共 313 个对象。

克隆或首次构建前：

```powershell
git lfs install
git clone https://github.com/udokw/guiweijie.git
cd guiweijie
git lfs pull
```

若构建日志提示 GLB/PNG 缺失或文件只有几百字节，通常是 LFS 指针未拉取，执行 `git lfs pull` 后重试。

## 本地构建 Android

要求：JDK 17、Android SDK Platform 36、Build-Tools 36.1.0、NDK 29.0.14206865（Godot 4.8 的 Android 模板要求）。

1. 安装 Godot 4.8 RC2 的 Android 导出模板，并把模板中的 `android_source.zip` 解压到 `android/build`：
   ```powershell
   # 模板目录示例：%APPDATA%\Godot\export_templates\4.8.rc2
   Expand-Archive "$env:APPDATA\Godot\export_templates\4.8.rc2\android_source.zip" android\build -Force
   Set-Content android\.build_version "4.8.rc2"
   ```
2. 用 Godot 4.8 的 AAR 重建两个 Android 插件（仓库不提交 AAR）：
   ```powershell
   Copy-Item android\build\libs\release\godot-lib.template_release.aar `
     tools\knight-update-plugin\KnightUpdate\libs\godot-lib.template_release.aar -Force
   "sdk.dir=$env:ANDROID_HOME" | Set-Content tools\knight-update-plugin\local.properties
   gradle -p tools\knight-update-plugin :KnightUpdate:assembleRelease :KnightLan:assembleRelease
   Copy-Item tools\knight-update-plugin\KnightUpdate\build\outputs\aar\KnightUpdate-release.aar android\plugins\KnightUpdate.aar -Force
   Copy-Item tools\knight-update-plugin\KnightLan\build\outputs\aar\KnightLan-release.aar android\plugins\KnightLan.aar -Force
   ```
3. 导入并导出 debug APK：
   ```powershell
   godot --headless --path . --import
   godot --headless --path . --export-debug "Android" build\GuiWeiJie-android-debug.apk
   ```

这里只产出 **debug 签名** APK（使用 CI/本机临时 debug keystore），不配置 release keystore，也不做上架签名。

## 本地构建 iOS

要求：macOS + Xcode + Godot 4.8 RC2。Windows 不能导出 iOS。

`export_presets.cfg` 的 iOS 预设保持 `application/export_project_only=true`，因此 Godot 先导出 Xcode 工程，再由 `xcodebuild` 做不签名归档：

```bash
GODOT=/Applications/Godot.app/Contents/MacOS/Godot
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --export-release "iOS" build/ios/KnightChess.ipa
PROJ=$(find build/ios -name "*.xcodeproj" -type d | head -1)
SCHEME=$(xcodebuild -list -json -project "$PROJ" | python3 -c "import json,sys; p=json.load(sys.stdin)['project']; print((p.get('schemes') or p['targets'])[0])")
xcodebuild -project "$PROJ" -scheme "$SCHEME" -configuration Release \
  -destination "generic/platform=iOS" -archivePath build/GuiWeiJie.xcarchive archive \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" DEVELOPMENT_TEAM=""
```

导出的 `.xcarchive` 中的 `.app` 可打包成未签名 `.ipa`。**未签名 iOS 包不能在未越狱设备上直接安装**，也不能上架 App Store 或 TestFlight；需要用自己的 Apple 开发者证书与描述文件重签后才能安装。

## CI 两条流水线

两条流水线都只在 Actions 页面手动触发（`workflow_dispatch`），不监听 tag，不创建 Release。

### `Android Debug APK`

- 安装 JDK 17、Android SDK 36 / Build-Tools 36.1.0 / NDK 29。
- 安装 Godot 4.8 RC2 Linux 版与导出模板。
- 用 `android_source.zip` 安装 Android Gradle 构建模板。
- 用 4.8 的 `godot-lib` AAR 重建 `KnightUpdate` / `KnightLan` 插件，写入 `android/plugins`。
- 导入资源 → `--export-debug "Android"` → 校验 `apksigner`、包名、SDK 版本与两个插件是否注册。
- 导出后解析 APK 内的 `.ctex` 条目，要求 `gen=131`、`flat=0`、`lod=24`；贴图缺失会直接让 workflow 失败。
- 产物 artifact：`android-debug-apk`（debug 签名 APK）。

### `iOS Unsigned Build`

- 在 macOS runner 安装 Godot 4.8 RC2 与 iOS 导出模板。
- 选择 runner 上已安装的最新 Xcode 26（默认 Xcode 16.4 的 iOS 18.5 SDK 缺少 Godot 4.8 RC2 引用的 iOS 26 符号）。
- 导入资源 → 导出 Xcode 工程 → `xcodebuild` 不签名归档。
- 打包未签名 IPA 后解析其中的 `KnightChess.pck`，同样要求 `gen=131`、`flat=0`、`lod=24`。
- 产物 artifact：`ios-unsigned`，包含未签名 `.ipa`、可重签的 Xcode 工程 zip、`.xcarchive.zip`。
- 说明：未签名包不能在未越狱设备上安装；CI 不接触任何 Apple 账号、证书或描述文件。

## CI 运行记录（2026-12-09）

| Workflow | Run | 结果 | Artifact | 体积 |
|---|---|---|---|---|
| Android Debug APK | [#48226343654](https://github.com/udokw/guiweijie/actions/runs/48226343654) | 成功（约 6m59s），`PIECE_TEXTURE_CHECK_OK` | `android-debug-apk`，内含 `GuiWeiJie-6-android-debug.apk` | APK 1,115,399,869 B / 1.04 GiB；artifact 1,115,400,041 B |
| iOS Unsigned Build | [#48226347929](https://github.com/udokw/guiweijie/actions/runs/48226347929) | 成功（约 16m25s），`unsigned app verified` + `PIECE_TEXTURE_CHECK_OK` | `ios-unsigned`，内含 `GuiWeiJie-unsigned.ipa`（1,072,121,295 B）、`GuiWeiJie-xcodeproj.zip`（1,150,202,562 B）、`GuiWeiJie.xcarchive.zip`（1,076,624,360 B） | 3,298,948,651 B / 3.07 GiB |

两条 run 均为 `success`；构建产物只在 Actions artifact 中，未创建 Release 或 tag。

### 棋子贴图修复对比

修复前 iOS / Android 预设保留两条宽泛规则 `assets/shared/pieces/*/*.png`、`assets/shared/pieces/*/*/*.png`，把全部棋子贴图排除。修复后改为与 Windows 一致的 9 条具体排除规则，移动端恢复 `gen` 与 `pieces_lod` 贴图。

| 指标 | 修复前 | 修复后 |
|---|---|---|
| Android APK | 397,803,516 B / 379.4 MiB | 1,115,399,869 B / 1.04 GiB（+717,596,353 B） |
| iOS IPA | 约 340 MiB（旧日志） | 1,072,121,295 B / 1.00 GiB |
| iOS artifact 总量 | 1,150,584,028 B | 3,298,948,651 B |
| `pieces/*/gen/*.png` ctex | 0 / 133 | 131 / 133 |
| `pieces/*/*.png` ctex | 0 / 29 | 0 / 29 |
| `pieces_lod/*.png` ctex | 24 / 24 | 24 / 24 |

修复后的数量与 Windows 包完全一致：Windows 包同样是 `gen=131`、`flat=0`、`lod=24`。CI 现在会在上传 artifact 前执行同一校验，缺失贴图不会再以“绿色构建”通过。

## 不发布声明

本仓库与两条 workflow **不创建 GitHub Release、不打版本 tag、不上传 App Store / Google Play、不配置 release 签名、不保存任何密钥或签名文件**。所有产物仅作为 Actions artifact 供构建验证与本地测试使用。

## 已知限制

- Godot 4.8 RC2 为非正式版；正式版发布后建议重跑验收。
- Android APK 仅 debug 签名，不能作为商店发布包。
- iOS 产物未签名，不能在未越狱设备安装；需自行重签。
- 移动端棋子贴图已纳入并受 CI 校验（131 张 gen + 24 张 pieces_lod）；若后续再次改 `exclude_filter`，校验失败会阻止 artifact 上传。
