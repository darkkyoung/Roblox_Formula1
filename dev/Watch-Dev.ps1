# Optional, opt-in GitHub watcher. No force, reset, stash, publish or credentials stored.
param([ValidateRange(10,300)][int]$IntervalSeconds = 20)
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)
$branch = 'develop-rojo'
$remote = "origin/$branch"
if (-not (Get-Command git -ErrorAction SilentlyContinue)) { throw 'Git not installed.' }
if ((git branch --show-current) -ne $branch) { throw "Checkout $branch before starting." }
if ($LASTEXITCODE -ne 0) { throw 'Could not read current branch.' }
$origin = git remote get-url origin
if ($LASTEXITCODE -ne 0 -or $origin -notmatch '(?i)(github\.com[:/]|git\.chatgpt-team\.site/).*darkkyoung/Roblox_Formula1(\.git)?/?$') {
    throw 'Unexpected origin; use the official Roblox_Formula1 GitHub clone.'
}
Write-Host "Watching $remote every $IntervalSeconds seconds. Ctrl+C stops."
$lastStatus = ''
function Show-Status([string]$message) {
    if ($script:lastStatus -ne $message) {
        Write-Host ("[{0:HH:mm:ss}] {1}" -f (Get-Date), $message)
        $script:lastStatus = $message
    }
}
while ($true) {
    if ((git branch --show-current) -ne $branch -or $LASTEXITCODE -ne 0) { throw 'Branch changed; watcher stopped.' }
    $dirty = @(git status --porcelain --untracked-files=normal)
    if ($LASTEXITCODE -ne 0) { throw 'git status failed.' }
    if ($dirty.Count -gt 0) {
        Show-Status 'Paused: local changes detected. Commit or resolve them manually.'
    } else {
        git fetch --quiet origin "refs/heads/${branch}:refs/remotes/origin/${branch}"
        if ($LASTEXITCODE -ne 0) {
            Show-Status 'Fetch failed; will retry. Check GitHub login/network.'
        } else {
            $localHead = git rev-parse HEAD
            if ($LASTEXITCODE -ne 0) { throw 'Cannot resolve HEAD.' }
            $remoteHead = git rev-parse $remote
            if ($LASTEXITCODE -ne 0) { throw 'Cannot resolve remote HEAD.' }
            if ($localHead -eq $remoteHead) {
                Show-Status "Up to date: $($localHead.Substring(0,8))"
            } else {
                git merge-base --is-ancestor HEAD $remote
                if ($LASTEXITCODE -ne 0) {
                    Show-Status 'Paused: local branch is ahead or diverged. Resolve manually.'
                } else {
                    # Recheck directly before merge; Git also refuses conflicting local edits.
                    $dirty = @(git status --porcelain --untracked-files=normal)
                    if ($LASTEXITCODE -ne 0) { throw 'git status failed.' }
                    if ($dirty.Count -gt 0) {
                        Show-Status 'Paused: local changes detected.'
                    } else {
                        $oldProject = git rev-parse 'HEAD:default.project.json'
                        git merge --ff-only --no-edit $remote
                        if ($LASTEXITCODE -ne 0) { throw 'Fast-forward failed; inspect Git status.' }
                        $newProject = git rev-parse 'HEAD:default.project.json'
                        Show-Status "Updated to $($remoteHead.Substring(0,8)). Stop/restart Studio Play to test."
                        if ($oldProject -ne $newProject) { Write-Host 'Project mapping changed: restart Rojo and reconnect Studio.' -ForegroundColor Yellow }
                    }
                }
            }
        }
    }
    Start-Sleep -Seconds $IntervalSeconds
}
