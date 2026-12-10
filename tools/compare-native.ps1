param(
    [Parameter(Mandatory)][string]$WindUI,
    [ValidateRange(3, 40)][int]$Samples = 12
)

$ErrorActionPreference = 'Stop'
$candidate = (Resolve-Path -LiteralPath $WindUI).Path
Push-Location (Split-Path $PSScriptRoot -Parent)
try {
    $emulator = if ($IsLinux) { '.dev-tools/ree/ree' } else { '.dev-tools/ree/ree.exe' }
    $output = '.dev-tools/comparison'
    New-Item -ItemType Directory -Path $output -Force | Out-Null
    $rows = foreach ($count in @(0, 25, 100, 300)) {
        for ($sample = 1; $sample -le $Samples; $sample++) {
            $order = if ($sample % 2) { @('Monolith', 'WindUI') } else { @('WindUI', 'Monolith') }
            foreach ($library in $order) {
                $context = @{ Library = $library; Controls = $count } | ConvertTo-Json -Compress
                $clock = [Diagnostics.Stopwatch]::StartNew()
                $result = & $emulator run --offline --seconds 3 --rojo tests/runtime.project.json --mount "ReplicatedStorage/WindUI=$candidate" --context $context --harness tests/comparison.harness.luau
                $exitCode = $LASTEXITCODE
                $clock.Stop()
                $result | Set-Content -Encoding utf8 (Join-Path $output "$library-$count-$sample.json")
                $report = $result | ConvertFrom-Json
                if ($exitCode -or $report.status -ne 'ok' -or $report.errors -ne 0) {
                    throw "$library failed the $count-control fixture. See $output."
                }
                $line = $report.output | Where-Object { $_.kind -eq 'print' -and $_.message -match '^\{' } | Select-Object -Last 1
                if (!$line) { throw "$library did not emit measurements." }
                $metrics = $line.message | ConvertFrom-Json -AsHashtable
                $metrics.Library = $library
                $metrics.Controls = $count
                $metrics.Sample = $sample
                $metrics.processWallMs = $clock.Elapsed.TotalMilliseconds
                [pscustomobject]$metrics
            }
        }
    }
    $rows | ConvertTo-Json -Depth 5 | Set-Content -Encoding utf8 (Join-Path $output 'samples.json')
    $metrics = @('coldMs', 'warmMs', 'windowMs', 'controlsMs', 'dropdownMs', 'processWallMs', 'windowNodes', 'controlNodes', 'dropdownNodes', 'dropdownOpenNodes', 'remainingNodes')
    $summary = foreach ($group in ($rows | Group-Object Library,Controls)) {
        foreach ($metric in $metrics) {
            $values = @($group.Group | ForEach-Object { $_.$metric } | Where-Object { $null -ne $_ } | Sort-Object)
            if ($values.Count -eq 0) { continue }
            if ($metric -in @('coldMs', 'warmMs', 'windowMs', 'controlsMs', 'dropdownMs') -and $values[-1] -eq 0) {
                continue
            }
            $left = [Math]::Floor(($values.Count - 1) / 2)
            $right = [Math]::Ceiling(($values.Count - 1) / 2)
            [pscustomobject]@{
                library = $group.Group[0].Library
                controls = $group.Group[0].Controls
                metric = $metric
                median = ($values[$left] + $values[$right]) / 2
                p95 = $values[[Math]::Ceiling($values.Count * 0.95) - 1]
                samples = $values.Count
            }
        }
    }
    $summary | Export-Csv (Join-Path $output 'summary.csv')
    $summary | Format-Table
} finally {
    Pop-Location
}
