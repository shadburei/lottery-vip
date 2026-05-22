$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
& (Join-Path $root 'make-portable.ps1') | Out-Null

$outDir = Join-Path $root 'release'
$zipPath = Join-Path $outDir 'log-lottery-portable.zip'
$target = Join-Path $outDir 'log-lottery-portable-setup.exe'
$sed = Join-Path $outDir 'log-lottery-iexpress.sed'
$installerCmd = Join-Path $outDir 'install.cmd'

if (!(Test-Path $zipPath)) {
    throw "Portable zip not found: $zipPath"
}

if (Test-Path $target) {
    Remove-Item -Force $target
}

@"
@echo off
setlocal EnableExtensions
set "ROOT=%~dp0"
set "ZIP=%ROOT%log-lottery-portable.zip"
set "DEST=%ROOT%"
set "CS=%SystemRoot%\System32\cscript.exe"
set "VBS=%ROOT%log_lottery_unzip.vbs"
if not exist "%ZIP%" (
  echo Missing zip: "%ZIP%"
  pause
  exit /b 1
)
if not exist "%CS%" (
  echo Missing cscript: "%CS%"
  pause
  exit /b 1
)
> "%VBS%" echo Set args = WScript.Arguments
>>"%VBS%" echo zipPath = args(0)
>>"%VBS%" echo destPath = args(1)
>>"%VBS%" echo Set fso = CreateObject("Scripting.FileSystemObject")
>>"%VBS%" echo If Not fso.FolderExists(destPath) Then fso.CreateFolder destPath
>>"%VBS%" echo Set sh = CreateObject("Shell.Application")
>>"%VBS%" echo Set src = sh.NameSpace(zipPath)
>>"%VBS%" echo Set dst = sh.NameSpace(destPath)
>>"%VBS%" echo If src Is Nothing Then WScript.Quit 2
>>"%VBS%" echo If dst Is Nothing Then WScript.Quit 3
>>"%VBS%" echo dst.CopyHere src.Items, 16
>>"%VBS%" echo WScript.Quit 0
"%CS%" //nologo "%VBS%" "%ZIP%" "%DEST%"
del /f /q "%VBS%" >nul 2>&1
set "RUN=%DEST%log-lottery-portable\run.cmd"
set "NODE=%DEST%log-lottery-portable\node\node.exe"
set "INDEX=%DEST%log-lottery-portable\dist\index.html"
for /l %%i in (1,1,60) do (
  if exist "%RUN%" if exist "%NODE%" if exist "%INDEX%" goto RUN
  ping -n 2 127.0.0.1 >nul
)
echo Extract failed:
echo - "%RUN%"
echo - "%NODE%"
echo - "%INDEX%"
pause
exit /b 1
:RUN
start "" "%RUN%"
endlocal
"@ | Set-Content -Encoding ASCII $installerCmd

$files = @(
    'log-lottery-portable.zip',
    'install.cmd'
)

$fileVarLines = @()
$sourceLines = @()
for ($i = 0; $i -lt $files.Count; $i++) {
    $var = "FILE$i"
    $rel = $files[$i]
    $fileVarLines += "$var=$rel"
    $sourceLines += "%$var%=$rel"
}

$launchCmd = 'cmd.exe /c install.cmd'
$stringsLines = @(
    $fileVarLines
    "AppLaunched=`"$launchCmd`""
    "AdminQuietInstCmd=`"$launchCmd`""
    "UserQuietInstCmd=`"$launchCmd`""
) | ForEach-Object { $_ } | Where-Object { $_ -ne $null }

@"
[Version]
Class=IEXPRESS
SEDVersion=3

[Options]
PackagePurpose=InstallApp
ShowInstallProgramWindow=0
HideExtractAnimation=1
UseLongFileName=1
InsideCompressed=1
CAB_FixedSize=0
CAB_ResvCodeSigning=0
RebootMode=N
InstallPrompt=
DisplayLicense=
FinishMessage=
TargetName=$target
FriendlyName=log-lottery
AppLaunched=%AppLaunched%
PostInstallCmd=<None>
AdminQuietInstCmd=%AdminQuietInstCmd%
UserQuietInstCmd=%UserQuietInstCmd%
SourceFiles=SourceFiles

[Strings]
$(($stringsLines -join "`r`n"))

[SourceFiles]
SourceFiles0=$outDir

[SourceFiles0]
$(($sourceLines -join "`r`n"))
"@ | Set-Content -Encoding Unicode $sed

$p = Start-Process -FilePath "$env:WINDIR\System32\iexpress.exe" -ArgumentList @('/N', '/Q', $sed) -NoNewWindow -PassThru -Wait
if ($p.ExitCode -ne 0) {
    throw "IExpress failed with exit code: $($p.ExitCode)"
}
if (!(Test-Path $target)) {
    throw "Setup exe not generated: $target"
}

Write-Output $target
