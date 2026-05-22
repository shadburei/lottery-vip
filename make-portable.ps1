$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$nodeSource = 'C:\Users\admin\Downloads\tools\node\node-v22.16.0-win-x64'
$distDir = Join-Path $root 'dist'
$portableSrc = Join-Path $root 'portable'
$outDir = Join-Path $root 'release'
$appDir = Join-Path $outDir 'log-lottery-portable'
$zipPath = Join-Path $outDir 'log-lottery-portable.zip'

if (!(Test-Path $nodeSource)) {
    throw "Node runtime not found: $nodeSource"
}
if (!(Test-Path $distDir)) {
    throw "dist not found. Please run build first."
}
if (Test-Path $outDir) {
    Remove-Item -Recurse -Force $outDir
}
New-Item -ItemType Directory -Force -Path $appDir | Out-Null

Copy-Item -Recurse -Force (Join-Path $portableSrc '*') $appDir
Copy-Item -Recurse -Force $distDir (Join-Path $appDir 'dist')
Copy-Item -Recurse -Force $nodeSource (Join-Path $appDir 'node')

@"
使用方法：
1) 解压后双击 run.cmd
2) 浏览器会自动打开 http://localhost:5173/log-lottery/

如果端口冲突：
run.cmd 5174
"@ | Set-Content -Encoding UTF8 (Join-Path $appDir 'README.txt')

if (Test-Path $zipPath) {
    Remove-Item -Force $zipPath
}
Compress-Archive -Path $appDir -DestinationPath $zipPath

Write-Output $zipPath

