# Follow-up to reproduce-721.ps1. Windows PowerShell 5.1.
# Why: with CUE v0.18.0, `make tidycheck` and `make cuefmtcheck` failed in ALL three runs
# (including the autocrlf=false control), so CRLF could not be isolated. The repo's CI uses
# CUE v0.15.1 (.github/actions/validate-cue/action.yml). This reruns ONLY those two checks
# with CUE v0.15.1, installed into a private folder and put on PATH for THIS PowerShell
# process only. Your installed cue, PATH, and Git config are not changed.
$ErrorActionPreference = "Continue"

$RepoUrl    = "https://github.com/gemaraproj/gemara.git"
$CueVersion = "v0.15.1"
$Root       = Join-Path $HOME ("gemara-721-cue1501-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
$Checks     = @("tidycheck", "cuefmtcheck")
$EolFiles   = @("controlcatalog.cue", "cue.mod/module.cue", "cmd/internal/cmd/testdata/openapi.golden.yaml")
New-Item -ItemType Directory -Force -Path $Root | Out-Null
Start-Transcript -Path (Join-Path $Root "full-session.log") | Out-Null

function Show([string]$t) { Write-Host $t }
function Invoke-Native {
    param([string]$Exe, [string[]]$ArgList)
    & $Exe @ArgList 2>&1 | ForEach-Object { Show ("" + $_) }
}

function New-CleanCheckout {
    param([string]$Name, [string]$Ref, [string]$AutoCrlf)
    $Path = Join-Path $Root $Name
    Show "`n========== CHECKOUT: $Name (ref=$Ref, local core.autocrlf=$AutoCrlf) =========="
    Invoke-Native git @("clone", "--no-checkout", $RepoUrl, $Path)
    if (-not (Test-Path (Join-Path $Path ".git"))) { throw "Clone failed: $Name" }
    Invoke-Native git @("-C", $Path, "config", "core.autocrlf", $AutoCrlf)
    Invoke-Native git @("-C", $Path, "fetch", "origin", $Ref)
    Invoke-Native git @("-C", $Path, "checkout", "--detach", "FETCH_HEAD")
    Show "`nCommit:";  Invoke-Native git @("-C", $Path, "rev-parse", "HEAD")
    Show "`nEffective core.autocrlf:"
    Invoke-Native git @("-C", $Path, "config", "--show-origin", "--get", "core.autocrlf")
    Show "`ngit ls-files --eol (w/crlf = CRLF on disk):"
    foreach ($f in $EolFiles) { Invoke-Native git @("-C", $Path, "ls-files", "--eol", "--", $f) }
    Show "`nStatus right after checkout (should be clean):"
    Invoke-Native git @("-C", $Path, "status", "--short")
    return ,$Path
}

function Invoke-Checks {
    param([string]$Label, [string]$Path)
    Show "`n========== CHECKS: $Label =========="
    foreach ($c in $Checks) {
        Show "`n----- make $c  ($Label) -----"
        $v = (& cue version 2>&1 | Out-String)
        Show "CUE_VERSION_BEFORE_CHECK: $((Get-Command cue).Source)"
        Show $v
        if ($v -notmatch [regex]::Escape($CueVersion)) { Show "ABORT: wrong cue version before $c"; throw "Wrong cue version before $c" }
        Push-Location $Path
        try { & make $c 2>&1 | ForEach-Object { Show ("" + $_) }; $code = $LASTEXITCODE } finally { Pop-Location }
        Show "EXIT_CODE [$Label] make $c = $code"
        Show "Working tree after this check:"
        Invoke-Native git @("-C", $Path, "status", "--short")
        Invoke-Native git @("-C", $Path, "checkout", "--", ".")
        Invoke-Native git @("-C", $Path, "clean", "-fd")
    }
}

try {
    Show "Evidence directory: $Root"
    foreach ($t in "git", "make", "go") {
        if (-not (Get-Command $t -ErrorAction SilentlyContinue)) { throw "$t not found" }
    }

    # --- Install CUE v0.15.1 privately ---
    $CueBin = Join-Path $Root "cue-bin"
    New-Item -ItemType Directory -Force -Path $CueBin | Out-Null
    Show "`n========== INSTALL CUE $CueVersion into $CueBin =========="
    $oldGobin = $env:GOBIN
    $env:GOBIN = $CueBin
    Invoke-Native go @("install", "cuelang.org/go/cmd/cue@$CueVersion")
    $env:GOBIN = $oldGobin
    if (-not (Test-Path (Join-Path $CueBin "cue.exe"))) { throw "go install did not produce cue.exe (network or toolchain problem, NOT a CRLF result)" }
    $env:PATH = "$CueBin;$env:PATH"      # this process only

    Show "`ncue resolved to:"
    Show ((Get-Command cue).Source)
    $ver = (& cue version 2>&1 | Out-String)
    Show $ver
    if ($ver -notmatch [regex]::Escape($CueVersion)) { throw "Wrong cue on PATH; expected $CueVersion. Aborting so results are not misattributed." }
    Invoke-Native git @("--version"); Invoke-Native make @("--version"); Invoke-Native go @("version")

    $MainTrue = New-CleanCheckout -Name "main-autocrlf-true"   -Ref "main"           -AutoCrlf "true"
    Invoke-Checks -Label "main, autocrlf=true, cue $CueVersion" -Path $MainTrue

    $Pr = New-CleanCheckout -Name "pr-751-autocrlf-true" -Ref "pull/751/head" -AutoCrlf "true"
    Invoke-Checks -Label "PR 751, autocrlf=true, cue $CueVersion" -Path $Pr
    Show "`nPR 751 merge-base vs main:"
    Invoke-Native git @("-C", $Pr, "fetch", "origin", "main")
    Invoke-Native git @("-C", $Pr, "merge-base", "HEAD", "FETCH_HEAD")
    Invoke-Native git @("-C", $MainTrue, "rev-parse", "HEAD")

    $MainFalse = New-CleanCheckout -Name "main-autocrlf-false" -Ref "main"           -AutoCrlf "false"
    Invoke-Checks -Label "main, autocrlf=false (CONTROL), cue $CueVersion" -Path $MainFalse

    Show "`n========== COMPLETE =========="
    Show "Evidence saved under: $Root"
} finally {
    Stop-Transcript | Out-Null
}
