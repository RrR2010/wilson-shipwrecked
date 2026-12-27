param(
    [string]$Godot = "godot",
    # Optional: run only tests whose file name contains this text (e.g. "simulation_probe").
    # Empty (default) runs the selected tier.
    [string]$Filter = "",
    # full (default): every headless test except the frozen old-path tests; the normal gate.
    # fast: only tests listed in tests/fast_tier.txt, for iteration. Not a substitute for the full gate.
    # frozen: only the opt-in frozen old-path tests in tests/frozen_path_tests.txt (run when touching that path).
    [ValidateSet("full", "fast", "frozen")]
    [string]$Tier = "full",
    # Number of Godot test processes run at the same time. 0 (default) = one per
    # processor, at most 8; 1 = serial.
    [ValidateRange(0, 32)]
    [int]$Jobs = 0,
    # Run every process with --fixed-fps 60 (no real-time frame synchronisation). Saves
    # about a minute; off by default because navigation tests then failed now and then.
    [switch]$FixedFps,
    # "2/3" runs the second of three equal parts of the selection (parallel CI jobs).
    [ValidatePattern('^$|^\d+/\d+$')]
    [string]$Shard = "",
    # How many of the slowest tests to list at the end.
    [ValidateRange(0, 100)]
    [int]$SlowestCount = 10
)

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$headlessDir = Join-Path $PSScriptRoot "headless"
$tests = @(Get-ChildItem -Path $headlessDir -Filter "*_test.gd" -File | Sort-Object Name)

# Frozen old-path tests (old living scene, DecisionRouter): excluded from full and fast,
# run only with -Tier frozen. See tests/frozen_path_tests.txt and docs/WORKFLOW.md.
$frozenListPath = Join-Path $PSScriptRoot "frozen_path_tests.txt"
if (-not (Test-Path $frozenListPath)) {
    Write-Error "Frozen path list not found: $frozenListPath"
    exit 1
}
$frozenNames = @(Get-Content -Path $frozenListPath |
    ForEach-Object { $_.Trim() } |
    Where-Object { $_ -ne "" -and -not $_.StartsWith("#") })
$allNames = @($tests | ForEach-Object { [System.IO.Path]::GetFileNameWithoutExtension($_.Name) })
$unknownFrozen = @($frozenNames | Where-Object { $allNames -notcontains $_ })
if ($unknownFrozen.Count -gt 0) {
    Write-Error "frozen_path_tests.txt names tests that do not exist: $($unknownFrozen -join ', ')"
    exit 1
}
if ($Tier -eq "frozen") {
    $tests = @($tests | Where-Object { $frozenNames -contains [System.IO.Path]::GetFileNameWithoutExtension($_.Name) })
} elseif ($Tier -eq "full") {
    $tests = @($tests | Where-Object { $frozenNames -notcontains [System.IO.Path]::GetFileNameWithoutExtension($_.Name) })
    Write-Host "TIER full: excludes $($frozenNames.Count) frozen old-path test(s); run -Tier frozen when touching that path."
}

if ($Tier -eq "fast") {
    $fastListPath = Join-Path $PSScriptRoot "fast_tier.txt"
    if (-not (Test-Path $fastListPath)) {
        Write-Error "Fast tier list not found: $fastListPath"
        exit 1
    }
    $fastNames = @(Get-Content -Path $fastListPath |
        ForEach-Object { $_.Trim() } |
        Where-Object { $_ -ne "" -and -not $_.StartsWith("#") })
    $knownNames = @($tests | ForEach-Object { [System.IO.Path]::GetFileNameWithoutExtension($_.Name) })
    $unknown = @($fastNames | Where-Object { $knownNames -notcontains $_ })
    if ($unknown.Count -gt 0) {
        Write-Error "fast_tier.txt names tests that do not exist: $($unknown -join ', ')"
        exit 1
    }
    $fastFrozen = @($fastNames | Where-Object { $frozenNames -contains $_ })
    if ($fastFrozen.Count -gt 0) {
        Write-Error "fast_tier.txt names frozen old-path tests: $($fastFrozen -join ', ')"
        exit 1
    }
    $tests = @($tests | Where-Object { $fastNames -contains [System.IO.Path]::GetFileNameWithoutExtension($_.Name) })
}

if ($Filter -ne "") {
    $tests = @($tests | Where-Object { $_.Name -like "*$Filter*" })
}

if ($Shard -ne "") {
    # Every n-th test of the sorted list, so that the parts are stable and even.
    $part, $parts = @($Shard -split "/" | ForEach-Object { [int]$_ })
    if ($part -lt 1 -or $part -gt $parts) {
        Write-Error "Shard '$Shard' is not between 1/$parts and $parts/$parts"
        exit 1
    }
    $tests = @(for ($i = $part - 1; $i -lt $tests.Count; $i += $parts) { $tests[$i] })
}

if ($tests.Count -eq 0) {
    Write-Error "No headless tests found in $headlessDir for tier '$Tier'$(if ($Filter -ne '') { " matching '$Filter'" } else { '' })"
    exit 1
}

# Each test gets its own process, output files and working directory state; the
# headless tests share no user:// or fixed output paths (see docs/testing notes in the PR).
$scratchDir = Join-Path ([System.IO.Path]::GetTempPath()) ("wilson-headless-" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $scratchDir | Out-Null

if ($Jobs -eq 0) { $Jobs = [Math]::Min([Environment]::ProcessorCount, 8) }
$fixedFpsArgs = if ($FixedFps) { "--fixed-fps 60 " } else { "" }
$overallWatch = [System.Diagnostics.Stopwatch]::StartNew()

# Start processes respecting the job limit; collect finished ones.
$pending = New-Object System.Collections.Queue
foreach ($test in $tests) { $pending.Enqueue($test) }
$running = New-Object System.Collections.ArrayList
$finished = @{}

function Start-TestProcess($test) {
    $testName = [System.IO.Path]::GetFileNameWithoutExtension($test.Name)
    $relativeScript = "tests/headless/$($test.Name)"
    $stdout = Join-Path $scratchDir "$testName.out.txt"
    $stderr = Join-Path $scratchDir "$testName.err.txt"
    $arguments = "--headless --path `"$repoRoot`" $fixedFpsArgs--script $relativeScript"
    $process = Start-Process -FilePath $Godot -ArgumentList $arguments -WorkingDirectory $repoRoot `
        -RedirectStandardOutput $stdout -RedirectStandardError $stderr -NoNewWindow -PassThru
    # Windows PowerShell 5.1: ExitCode is only retained if the process handle was
    # read once while the process is alive. Without this, ExitCode is empty later.
    $null = $process.Handle
    $watch = [System.Diagnostics.Stopwatch]::StartNew()
    return [PSCustomObject]@{
        Name = $testName
        Process = $process
        Watch = $watch
        Stdout = $stdout
        Stderr = $stderr
    }
}

while ($pending.Count -gt 0 -or $running.Count -gt 0) {
    while ($pending.Count -gt 0 -and $running.Count -lt $Jobs) {
        [void]$running.Add((Start-TestProcess ($pending.Dequeue())))
    }
    Start-Sleep -Milliseconds 100
    foreach ($entry in @($running)) {
        if ($entry.Process.HasExited) {
            $entry.Process.WaitForExit()
            $entry.Watch.Stop()
            $lines = @()
            foreach ($path in @($entry.Stdout, $entry.Stderr)) {
                if (Test-Path $path) {
                    $lines += @([System.IO.File]::ReadAllLines($path, [System.Text.Encoding]::UTF8))
                }
            }
            $finished[$entry.Name] = [PSCustomObject]@{
                ExitCode = $entry.Process.ExitCode
                Seconds = $entry.Watch.Elapsed.TotalSeconds
                Lines = $lines
            }
            [void]$running.Remove($entry)
        }
    }
}
$overallWatch.Stop()

# Verdict rules. Same pass/fail rules as the serial runner: exit code, engine
# errors, parse/compile errors, explicit FAIL lines and exactly one PASS marker.
$results = @()
$engineBanner = $null
$diagnosticsByTest = @{}

foreach ($test in $tests) {
    $testName = [System.IO.Path]::GetFileNameWithoutExtension($test.Name)
    $run = $finished[$testName]
    $outputLines = @($run.Lines)
    $exitCode = $run.ExitCode

    if (-not $engineBanner) {
        $engineBanner = $outputLines | Where-Object { $_ -match '^Godot Engine ' } | Select-Object -First 1
    }

    $output = $outputLines -join "`n"
    $hasScriptError = $output -match '(?m)^\s*SCRIPT ERROR:'
    $hasGodotError = $output -match '(?m)^\s*ERROR:'
    $hasParseCompileError = $output -match '(?m)^\s*(Parse|Compile) Error:'
    $hasExplicitFail = $output -match '(?m)^FAIL\s+'

    $expectedPass = "PASS $testName"
    $passCount = ([regex]::Matches($output, "(?m)^$([regex]::Escape($expectedPass))$")).Count

    $reasons = @()
    if ($null -eq $exitCode) {
        # Never treat an unknown exit code as success or as a numeric failure.
        $reasons += "exit code unavailable"
    } elseif ($exitCode -ne 0) {
        $reasons += "exit=$exitCode"
    }
    if ($hasScriptError) { $reasons += "SCRIPT ERROR" }
    if ($hasParseCompileError) { $reasons += "parse/compile error" }
    if ($hasGodotError) { $reasons += "Godot ERROR" }
    if ($hasExplicitFail) { $reasons += "explicit FAIL" }
    if ($passCount -ne 1) { $reasons += "PASS marker count=$passCount" }

    $status = "PASS"
    if ($hasExplicitFail) {
        $status = "FAIL"
    } elseif ($reasons.Count -gt 0) {
        $status = "ERROR"
    }

    $results += [PSCustomObject]@{
        Test = $testName
        Status = $status
        Reasons = ($reasons -join "; ")
        Seconds = $run.Seconds
    }

    $diagnosticsByTest[$testName] = @($outputLines | Where-Object {
        $_ -notmatch '^Godot Engine ' -and
        $_ -notmatch '^\s*$' -and
        $_ -notmatch "^PASS\s+$([regex]::Escape($testName))$" -and
        ($_ -match '^\s*(SCRIPT ERROR:|ERROR:|Parse Error:|Compile Error:|FAIL\s+)')
    })
}

if ($engineBanner) {
    Write-Host $engineBanner
    Write-Host ""
}

# Stable, ordered report (sorted by test file name, independent of finish order).
foreach ($result in $results) {
    $timing = "{0:N1}s" -f $result.Seconds
    if ($result.Status -eq "PASS") {
        Write-Host "RUNNER $($result.Test)`: PASS ($timing)"
        continue
    }
    $suffix = if ($result.Reasons -ne "") { " ($($result.Reasons))" } else { "" }
    Write-Host "RUNNER $($result.Test)`: $($result.Status)$suffix ($timing)"
    foreach ($line in $diagnosticsByTest[$result.Test]) {
        Write-Host $line
    }
}

if ($SlowestCount -gt 0) {
    Write-Host ""
    Write-Host "SLOWEST (by process wall time; under -Jobs > 1 includes contention):"
    foreach ($result in @($results | Sort-Object -Property Seconds -Descending | Select-Object -First $SlowestCount)) {
        Write-Host ("  {0,8:N1}s  {1}  {2}" -f $result.Seconds, $result.Status, $result.Test)
    }
}

$passed = @($results | Where-Object { $_.Status -eq "PASS" }).Count
$failed = @($results | Where-Object { $_.Status -eq "FAIL" }).Count
$errors = @($results | Where-Object { $_.Status -eq "ERROR" }).Count
$total = $results.Count

Write-Host ""
Write-Host ("WALL: {0:N1}s  tier={1}  jobs={2}  fixed_fps={3}  tests={4}" -f $overallWatch.Elapsed.TotalSeconds, $Tier, $Jobs, [bool]$FixedFps, $total)
Write-Host "RESULT: $passed PASS / $total TOTAL"
Remove-Item -Recurse -Force $scratchDir -ErrorAction SilentlyContinue
if ($failed -gt 0 -or $errors -gt 0) {
    Write-Host "        $failed FAIL / $errors ERROR"
    exit 1
}

Write-Host "PASS headless_suite ($total tests)"
exit 0
