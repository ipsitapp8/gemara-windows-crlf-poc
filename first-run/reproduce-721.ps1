# Reproduction for gemaraproj/gemara#721 (CRLF on Windows). Windows PowerShell 5.1.
# Three independent fresh clones, each with a LOCAL core.autocrlf setting:
#   1. main,    autocrlf=true   -> the scenario in #721
#   2. PR #751, autocrlf=true   -> does the proposed .gitattributes fix it?
#   3. main,    autocrlf=false  -> CONTROL: separates CRLF failures from tool/network failures
# Does not change any global Git setting.
$ErrorActionPreference = "Continue"   # native stderr must not abort the run

$RepoUrl = "https://github.com/gemaraproj/gemara.git"
$Root    = Join-Path $HOME ("gemara-721-repro-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
$Checks  = @("test", "tidycheck", "cuefmtcheck")
New-Item -ItemType Directory -Force -Path $Root | Out-Null
Start-Transcript -Path (Join-Path $Root "full-session.log") | Out-Null

# Files whose line endings matter (named in #721 / #751)
$EolFiles = @("controlcatalog.cue", "cue.mod/module.cue", "cmd/internal/cmd/testdata")

function Show([string]$text) { Write-Host $text }

function Invoke-Native {          # run a native command, print every line, return nothing to the pipeline
    param([string]$Exe, [string[]]$ArgList)
    & $Exe @ArgList 2>&1 | ForEach-Object { Show ("" + $_) }
}

function New-CleanCheckout {
    param([string]$Name, [string]$Ref, [string]$AutoCrlf)
    $Path = Join-Path $Root $Name
    Show "`n========== CHECKOUT: $Name (ref=$Ref, local core.autocrlf=$AutoCrlf) =========="
    Invoke-Native git @("clone", "--no-checkout", $RepoUrl, $Path)
    if (-not (Test-Path (Join-Path $Path ".git"))) { throw "Clone failed: $Name" }
    Invoke-Native git @("-C", $Path, "config", "core.autocrlf", $AutoCrlf)   # before any file is checked out
    Invoke-Native git @("-C", $Path, "fetch", "origin", $Ref)
    Invoke-Native git @("-C", $Path, "checkout", "--detach", "FETCH_HEAD")
    Show "`nCommit:";                    Invoke-Native git @("-C", $Path, "rev-parse", "HEAD")
    Show "`nEffective core.autocrlf (with origin):"
    Invoke-Native git @("-C", $Path, "config", "--show-origin", "--get", "core.autocrlf")
    Show "`n.gitattributes present in working tree?"
    Show ("" + (Test-Path (Join-Path $Path ".gitattributes")))
    Show "`ngit ls-files --eol (i/=index, w/=working tree; w/crlf means CRLF on disk):"
    foreach ($f in $EolFiles) { Invoke-Native git @("-C", $Path, "ls-files", "--eol", "--", $f) }
    Show "`nStatus right after checkout (should be clean):"
    Invoke-Native git @("-C", $Path, "status", "--short")
    return ,$Path    # only the path is returned
}

function Invoke-Checks {
    param([string]$Label, [string]$Path)
    Show "`n========== CHECKS: $Label =========="
    foreach ($c in $Checks) {
        Show "`n----- make $c  ($Label) -----"
        Push-Location $Path
        try {
            & make $c 2>&1 | ForEach-Object { Show ("" + $_) }
            $code = $LASTEXITCODE
        } finally { Pop-Location }
        Show "EXIT_CODE [$Label] make $c = $code"
        Show "Working tree after this check (tidy/fmt may rewrite files):"
        Invoke-Native git @("-C", $Path, "status", "--short")
        # restore a clean tree so each check starts from the same state
        Invoke-Native git @("-C", $Path, "checkout", "--", ".")
        Invoke-Native git @("-C", $Path, "clean", "-fd")   # remove untracked files; throwaway clone only
    }
}

try {
    Show "Evidence directory: $Root"
    Show "`n========== PREREQUISITES (a missing tool is NOT a CRLF failure) =========="
    foreach ($t in "git", "make", "go", "cue") {
        $cmd = Get-Command $t -ErrorAction SilentlyContinue
        if ($cmd) { Show "$t : $($cmd.Source)" } else { Show "$t : NOT FOUND"; throw "Install $t first" }
    }
    Invoke-Native git  @("--version")
    Invoke-Native make @("--version")
    Invoke-Native go   @("version")
    Invoke-Native cue  @("version")
    Show "`nSystem/global autocrlf (informational):"
    Invoke-Native git @("config", "--show-origin", "--get-all", "core.autocrlf")

    $MainTrue  = New-CleanCheckout -Name "main-autocrlf-true"  -Ref "main"            -AutoCrlf "true"
    Invoke-Checks -Label "main, autocrlf=true" -Path $MainTrue

    $Pr        = New-CleanCheckout -Name "pr-751-autocrlf-true" -Ref "pull/751/head"  -AutoCrlf "true"
    Invoke-Checks -Label "PR 751, autocrlf=true" -Path $Pr
    Show "`nPR 751 merge-base with current main (is the PR based on today's main?):"
    Invoke-Native git @("-C", $Pr, "fetch", "origin", "main")
    Invoke-Native git @("-C", $Pr, "merge-base", "HEAD", "FETCH_HEAD")
    Invoke-Native git @("-C", $MainTrue, "rev-parse", "HEAD")

    $MainFalse = New-CleanCheckout -Name "main-autocrlf-false" -Ref "main"            -AutoCrlf "false"
    Invoke-Checks -Label "main, autocrlf=false (CONTROL)" -Path $MainFalse

    Show "`n========== COMPLETE =========="
    Show "Evidence saved under: $Root"
} finally {
    Stop-Transcript | Out-Null
}
