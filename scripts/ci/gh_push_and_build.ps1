# GitHub CLI: login as nomigren07-blip, push Tonkeeper LARP iOS, trigger IPA build.
#
#   cd C:\Users\twink\Desktop\ios-main
#   .\scripts\ci\gh_push_and_build.ps1
#
# Login only:
#   .\scripts\ci\gh_push_and_build.ps1 -LoginOnly

param(
    [switch]$LoginOnly,
    [switch]$SkipPush
)

$ErrorActionPreference = "Stop"
$RepoRoot = Resolve-Path (Join-Path $PSScriptRoot "..\..")
Set-Location $RepoRoot

$RepoOwner = "nomigren07-blip"
$RepoName = "larp-keeper"
$FullRepo = "$RepoOwner/$RepoName"
$WorkflowName = "iOS build"
$ArtifactName = "TonkeeperDev-unsigned-ipa"

function Invoke-Gh {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Args)
    $prev = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    & gh @Args
    $code = $LASTEXITCODE
    $ErrorActionPreference = $prev
    if ($code -ne 0) { throw "gh exited with $code (args: gh $($Args -join ' '))" }
}

function Test-GhAuth {
    $prev = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    & gh auth status *> $null
    $ok = ($LASTEXITCODE -eq 0)
    $ErrorActionPreference = $prev
    return $ok
}

function Get-GhActiveLogin {
    $prev = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    $login = gh api user -q .login 2>$null
    $ErrorActionPreference = $prev
    if ($LASTEXITCODE -ne 0) { return $null }
    return $login
}

function Invoke-GhBrowserLogin {
    Write-Host "=== GitHub login: use $RepoOwner ===" -ForegroundColor Cyan
    $prev = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    gh auth login -h github.com -p https -w -s repo,workflow,read:org
    if ($LASTEXITCODE -ne 0) { throw "gh auth login failed" }
    $ErrorActionPreference = $prev
}

function Ensure-GhLoggedInAsOwner {
    Remove-Item Env:GH_TOKEN -ErrorAction SilentlyContinue
    Remove-Item Env:GITHUB_TOKEN -ErrorAction SilentlyContinue
    if (-not (Test-GhAuth)) { Invoke-GhBrowserLogin }
    $active = Get-GhActiveLogin
    if ($active -eq $RepoOwner) {
        Write-Host "GitHub: $active" -ForegroundColor Green
        return
    }
    if ($active) {
        Write-Host "Current: $active, need: $RepoOwner" -ForegroundColor Yellow
        $prev = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        gh auth switch -u $RepoOwner 2>$null | Out-Null
        $ErrorActionPreference = $prev
        if ((Get-GhActiveLogin) -eq $RepoOwner) { return }
    }
    gh auth logout -h github.com 2>$null | Out-Null
    Invoke-GhBrowserLogin
    if ((Get-GhActiveLogin) -ne $RepoOwner) {
        throw "Login as $RepoOwner required (gh auth login)."
    }
}

if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
    throw "Install GitHub CLI: winget install GitHub.cli"
}

Ensure-GhLoggedInAsOwner
Invoke-Gh auth setup-git

if ($LoginOnly) {
    Write-Host "OK. Run again without -LoginOnly to push and build."
    exit 0
}

Write-Host "Remote -> https://github.com/$FullRepo.git"
git remote set-url origin "https://github.com/$FullRepo.git"

$prev = $ErrorActionPreference
$ErrorActionPreference = "Continue"
gh repo view $FullRepo 2>$null | Out-Null
$repoOk = ($LASTEXITCODE -eq 0)
$ErrorActionPreference = $prev
if (-not $repoOk) {
    Write-Host "Creating private repo $FullRepo ..."
    $prev = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    gh repo create $FullRepo --private --source=. --remote=origin 2>&1 | Out-Host
    if ($LASTEXITCODE -ne 0) {
        gh repo create $FullRepo --private 2>&1 | Out-Host
        if ($LASTEXITCODE -ne 0) { throw "Could not create repo $FullRepo" }
    }
    $ErrorActionPreference = $prev
    git remote set-url origin "https://github.com/$FullRepo.git"
}

if (-not $SkipPush) {
    Write-Host "Pushing main..."
    $prev = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    git push -u origin main
    if ($LASTEXITCODE -ne 0) { throw "git push failed; run gh auth status" }
    $ErrorActionPreference = $prev
}

Write-Host "Starting workflow: $WorkflowName"
Invoke-Gh workflow run $WorkflowName --repo $FullRepo --ref main
Start-Sleep -Seconds 4
Invoke-Gh run list --repo $FullRepo --workflow=$WorkflowName --limit 3
Write-Host ""
Write-Host "IPA artifact: $ArtifactName"
Write-Host "  gh run download --repo $FullRepo --name $ArtifactName"
Write-Host "https://github.com/$FullRepo/actions"
