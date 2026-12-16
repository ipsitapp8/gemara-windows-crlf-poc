# run-checks.ps1  (Windows PowerShell 5.1)
# Runs make test, then tidycheck and cuefmtcheck with CUE v0.18.0 and v0.15.1,
# inside ONE disposable clone. Each full output goes to its own log file.
# Only touches the clone folder you pass in, and logs\08-*.txt.
#
# Usage:  . C:\Users\ipsit\gemara-independent-test\metadata\run-checks.ps1
#         Run-Scenario -Id s1 -Dir s1-main-crlf-true
$root = "C:\Users\ipsit\gemara-independent-test"

function Invoke-Check {
    param([string]$Id, [string]$Dir, [string]$Target, [string]$CueLabel, [string]$CueBin)
    $log = "$root\logs\08-$Id-$Target-$CueLabel.txt"
    Set-Location "$root\$Dir"
    $savedPath = $env:PATH
    if ($CueBin) { $env:PATH = "$CueBin;$savedPath" }
    # header + versions go into the log, then the make output (stdout+stderr)
    cmd /c "echo scenario=$Id dir=$Dir target=$Target cue-label=$CueLabel > $log & git rev-parse HEAD >> $log & cue version >> $log 2>&1 & echo ---- make $Target ---- >> $log & make $Target >> $log 2>&1"
    $code = $LASTEXITCODE
    $cueLine = (cue version | Select-Object -First 1)
    $env:PATH = $savedPath
    "[{0}] make {1,-11} cue={2,-6} -> {3}   ({4})" -f $Id, $Target, $CueLabel, $(if ($code -eq 0) { "PASS (exit 0)" } else { "FAIL (exit $code)" }), $cueLine
    "      git status after check: " + ((git status --short) -join "; ")
    "EXIT_CODE=$code" | Out-File -Append -Encoding ascii $log
    "git status after check: " + ((git status --short) -join "; ") | Out-File -Append -Encoding ascii $log
    # reset the disposable clone so the next check starts clean
    git checkout -- . 2>$null
    git clean -fd 2>&1 | Out-Null
    Set-Location $root
}

function Run-Scenario {
    param([string]$Id, [string]$Dir)
    Set-Location "$root\$Dir"
    "=== $Id  ($Dir)  HEAD=" + (git rev-parse HEAD) + "  autocrlf(local)=" + (git config --local core.autocrlf) + " ==="
    "initial git status: [" + ((git status --short) -join "; ") + "]"
    Invoke-Check -Id $Id -Dir $Dir -Target "test"        -CueLabel "global" -CueBin ""
    Invoke-Check -Id $Id -Dir $Dir -Target "tidycheck"   -CueLabel "v0.18.0" -CueBin "$root\cue-bin-0.18"
    Invoke-Check -Id $Id -Dir $Dir -Target "cuefmtcheck" -CueLabel "v0.18.0" -CueBin "$root\cue-bin-0.18"
    Invoke-Check -Id $Id -Dir $Dir -Target "tidycheck"   -CueLabel "v0.15.1" -CueBin "$root\cue-bin"
    Invoke-Check -Id $Id -Dir $Dir -Target "cuefmtcheck" -CueLabel "v0.15.1" -CueBin "$root\cue-bin"
    "=== done: $Id. Full logs are in $root\logs\08-$Id-*.txt ==="
}
