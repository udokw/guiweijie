param(
  [string]$Splash = '',
  [string]$Out = ''
)
$ErrorActionPreference = 'Stop'

$root = $PSScriptRoot
if ([string]::IsNullOrEmpty($Splash)) {
  $Splash = Join-Path $root '..\..\assets\brand\splash\jie_splash_lockA_white_1280x720.png'
}
if ([string]::IsNullOrEmpty($Out)) {
  $Out = Join-Path $root 'GuiWeiJie_Launcher.exe'
}

$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-Path $csc)) {
  $csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe'
}
if (-not (Test-Path $csc)) { throw 'csc.exe not found: .NET Framework 4.x is required (bundled with Windows 10/11)' }
if (-not (Test-Path $Splash)) { throw "splash image not found: $Splash" }

& $csc /nologo /target:winexe /optimize+ /platform:anycpu `
  "/out:$Out" `
  /r:System.dll /r:System.Drawing.dll /r:System.Windows.Forms.dll `
  "/resource:$Splash,GuiWeiJieSplash" `
  (Join-Path $root 'Launcher.cs')

if ($LASTEXITCODE -ne 0) { throw "csc failed, exit code $LASTEXITCODE" }
Write-Output ("built: {0} ({1:N0} KB)" -f $Out, ((Get-Item $Out).Length / 1KB))
