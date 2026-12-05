# Runs tests/run-tests.sh in WSL distro AlmaLinux-10 from the repo root, passing its exit code through (2 if WSL or the distro is missing); usage: pwsh tests/run-tests.ps1 [-Path <folder of .cfg files>]
[CmdletBinding()]
Param (
    [Parameter(Mandatory = $false, Position = 0)][ValidateNotNullOrEmpty()][String]$Path
)

Set-StrictMode -Version Latest

$Distro   = 'AlmaLinux-10'
$RepoRoot = Split-Path -Path $PSScriptRoot -Parent

# Determine if wsl.exe is missing
If ($null -eq (Get-Command -Name 'wsl.exe' -CommandType Application -ErrorAction SilentlyContinue)) {
    # wsl.exe is missing; report it and exit 2
    Write-Error -Message "wsl.exe not found. Install WSL and the distro with: wsl --install $Distro" -Category NotInstalled -ErrorAction Continue
    Exit 2
}

# Ask wsl.exe for UTF-8 output; it writes UTF-16LE on many builds, so strip any NULs as well
$PreviousWslUtf8 = $env:WSL_UTF8
$env:WSL_UTF8 = '1'
Try {
    $Installed = @(& wsl.exe --list --quiet 2>$null) | ForEach-Object { ($_ -replace "`0", '').Trim() } | Where-Object { $_ -ne '' }
} Finally {
    $env:WSL_UTF8 = $PreviousWslUtf8
}

# Determine if the distro is missing
If ($Installed -notcontains $Distro) {
    # Distro is missing; report it and exit 2
    Write-Error -Message "WSL distro '$Distro' is not installed. Install it with: wsl --install $Distro" -Category NotInstalled -ErrorAction Continue
    Exit 2
}

# Build the arguments; translate a Windows folder to its WSL path when one is given
$WslArguments = @('-d', $Distro, '-u', 'root', '--cd', $RepoRoot, '--exec', 'sh', 'tests/run-tests.sh')
# Determine if a folder was given
If ($PSBoundParameters.ContainsKey('Path')) {
    # Determine if the folder is missing
    If (-not (Test-Path -LiteralPath $Path -PathType Container)) {
        # Folder is missing; report it and exit 2
        Write-Error -Message "Folder not found: $Path" -Category ObjectNotFound -ErrorAction Continue
        Exit 2
    }
    $WindowsPath = (Resolve-Path -LiteralPath $Path).ProviderPath
    $WslOutput   = @(& wsl.exe -d $Distro -u root --exec wslpath -a -u $WindowsPath)
    $WslPath     = $WslOutput | Select-Object -First 1
    # Determine if the translation failed
    If (($LASTEXITCODE -ne 0) -or [String]::IsNullOrWhiteSpace($WslPath)) {
        # Translation failed; report it and exit 2
        Write-Error -Message "Could not translate '$WindowsPath' to a WSL path." -Category InvalidResult -ErrorAction Continue
        Exit 2
    }
    $WslArguments += $WslPath.Trim()
}

# Run the suite and pass its exit code on
& wsl.exe @WslArguments
Exit $LASTEXITCODE
