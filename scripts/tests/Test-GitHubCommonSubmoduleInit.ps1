$ErrorActionPreference = 'Stop'

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path
$workflowPath = Join-Path $repoRoot '.github/workflows/ci.yml'
$gitmodulesPath = Join-Path $repoRoot '.gitmodules'

function Assert-Condition {
    param(
        [bool]$Condition,
        [string]$Message
    )

    if (-not $Condition) {
        throw $Message
    }
}

Assert-Condition (Test-Path -LiteralPath $workflowPath) "Missing GitHub CI mirror workflow: $workflowPath"
Assert-Condition (Test-Path -LiteralPath $gitmodulesPath) "Missing .gitmodules: $gitmodulesPath"

$workflow = Get-Content -LiteralPath $workflowPath -Raw
$gitmodules = Get-Content -LiteralPath $gitmodulesPath -Raw
$nonCommentWorkflow = ((Get-Content -LiteralPath $workflowPath) | Where-Object { $_ -notmatch '^\s*#' }) -join "`n"

Assert-Condition ($gitmodules -match 'https://github\.com/LukeWarmSodas/Lidarr\.Plugin\.Common\.git') `
    '.gitmodules must point to the forked Common repository.'
Assert-Condition ($nonCommentWorkflow -notmatch 'submodules:\s*recursive') `
    'GitHub CI must initialize the forked Common submodule explicitly.'
Assert-Condition ($nonCommentWorkflow -match 'submodules:\s*false') `
    'GitHub CI should checkout with submodules: false, then initialize Common explicitly.'
Assert-Condition ($nonCommentWorkflow -match 'github_url="https://github\.com/LukeWarmSodas/Lidarr\.Plugin\.Common\.git"') `
    'GitHub CI must use the forked Common repository.'
Assert-Condition ($nonCommentWorkflow -match 'git submodule set-url -- "\$common_path" "\$github_url"') `
    'GitHub CI must set the Common submodule URL before submodule update.'
Assert-Condition ($nonCommentWorkflow -match 'git submodule update --init -- "\$common_path"') `
    'GitHub CI must initialize only ext/Lidarr.Plugin.Common after setting the URL.'
Assert-Condition ($nonCommentWorkflow -notmatch 'git submodule update[^\r\n]*--depth') `
    'GitHub CI must not shallow-fetch Common; plugin gitlinks can point at commits outside the current branch.'

Write-Host 'PASS: GitHub Common submodule init contract'
