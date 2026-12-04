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

if ($hasInstallableMissing) {
    $wingetPath = Find-Tool -Executables 'winget'

    if (-not $wingetPath) {
        [Console]::Error.WriteLine('[WARN] WinGet not found in PATH.')
    } elseif (-not (Test-WinGet -Path $wingetPath)) {
        [Console]::Error.WriteLine('[WARN] WinGet could not be executed.')
    } else {
        Write-Output '[INFO] WinGet is available.'
    }
}

if ($hasMissing) {
    exit 1
}

exit 0
