function Find-Tool {
    param(
        [string]$Executables
    )

    foreach ($candidate in ($Executables -split ',')) {
        $command = Get-Command -Name "$candidate.exe" -CommandType Application -ErrorAction SilentlyContinue

        if ($command) {
            return $command.Path
        }
    }

    return $null
}

function Test-WinGet {
    param(
        [string]$Path
    )

    $ErrorActionPreference = 'Stop'

    try {
        & $Path --version *> $null
        return ($LASTEXITCODE -eq 0)
    } catch {
        return $false
    }
}

$manifest = Join-Path $PSScriptRoot 'tools.txt'
if (-not (Test-Path -LiteralPath $manifest -PathType Leaf)) {
    [Console]::Error.WriteLine('[ERROR] Tool manifest not found.')
    exit 1
}

try {
    $lines = Get-Content -LiteralPath $manifest -Encoding UTF8 -ErrorAction Stop
} catch {
    [Console]::Error.WriteLine('[ERROR] Failed to read the tool manifest.')
    exit 1
}

$requirements = @(
    foreach ($line in $lines) {
        $line = $line.Trim()

        if (-not $line -or $line.StartsWith('#')) {
            continue
        }

        $fields = $line -split '[ \t]+'

        if ($fields.Count -lt 5) {
            [Console]::Error.WriteLine('[ERROR] Missing manifest fields.')
            exit 1
        }

        if ($fields.Count -gt 5) {
            [Console]::Error.WriteLine('[ERROR] Unexpected manifest fields.')
            exit 1
        }

        [PSCustomObject]@{
            Name = $fields[0]
            Executables = $fields[1]
            PackageId = $fields[3]
        }
    }
)

if ($requirements.Count -eq 0) {
    [Console]::Error.WriteLine('[ERROR] Tool manifest contains no requirements.')
    exit 1
}

$hasMissing = $false
$hasInstallableMissing = $false

foreach ($requirement in $requirements) {
    $path = Find-Tool -Executables $requirement.Executables

    if ($path) {
        Write-Output "[INFO] $($requirement.Name): $path"
    } else {
        Write-Output "[INFO] Missing $($requirement.Name)"
        $hasMissing = $true

        if ($requirement.PackageId -eq '-') {
            Write-Output "[INFO] $($requirement.Name) requires manual installation."
        } else {
            $hasInstallableMissing = $true
        }
    }
}

$wingetPath = $null

if ($hasInstallableMissing) {
    $wingetPath = Find-Tool -Executables 'winget'

    if (-not $wingetPath) {
        [Console]::Error.WriteLine('[WARN] WinGet not found in PATH.')
    } elseif (-not (Test-WinGet -Path $wingetPath)) {
        [Console]::Error.WriteLine('[WARN] WinGet could not be executed.')
        $wingetPath = $null
    } else {
        Write-Output '[INFO] WinGet is available.'
    }
}

if ($wingetPath) {
    $ErrorActionPreference = 'Stop'

    # Handle native exit codes explicitly instead of treating them as PowerShell errors.
    $PSNativeCommandUseErrorActionPreference = $false

    $hasMissing = $false

    foreach ($requirement in $requirements) {
        $path = Find-Tool -Executables $requirement.Executables

        if ($path) {
            continue
        }

        $packageId = $requirement.PackageId

        if ($packageId -eq '-') {
            $hasMissing = $true
            continue
        }

        try {
            & $wingetPath list --id $packageId --exact --source winget
            $wingetResult = $LASTEXITCODE
        } catch {
            [Console]::Error.WriteLine("[ERROR] Failed to check $packageId. $($_.Exception.Message)")
            $hasMissing = $true
            continue
        }

        if ($wingetResult -eq 0) {
            [Console]::Error.WriteLine("[WARN] $packageId is already installed. Check PATH.")
            $hasMissing = $true
            continue
        }

        # 0x8A150014 (-1978335212): APPINSTALLER_CLI_ERROR_NO_APPLICATIONS_FOUND
        # Only proceed with installation when no matching installed package is found.
        if ($wingetResult -ne -1978335212) {
            [Console]::Error.WriteLine("[ERROR] Failed to check $packageId. Exit code: $wingetResult")
            $hasMissing = $true
            continue
        }

        Write-Output "[INFO] Install $packageId..."

        try {
            & $wingetPath install --id $packageId --exact --source winget --no-upgrade
            $wingetResult = $LASTEXITCODE
        } catch {
            [Console]::Error.WriteLine("[ERROR] Failed to install $packageId. $($_.Exception.Message)")
            $hasMissing = $true
            continue
        }

        if ($wingetResult -ne 0) {
            [Console]::Error.WriteLine("[ERROR] Failed to install $packageId. Exit code: $wingetResult")
            $hasMissing = $true
            continue
        }

        $path = Find-Tool -Executables $requirement.Executables

        if ($path) {
            Write-Output "[INFO] $($requirement.Name): $path"
        } else {
            Write-Output "[INFO] Missing $($requirement.Name)"
            [Console]::Error.WriteLine('[WARN] Executable unavailable. Restart the terminal and check PATH.')
            $hasMissing = $true
        }
    }
}

Write-Output ''

if ($hasMissing) {
    [Console]::Error.WriteLine('[WARN] One or more tool requirements remain unresolved.')
} else {
    Write-Output '[INFO] All required executables are available in PATH.'
}

exit ([int]$hasMissing)
