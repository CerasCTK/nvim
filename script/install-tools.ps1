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

foreach ($requirement in $requirements) {
    $path = Find-Tool -Executables $requirement.Executables

    if ($path) {
        Write-Output "[INFO] $($requirement.Name): $path"
    } else {
        Write-Output "[INFO] Missing $($requirement.Name)"
        $hasMissing = $true
    }
}

if ($hasMissing) {
    exit 1
}

exit 0
