<#
.SYNOPSIS
    Compiles OAfterglow Papyrus scripts and optionally packages a MO2/Vortex archive.

.EXAMPLE
    .\tools\Build-Mod.ps1 -SkyrimDir "C:\Program Files (x86)\Steam\steamapps\common\Skyrim Special Edition"

.EXAMPLE
    .\tools\Build-Mod.ps1 -SkyrimDir "D:\Games\Skyrim Special Edition" -Package
#>
param(
    [string]$SkyrimDir = "",
    [string]$ExtraImportDir = "",
    [switch]$Package
)

$ErrorActionPreference = "Stop"
$ProgressPreference    = "SilentlyContinue"
$RepoRoot   = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$SourceDir  = Join-Path $RepoRoot "Data\Source\Scripts"
$OutDir     = Join-Path $RepoRoot "Data\Scripts"
$StubsDir   = Join-Path $RepoRoot "tools\stubs"
$DistDir    = Join-Path $RepoRoot "dist"

if (-not $SkyrimDir) {
    $candidates = @(
        "C:\Program Files (x86)\Steam\steamapps\common\Skyrim Special Edition",
        "D:\SteamLibrary\steamapps\common\Skyrim Special Edition",
        "E:\SteamLibrary\steamapps\common\Skyrim Special Edition"
    )
    foreach ($c in $candidates) {
        if (Test-Path (Join-Path $c "Papyrus Compiler\PapyrusCompiler.exe")) {
            $SkyrimDir = $c
            break
        }
    }
}

if (-not $SkyrimDir) {
    Write-Error "Could not locate Skyrim Special Edition. Pass -SkyrimDir '<path to Skyrim SE>'."
    exit 1
}

$Compiler = Join-Path $SkyrimDir "Papyrus Compiler\PapyrusCompiler.exe"
$Flags    = Join-Path $SkyrimDir "Data\Source\Scripts\TESV_Papyrus_Flags.flg"
if (-not (Test-Path $Flags)) {
    $Flags = Join-Path $SkyrimDir "Data\Scripts\Source\TESV_Papyrus_Flags.flg"
}

if (-not (Test-Path $Compiler)) {
    Write-Error "PapyrusCompiler.exe not found at: $Compiler (Make sure Creation Kit SE is installed)."
    exit 1
}
if (-not (Test-Path $Flags)) {
    Write-Error "TESV_Papyrus_Flags.flg not found under $SkyrimDir\Data\. Extract Scripts.zip from Creation Kit first."
    exit 1
}

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

# Build import search path (project source -> optional mod headers -> vanilla/SKSE source -> compile stubs)
$imports = @($SourceDir)
if ($ExtraImportDir -and (Test-Path $ExtraImportDir)) {
    $imports += $ExtraImportDir
}
foreach ($vanillaSrc in @(
    (Join-Path $SkyrimDir "Data\Source\Scripts"),
    (Join-Path $SkyrimDir "Data\Scripts\Source")
)) {
    if (Test-Path $vanillaSrc) {
        $imports += $vanillaSrc
    }
}
$imports += $StubsDir
$importArg = ($imports | Select-Object -Unique) -join ";"

$scripts = @(
    "OAG_Storage.psc",
    "OAG_ArousalBridge.psc",
    "OAG_Chatter.psc",
    "OAG_MoodEffectScript.psc",
    "OAG_Controller.psc",
    "OAG_PlayerAlias.psc",
    "OAG_MCM.psc"
)

Write-Host "Compiling OAfterglow Papyrus scripts..." -ForegroundColor Cyan
foreach ($s in $scripts) {
    $srcPath = Join-Path $SourceDir $s
    Write-Host "  -> $s"
    & $Compiler $srcPath "-f=$Flags" "-i=$importArg" "-o=$OutDir" "-optimize"
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Compilation failed for $s (exit code $LASTEXITCODE)."
        exit $LASTEXITCODE
    }
}

Write-Host "All OAfterglow scripts compiled cleanly to $OutDir" -ForegroundColor Green

if ($Package) {
    New-Item -ItemType Directory -Force -Path $DistDir | Out-Null
    $zipPath = Join-Path $DistDir "OAfterglow-v0.1.0.zip"
    if (Test-Path $zipPath) { Remove-Item $zipPath -Force }

    $stage = Join-Path $DistDir "stage"
    if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
    New-Item -ItemType Directory -Force -Path (Join-Path $stage "Scripts") | Out-Null
    New-Item -ItemType Directory -Force -Path (Join-Path $stage "Source\Scripts") | Out-Null

    Copy-Item (Join-Path $OutDir "OAG_*.pex") (Join-Path $stage "Scripts\")
    Copy-Item (Join-Path $SourceDir "OAG_*.psc") (Join-Path $stage "Source\Scripts\")
    $mcmDir = Join-Path $RepoRoot "Data\MCM"
    if (Test-Path $mcmDir) {
        Copy-Item -Recurse $mcmDir (Join-Path $stage "MCM")
    }

    $espPath = Join-Path $RepoRoot "Data\OAfterglow.esp"
    if (Test-Path $espPath) {
        Copy-Item $espPath $stage
    } else {
        Write-Warning "Data\OAfterglow.esp not found yet — generate it via tools\GenerateOAfterglowESP.pas first to include it in the archive."
    }

    Compress-Archive -Path (Join-Path $stage "*") -DestinationPath $zipPath
    Remove-Item $stage -Recurse -Force
    Write-Host "Packaged MO2/Vortex archive: $zipPath" -ForegroundColor Green
}
