$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$toolsDir = Join-Path $root 'tools'
$nodeRoot = Join-Path $toolsDir 'node'
$nodeVersion = 'v22.16.0'
$nodeFolderName = "node-$nodeVersion-win-x64"
$nodeDir = Join-Path $nodeRoot $nodeFolderName
$nodeZip = Join-Path $nodeRoot "$nodeFolderName.zip"

New-Item -ItemType Directory -Force -Path $nodeRoot | Out-Null

if (!(Test-Path $nodeDir)) {
    if (!(Test-Path $nodeZip)) {
        $url = "https://nodejs.org/dist/$nodeVersion/$nodeFolderName.zip"
        Invoke-WebRequest -Uri $url -OutFile $nodeZip
    }
    Expand-Archive -Force $nodeZip $nodeRoot
}

$env:PATH = "$nodeDir;$env:PATH"

& (Join-Path $nodeDir 'node.exe') -v | Out-Host
& (Join-Path $nodeDir 'npm.cmd') -v | Out-Host

& (Join-Path $nodeDir 'corepack.cmd') prepare pnpm@10.26.1 --activate | Out-Host
& (Join-Path $nodeDir 'corepack.cmd') pnpm install --ignore-scripts | Out-Host

Start-Process "http://localhost:5173/log-lottery/"
& (Join-Path $nodeDir 'corepack.cmd') pnpm dev --host 0.0.0.0 --port 5173

