param([Parameter(Mandatory=$true)][string]$EngineRoot, [string]$Blender="blender")
$ErrorActionPreference="Stop"
$Project=Split-Path $PSScriptRoot -Parent
$Editor=Join-Path $EngineRoot "Engine/Binaries/Win64/UnrealEditor-Cmd.exe"
$Build=Join-Path $EngineRoot "Engine/Build/BatchFiles/Build.bat"
if (!(Test-Path $Editor) -or !(Test-Path $Build)) { throw "EngineRoot must contain Unreal Engine 5.6 Editor and build tools." }
& $Blender --background --factory-startup --python-exit-code 1 --python "$Project/Tools/prepare_assets.py" --
if ($LASTEXITCODE -ne 0) { throw "Blender preparation failed" }
& $Build NexoMMORPGEditor Win64 Development "$Project/NexoMMORPG.uproject" -WaitMutex
if ($LASTEXITCODE -ne 0) { throw "Native Editor target failed to compile" }
& $Editor "$Project/NexoMMORPG.uproject" -run=pythonscript "-script=$Project/Tools/import_assets.py" -unattended -nosplash
if ($LASTEXITCODE -ne 0) { throw "Unreal asset import failed" }

& $Editor "$Project/NexoMMORPG.uproject" -run=pythonscript "-script=$Project/Tools/ue_smoke.py" -unattended -nosplash
if ($LASTEXITCODE -ne 0) { throw "Unreal asset smoke failed" }
$ImportReport=Get-Content "$Project/Saved/NexoQA/import-report.json" -Raw | ConvertFrom-Json
$SmokeReport=Get-Content "$Project/Saved/NexoQA/asset-smoke-report.json" -Raw | ConvertFrom-Json
if ($ImportReport.status -ne "unreal-import-pass" -or $SmokeReport.status -ne "unreal-asset-smoke-pass") { throw "Unreal evidence gate did not pass" }
Write-Host "Unreal build/import/asset smoke completed; runtime and networking acceptance remain separate."
