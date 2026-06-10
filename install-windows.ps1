[CmdletBinding()]
param(
    [ValidateSet("high-vram", "balanced", "steam-deck")]
    [string]$Profile = "high-vram",

    [string]$FFVIIHookZip = "",
    [string]$GameDir = "",
    [switch]$ConfigOnly
)

$ErrorActionPreference = "Stop"
$AppId = "2909400"
$GameName = "FINAL FANTASY VII REBIRTH"
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProfileFile = Join-Path $ScriptDir "profiles\$Profile\Engine.ini"
$InputFile = Join-Path $ScriptDir "config\Input.ini"

function Get-SteamInstallPath {
    $keys = @(
        "HKCU:\Software\Valve\Steam",
        "HKLM:\Software\WOW6432Node\Valve\Steam",
        "HKLM:\Software\Valve\Steam"
    )

    foreach ($key in $keys) {
        try {
            $path = (Get-ItemProperty -Path $key -ErrorAction Stop).InstallPath
            if ($path -and (Test-Path $path)) {
                return $path
            }
        } catch {
            continue
        }
    }

    $default = "${env:ProgramFiles(x86)}\Steam"
    if (Test-Path $default) {
        return $default
    }

    return $null
}

function Get-SteamLibraries([string]$SteamPath) {
    $libraries = New-Object System.Collections.Generic.List[string]
    if ($SteamPath -and (Test-Path $SteamPath)) {
        $libraries.Add($SteamPath)
        $vdf = Join-Path $SteamPath "steamapps\libraryfolders.vdf"
        if (Test-Path $vdf) {
            foreach ($line in Get-Content $vdf) {
                if ($line -match '"path"\s+"([^"]+)"') {
                    $libraries.Add(($Matches[1] -replace '\\\\', '\'))
                }
            }
        }
    }
    return $libraries
}

function Find-GameDir {
    if ($GameDir) {
        return $GameDir
    }

    $steamPath = Get-SteamInstallPath
    foreach ($library in Get-SteamLibraries $steamPath) {
        $candidate = Join-Path $library "steamapps\common\$GameName"
        if (Test-Path (Join-Path $candidate "End\Binaries\Win64")) {
            return $candidate
        }
    }

    return $null
}

function Install-FFVIIHook([string]$HookZip, [string]$Win64Dir) {
    if (-not (Test-Path $HookZip)) {
        throw "FFVIIHook archive not found: $HookZip"
    }

    $temp = Join-Path ([System.IO.Path]::GetTempPath()) ("ffviihook-" + [System.Guid]::NewGuid())
    New-Item -ItemType Directory -Path $temp | Out-Null

    try {
        Expand-Archive -Path $HookZip -DestinationPath $temp -Force
        $dll = Get-ChildItem -Path $temp -Recurse -Filter "xinput1_3.dll" | Select-Object -First 1
        if (-not $dll) {
            throw "Could not find xinput1_3.dll in FFVIIHook archive."
        }

        $target = Join-Path $Win64Dir "xinput1_3.dll"
        if (Test-Path $target) {
            $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
            Copy-Item $target "$target.backup-$stamp" -Force
        }

        Copy-Item -Path $($dll.FullName) -Destination $target -Force
    } finally {
        Remove-Item $temp -Recurse -Force -ErrorAction SilentlyContinue
    }
}

if (-not (Test-Path $ProfileFile)) {
    throw "Profile not found: $ProfileFile"
}

if (-not (Test-Path $InputFile)) {
    throw "Input config missing: $InputFile"
}

$ResolvedGameDir = Find-GameDir
if (-not $ResolvedGameDir) {
    throw "Could not find $GameName. Pass -GameDir."
}

$Win64Dir = Join-Path $ResolvedGameDir "End\Binaries\Win64"
$ConfigDir = Join-Path $env:USERPROFILE "Documents\My Games\$GameName\Saved\Config\WindowsNoEditor"
$BackupDir = Join-Path $ConfigDir ("_CorelLODFix_Backup_" + (Get-Date -Format "yyyyMMdd-HHmmss"))

New-Item -ItemType Directory -Path $ConfigDir -Force | Out-Null
New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null

foreach ($file in @("Engine.ini", "Input.ini", "GameUserSettings.ini")) {
    $path = Join-Path $ConfigDir $file
    if (Test-Path $path) {
        Copy-Item $path (Join-Path $BackupDir $file) -Force
    }
}

Copy-Item $ProfileFile (Join-Path $ConfigDir "Engine.ini") -Force
Copy-Item $InputFile (Join-Path $ConfigDir "Input.ini") -Force

if (-not $ConfigOnly) {
    if ($FFVIIHookZip) {
        Install-FFVIIHook -HookZip $FFVIIHookZip -Win64Dir $Win64Dir
    } elseif (-not (Test-Path (Join-Path $Win64Dir "xinput1_3.dll"))) {
        Write-Warning "FFVIIHook is not installed. Pass -FFVIIHookZip or install xinput1_3.dll manually."
    }
}

Write-Host "Installed FFVII Rebirth Corel LOD Fix."
Write-Host "Profile:   $Profile"
Write-Host "Game:      $ResolvedGameDir"
Write-Host "Config:    $ConfigDir"
Write-Host "Backup:    $BackupDir"
Write-Host "FFVIIHook: $(Join-Path $Win64Dir 'xinput1_3.dll')"
Write-Host ""
Write-Host "In-game verification:"
Write-Host "1. Press P to open console."
Write-Host "2. Query: r.MassiveEnvironment.SimpleInstanceLODScale"
