param(
    [string]$StartDate = '2026-08-20'
)

$ErrorActionPreference = 'Stop'
$culture = [Globalization.CultureInfo]::InvariantCulture
$dateFormat = 'yyyy-MM-dd'
$endDate = [datetime]::ParseExact('2026-11-20', $dateFormat, $culture)

try {
    $start = [datetime]::ParseExact($StartDate, $dateFormat, $culture)
}
catch {
    throw "StartDate must use yyyy-MM-dd format: $StartDate"
}

if ($start -gt $endDate) {
    throw 'StartDate must be on or before 2026-11-20.'
}

$repoRootOutput = & git rev-parse --show-toplevel 2>$null
if ($LASTEXITCODE -ne 0) {
    throw 'Run this script from inside a Git repository.'
}

$repoRoot = (Resolve-Path -LiteralPath $repoRootOutput).Path
Push-Location $repoRoot
try {
    & git diff --cached --quiet
    if ($LASTEXITCODE -eq 1) {
        throw 'The Git index has staged changes. Commit or unstage them before running this script.'
    }
    if ($LASTEXITCODE -ne 0) {
        throw 'Could not check the Git index.'
    }

    $progressPath = Join-Path $repoRoot 'progress.log'
    for ($day = $start; $day -le $endDate; $day = $day.AddDays(1)) {
        $dateText = $day.ToString($dateFormat, $culture)
        Add-Content -LiteralPath $progressPath -Value "Progress log entry for $dateText" -Encoding ASCII

        & git add -- progress.log
        if ($LASTEXITCODE -ne 0) {
            throw "Could not stage progress.log for $dateText."
        }

        $offset = Get-Date -Date $day -Format 'zzz'
        $gitDate = '{0}T12:00:00{1}' -f $dateText, $offset
        $env:GIT_AUTHOR_DATE = $gitDate
        $env:GIT_COMMITTER_DATE = $gitDate
        try {
            & git commit -m "Progress: $dateText"
            if ($LASTEXITCODE -ne 0) {
                throw "Git commit failed for $dateText."
            }
        }
        finally {
            Remove-Item Env:GIT_AUTHOR_DATE -ErrorAction SilentlyContinue
            Remove-Item Env:GIT_COMMITTER_DATE -ErrorAction SilentlyContinue
        }
    }
}
finally {
    Pop-Location
}
