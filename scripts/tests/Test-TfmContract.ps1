param()

$ErrorActionPreference = 'Stop'

$repoRoot = Resolve-Path (Join-Path $PSScriptRoot '..\..')
$failures = New-Object System.Collections.Generic.List[string]

function Assert-Condition {
    param(
        [bool]$Condition,
        [string]$Message
    )

    if (-not $Condition) {
        $script:failures.Add($Message)
    }
}

$files = @{
    Readme = Join-Path $repoRoot 'README.md'
    CliProject = Join-Path $repoRoot 'TidalCLI\TidalCLI.csproj'
    CliDiagnosticsTests = Join-Path $repoRoot 'tests\Tidalarr.Tests\CLI\CLIDiagnosticsTests.cs'
    CliArgParsingTests = Join-Path $repoRoot 'tests\Tidalarr.Tests\CLI\CLIArgParsingTests.cs'
    PluginProject = Join-Path $repoRoot 'src\Tidalarr\Tidalarr.csproj'
    PluginManifest = Join-Path $repoRoot 'plugin.json'
}

foreach ($path in $files.Values) {
    Assert-Condition (Test-Path $path) "Missing file: $path"
}

if ($failures.Count -eq 0) {
    $readme = Get-Content -Raw $files.Readme
    $cliProject = Get-Content -Raw $files.CliProject
    $cliDiagnosticsTests = Get-Content -Raw $files.CliDiagnosticsTests
    $cliArgParsingTests = Get-Content -Raw $files.CliArgParsingTests
    $pluginProject = Get-Content -Raw $files.PluginProject
    $pluginManifest = Get-Content -Raw $files.PluginManifest | ConvertFrom-Json

    Assert-Condition ($pluginProject -match '<TargetFramework>net10\.0</TargetFramework>') `
        'Tidalarr plugin must target net10.0.'
    Assert-Condition ($pluginManifest.targetFramework -eq 'net10.0') `
        'Plugin manifest must target net10.0.'

    Assert-Condition ($cliProject -match '<TargetFramework>net10\.0</TargetFramework>') `
        'TidalCLI must target net10.0.'
    Assert-Condition ($readme -notmatch 'net9\.0') `
        'README must not describe TidalCLI as net9.0.'
    Assert-Condition ($cliDiagnosticsTests -notmatch 'net9\.0') `
        'CLIDiagnosticsTests must resolve the CLI from the net10.0 output path.'
    Assert-Condition ($cliArgParsingTests -notmatch 'net9\.0') `
        'CLIArgParsingTests must resolve the CLI from the net10.0 output path.'
}

if ($failures.Count -gt 0) {
    Write-Host 'FAIL: TFM contract'
    foreach ($failure in $failures) {
        Write-Host " - $failure"
    }
    exit 1
}

Write-Host 'PASS: TFM contract'
