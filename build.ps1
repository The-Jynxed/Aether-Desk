# Builds Aether Desk into dist\Aether Desk. Copies nothing into the game or Mod Organizer.
#   powershell -ExecutionPolicy Bypass -File build.ps1
param(
    [string]$GameDir = 'D:\SteamLibrary\steamapps\common\Skyrim Special Edition',
    [string]$ModsDir = 'D:\Games\Skyrim SE Data\mods',
    # Spriggit and its .NET SDK, shared with Threefold Casting
    [string]$ToolsDir = (Join-Path $PSScriptRoot '..\Threefold Casting\tools')
)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$ToolsDir = (Resolve-Path $ToolsDir).Path
$dist = Join-Path $root 'dist\Aether Desk'
$env:DOTNET_ROOT = Join-Path $ToolsDir 'dotnet'
$env:PATH = $env:DOTNET_ROOT + ';' + $env:PATH

function Run($exe, $argList) {
    & $exe @argList | Out-Host
    if ($LASTEXITCODE -ne 0) { throw "$exe failed ($LASTEXITCODE)" }
}

if (Test-Path $dist) { Remove-Item -Recurse -Force $dist }
New-Item -ItemType Directory -Force (Join-Path $dist 'Scripts\Source') | Out-Null

Run (Join-Path $ToolsDir 'spriggit\Spriggit.CLI.exe') @('deserialize',
    '-i', (Join-Path $root 'plugin\AetherDesk'), '-o', (Join-Path $dist 'AetherDesk.esp'),
    '-d', (Join-Path $GameDir 'Data'))

$src = Join-Path $root 'scripts\Source'
$imports = @($src,
    (Join-Path $ModsDir 'PapyrusUtil SE - Modders Scripting Utility Functions\Source\Scripts'),
    (Join-Path $ModsDir 'skse\Scripts\Source'),
    (Join-Path $GameDir 'Data\Source\Scripts')) -join ';'
Run (Join-Path $GameDir 'Papyrus Compiler\PapyrusCompiler.exe') @($src, '-all',
    '-f=TESV_Papyrus_Flags.flg', "-i=$imports", ('-o=' + (Join-Path $dist 'Scripts')))
Copy-Item (Join-Path $src '*.psc') (Join-Path $dist 'Scripts\Source')

Copy-Item -Recurse (Join-Path $root 'data\*') $dist

# The window. MTASC 1.15 goes in tools\mtasc (see README.md); it is only needed to build.
$ui = Join-Path $dist 'Interface\aetherdesk'
New-Item -ItemType Directory -Force $ui | Out-Null
Run (Join-Path $root 'tools\mtasc\mtasc.exe') @('-version', '8', '-strict', '-main',
    '-header', '1280:720:30', '-cp', (Join-Path $root 'interface'),
    '-swf', (Join-Path $ui 'shell.swf'), 'AetherShell.as')
if (-not (Test-Path (Join-Path $ui 'shell.swf'))) { throw 'MTASC made no shell.swf' }
Write-Host "Built: $dist"
