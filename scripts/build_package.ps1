<#
.SYNOPSIS
    Builds the clean Windows 7 (v3) driver package for the HP Smart Tank 790
    directly from HP's official HPEasyStart Webpack installer (.exe).

.PARAMETER WebpackExe
    Path to the downloaded HP EasyStart ST790 Webpack executable
    (e.g. HPEasyStart-17.6.9-ST790_55_5_5133_1_Webpack.exe).

.PARAMETER OutputDir
    Output directory for the generated folder and ZIP archive. Defaults to .\dist.

.EXAMPLE
    .\scripts\build_package.ps1 -WebpackExe .\HPEasyStart-17.6.9-ST790_55_5_5133_1_Webpack.exe
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$WebpackExe,

    [Parameter(Mandatory = $false)]
    [string]$OutputDir
)

$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRoot = Split-Path -Parent $ScriptDir
$InstallerBat = Join-Path $ScriptDir "install_st790_win7.bat"

if (-not $OutputDir) {
    $OutputDir = Join-Path $RepoRoot "dist"
}

$PkgName = "ST790-Win7-Print-v3"
$PkgDir = Join-Path $OutputDir $PkgName
$ZipPath = Join-Path $OutputDir "$PkgName.zip"

if (-not (Test-Path -LiteralPath $WebpackExe)) {
    throw "File not found: $WebpackExe"
}

if (-not (Test-Path -LiteralPath $InstallerBat)) {
    throw "Missing installer script: $InstallerBat"
}

$SevenZip = Get-Command "7z" -ErrorAction SilentlyContinue
if (-not $SevenZip) {
    $Default7z = "C:\Program Files\7-Zip\7z.exe"
    if (Test-Path -LiteralPath $Default7z) {
        $SevenZipPath = $Default7z
    } else {
        throw "7-Zip (7z.exe) is required. Install 7-Zip from https://www.7-zip.org/ and try again."
    }
} else {
    $SevenZipPath = $SevenZip.Source
}

Write-Host "[1/4] Verifying archive contents..."
$ListOutput = & $SevenZipPath l -t7z $WebpackExe 2>&1 | Out-String
if ($ListOutput -notmatch "Driver[\\/]hpygid35\.inf") {
    throw "This executable does not contain Driver\hpygid35.inf. Download the full HPEasyStart ST790 Webpack (e.g. HPEasyStart-17.6.9-ST790_55_5_5133_1_Webpack.exe), not the PSA-only package."
}

$TmpDir = Join-Path ([System.IO.Path]::GetTempPath()) ("st790-build-" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $TmpDir | Out-Null

try {
    Write-Host "[2/4] Extracting signed v3 driver files from HP Webpack..."
    $ExtractTargets = @(
        "Driver\hpygid35.inf",
        "Driver\hpygid35.cat",
        "Driver\hpygid35.ini",
        "Driver\hpygid35-pipelineconfig.xml",
        "Driver\hpygidDataMap.xml",
        "Driver\hpygidMN35.gpd",
        "Driver\hpst_790.gpd",
        "Driver\hpst_790_features.gpd",
        "Driver\LOCALE.GPD",
        "Driver\MSXPSINC.GPD",
        "Driver\STDDTYPE.GDL",
        "Driver\STDNAMES.GPD",
        "Driver\STDSCHEM.GDL",
        "Driver\STDSCHMX.GDL",
        "Driver\HPRestStub.INF",
        "Driver\HPRestStub.CAT",
        "Driver\HPeSCLScan.INF",
        "Driver\hpesclscan.CAT",
        "Driver\HPScanDrvConfig.XML",
        "Driver\drivers\scanner",
        "Driver\amd64\hpbxpsrender_x64.cab",
        "Driver\amd64\hpgidudmio_x64.cab",
        "Driver\amd64\hpfime53.dll",
        "Driver\amd64\hpUIMDDialog35.dll",
        "Driver\amd64\hpygiddrv35.dll",
        "Driver\amd64\hpygidres35.dll",
        "Driver\amd64\hpygidUI35.dll",
        "Driver\amd64\hpinkcoi3854.dll",
        "Driver\amd64\hpinkins3854.exe",
        "Driver\amd64\hpinksts3854.dll",
        "Driver\amd64\hpinksts3854LM.dll",
        "Driver\amd64\mxdwdrv.dll",
        "Driver\amd64\xpssvcs.dll",
        "Driver\amd64\UNIDRV.DLL",
        "Driver\amd64\UNIDRV.HLP",
        "Driver\amd64\UNIDRVUI.DLL",
        "Driver\amd64\UNIRES.DLL",
        "Driver\i386\hpbxpsrender_x86.cab",
        "Driver\i386\hpgidudmio_x86.cab",
        "Driver\i386\hpfime53.dll",
        "Driver\i386\hpUIMDDialog35.dll",
        "Driver\i386\hpygiddrv35.dll",
        "Driver\i386\hpygidres35.dll",
        "Driver\i386\hpygidUI35.dll",
        "Driver\i386\hpinkcoi3854.dll",
        "Driver\i386\hpinkins3854.exe",
        "Driver\i386\hpinksts3854.dll",
        "Driver\i386\hpinksts3854LM.dll",
        "Driver\i386\mxdwdrv.dll",
        "Driver\i386\xpssvcs.dll",
        "Driver\i386\UNIDRV.DLL",
        "Driver\i386\UNIDRV.HLP",
        "Driver\i386\UNIDRVUI.DLL",
        "Driver\i386\UNIRES.DLL"
    )

    & $SevenZipPath x -t7z -y "-o$TmpDir" $WebpackExe @ExtractTargets | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw "7-Zip extraction failed with exit code $LASTEXITCODE."
    }

    Write-Host "[3/4] Assembling $PkgDir..."
    if (Test-Path -LiteralPath $PkgDir) {
        Remove-Item -LiteralPath $PkgDir -Recurse -Force
    }
    New-Item -ItemType Directory -Path $PkgDir -Force | Out-Null
    Copy-Item -Path (Join-Path $TmpDir "Driver\*") -Destination $PkgDir -Recurse -Force
    Copy-Item -LiteralPath $InstallerBat -Destination (Join-Path $PkgDir "install_st790_win7.bat") -Force

    Write-Host "[4/4] Creating portable ZIP archive..."
    if (Test-Path -LiteralPath $ZipPath) {
        Remove-Item -LiteralPath $ZipPath -Force
    }
    Compress-Archive -Path $PkgDir -DestinationPath $ZipPath -Force

    Write-Host ""
    Write-Host "[OK] Package built successfully:"
    Write-Host "  Folder : $PkgDir"
    Write-Host "  Archive: $ZipPath"
    Write-Host "Copy the folder or ZIP to your Windows 7 machine and run install_st790_win7.bat as Administrator."
}
finally {
    if (Test-Path -LiteralPath $TmpDir) {
        Remove-Item -LiteralPath $TmpDir -Recurse -Force
    }
}
