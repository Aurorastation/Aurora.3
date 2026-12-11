
param (
    [string]$OutDir
)

# if you want to run this script but it opens in notepad
# you may want to right click it and "run with powershell"

# relaunch in 32-bit powershell if currently running in 64-bit
if ([Environment]::Is64BitProcess) {
    $PowerShell32 = "$env:SystemRoot\SysWOW64\WindowsPowerShell\v1.0\powershell.exe"
    & $PowerShell32 -ExecutionPolicy Bypass -File $MyInvocation.MyCommand.Path @PSBoundParameters @args
    exit
}

$RepoRoot = (Resolve-Path "$PSScriptRoot/../..").Path
if (-not $OutDir) {
    $OutDir = Join-Path $RepoRoot "data/starmap_variants"
}

# script explanation
Write-Host "*****"
Write-Host ""
Write-Host "This script renders the galactic starmap to png images, e.g. for the wiki."
Write-Host "It renders every variant (sizes, styles, etc.) defined in 'tools/bapi/starmap_variants.jsonc',"
Write-Host "from the starmap data in 'code/modules/overmap/starmap/starmap.jsonc'."
Write-Host "Edit the variants file to add or change variants; no recompiling needed."
Write-Host ""
Write-Host "Output directory defaults to 'data/starmap_variants' in the repo, and can be set with -OutDir."
Write-Host ""
Write-Host "Example usage:"
Write-Host "./starmap.ps1"
Write-Host "./starmap.ps1 -OutDir D:/starmap_images"
Write-Host ""
Write-Host "*****"
Write-Host ""

# find path to bapi.dll
if (Test-Path "$RepoRoot/rust/bapi/target/i686-pc-windows-msvc/release/bapi.dll") {
	$BapiPath = "$RepoRoot/rust/bapi/target/i686-pc-windows-msvc/release/bapi.dll"
} elseif (Test-Path "$RepoRoot/rust/bapi/target/i686-pc-windows-msvc/debug/bapi.dll") {
	$BapiPath = "$RepoRoot/rust/bapi/target/i686-pc-windows-msvc/debug/bapi.dll"
} elseif (Test-Path "$RepoRoot/bapi.dll") {
	$BapiPath = "$RepoRoot/bapi.dll"
} else {
	Write-Host "Cannot find bapi."
	Read-Host -Prompt "Press Enter to exit..."
	exit 1
}
# the path goes into a C# string below, where backslashes would be escape sequences
$BapiPath = $BapiPath -replace '\\', '/'

# run ffi function from bapi.dll
Write-Host "Executing..."
$Rendered = -1
$BapiExecutionTime = Measure-Command {
    # load the dll into powershell natively
    $Signature = @"
    [DllImport("$BapiPath", CallingConvention = CallingConvention.StdCall)]
    public static extern int starmap_variants_ffi(string repo_root, string out_dir);
"@
    try {
        Add-Type -MemberDefinition $Signature -Name "BapiStarmap" -Namespace "RustTools" -ErrorAction Stop
    } catch {
        # already loaded in this PowerShell session, safely ignore; otherwise show the error
        if ($_.Exception.Message -notmatch "already exists") {
            Write-Host $_.Exception.Message
        }
    }

    # call the rust function natively
    Write-Host "rendering into $OutDir..."
    $script:Rendered = [RustTools.BapiStarmap]::starmap_variants_ffi($RepoRoot, $OutDir)
}

# done
if ($Rendered -lt 0) {
    Write-Host "Failed! See the error above."
} else {
    Write-Host "Done! Rendered $Rendered images into $OutDir"
}
Write-Host ("Took {0} seconds, or {1} milliseconds in total." -f $BapiExecutionTime.Seconds,$BapiExecutionTime.Milliseconds)
Write-Host "*****"
Read-Host -Prompt "Press Enter to exit..."
