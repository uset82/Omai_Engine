<#
.SYNOPSIS
    Runs one in-process `go test` benchmark or GPU run under a machine-local resource lease (contract C9, `resource_lease.v1`).

.DESCRIPTION
    The process that does the work holds the lease. This wrapper is that process: it
    acquires the lease for itself, exports OMAI_LEASE_HELD to the child, runs the command,
    and releases in `finally` with the matching lease_id.

    C9 scope: it wraps in-process `go test` benchmark and GPU runs ONLY. It never wraps a
    harness or a command that spawns `omai train`: the CLI acquires its own lease.

    Exit codes: the child's exit code; 2 for a usage error (invalid_argument); 4 when the
    lease could not be acquired (lease_unavailable, with retryable and details.reason);
    1 when the child could not be started. JSON notices go to stderr so that stdout stays
    the output of the wrapped command.

.PARAMETER Resource
    `gpu0` (any CUDA work) or `cpu-bench` (benchmarks, timed runs and non-light training).
.PARAMETER Agent
    Agent identifier recorded in owner.json and used as the sender of TheDelegator reports.
.PARAMETER Task
    Task identifier recorded as `task_id`.
.PARAMETER MaxDurationSec
    Declared upper bound of the run, capped at 7200 s (R05). A child that runs longer is
    reported as overdue and is never killed by this wrapper.
.PARAMETER TimeoutSec
    Seconds to wait for a busy resource, polling every 2 s. 0 fails at once.
.PARAMETER ExpectedVramMb
    Before taking `gpu0`, `nvidia-smi` must report free VRAM of at least this value plus 1024 MB.
.PARAMETER ExpectedRamMb
    Declared RAM need, recorded in owner.json.
.PARAMETER TestCommand
    The command to run, as one string. It must start with `go test`.
.PARAMETER LockDir
    Overrides the lock directory (`$OMAI_LOCK_DIR`, then `<TEMP>\omai-locks`).
.PARAMETER NoReport
    Skips the TheDelegator progress reports.
.PARAMETER SelfTest
    Exercises the wrapper with a stub `go` command in a private temporary directory.

.EXAMPLE
    powershell -NoProfile -File scripts/with-lease.ps1 -Resource cpu-bench -Agent <agent> -Task <task> -MaxDurationSec 90 -TimeoutSec 30 -TestCommand "go test -run NONE -bench BenchmarkMatmul -benchtime 5s ./internal/compute/..."

.NOTES
    Requires Windows PowerShell 5.1 or later. ASCII only on purpose: 5.1 reads BOM-less files as ANSI.
#>
[CmdletBinding()]
param(
    [string]$Resource = '',
    [string]$Agent = '',
    [string]$Task = '',
    [ValidateRange(1, 7200)][int]$MaxDurationSec = 1800,
    [ValidateRange(0, 86400)][int]$TimeoutSec = 0,
    [ValidateRange(0, 1048576)][int]$ExpectedVramMb = 0,
    [ValidateRange(0, 1048576)][int]$ExpectedRamMb = 0,
    [string]$TestCommand = '',
    [string]$LockDir = '',
    [switch]$NoReport,
    [switch]$SelfTest,
    [int]$OwnerPid = 0
)

# The lease library binds the same parameter names when it is dot-sourced, so the
# settings of this invocation are copied first.
$settings = [ordered]@{
    Resource = $Resource; Agent = $Agent; Task = $Task; MaxDurationSec = $MaxDurationSec; TimeoutSec = $TimeoutSec
    ExpectedVramMb = $ExpectedVramMb; ExpectedRamMb = $ExpectedRamMb; TestCommand = $TestCommand; LockDir = $LockDir
    NoReport = [bool]$NoReport; SelfTest = [bool]$SelfTest; OwnerPid = $OwnerPid
}
$wrapperPath = $PSCommandPath
. (Join-Path $PSScriptRoot 'lease.ps1')

function Write-OmaiNotice($Object) {
    [Console]::Error.WriteLine(($Object | ConvertTo-Json -Compress -Depth 6))
}

function Write-OmaiError([string]$Code, [string]$Message, [bool]$Retryable, [System.Collections.IDictionary]$Details) {
    Write-OmaiNotice ([ordered]@{ schema_version = 'error_envelope.v1'; error = [ordered]@{ code = $Code; message = $Message; retryable = $Retryable; details = $Details } })
}

function Test-OmaiGoTestCommand([string[]]$Tokens) {
    # C9: only an in-process `go test` run may be wrapped.
    if ($Tokens.Count -lt 2) { return $false }
    return (($Tokens[0] -match '^go(\.exe)?$') -and ($Tokens[1] -eq 'test'))
}

function Invoke-OmaiWithLease {
    param([System.Collections.IDictionary]$Settings)
    $ErrorActionPreference = 'Stop'
    $resource = [string]$Settings.Resource
    if ($resource -notin $script:OmaiLeaseResources) {
        Write-OmaiError 'invalid_argument' ('-Resource must be one of: ' + ($script:OmaiLeaseResources -join ', ')) $false ([ordered]@{ reason = 'invalid_resource' })
        return 2
    }
    if (-not $Settings.Agent) {
        Write-OmaiError 'invalid_argument' '-Agent is required: it names the lease owner in owner.json and in TheDelegator reports' $false ([ordered]@{ reason = 'agent_required' })
        return 2
    }
    $tokens = @(Split-OmaiCommandLine ([string]$Settings.TestCommand))
    if (-not (Test-OmaiGoTestCommand $tokens)) {
        Write-OmaiError 'invalid_argument' '-TestCommand must start with "go test": with-lease.ps1 only wraps in-process go test runs and never a harness or a command that spawns omai train (C9)' $false ([ordered]@{ reason = 'not_go_test' })
        return 2
    }

    $lease = Enter-OmaiLease -Resource $resource -Agent ([string]$Settings.Agent) -Task ([string]$Settings.Task) -MaxDurationSec ([int]$Settings.MaxDurationSec) -TimeoutSec ([int]$Settings.TimeoutSec) -OwnerPid $PID -ExpectedVramMb ([int]$Settings.ExpectedVramMb) -ExpectedRamMb ([int]$Settings.ExpectedRamMb) -Command ([string]$Settings.TestCommand) -LockDir ([string]$Settings.LockDir) -NoReport:([bool]$Settings.NoReport)
    if ($lease.status -ne 'acquired') {
        if ($lease.status -eq 'invalid_owner') {
            Write-OmaiError 'invalid_argument' ([string]$lease.message) $false ([ordered]@{ reason = $lease.reason })
            return 2
        }
        $details = [ordered]@{ reason = $lease.reason }
        if ($null -ne $lease.holder) { $details.holder = $lease.holder }
        if ($lease.status -eq 'nested') { $details.reason = 'nested'; $details.held = $env:OMAI_LEASE_HELD }
        Write-OmaiError 'lease_unavailable' ([string]$lease.message) ([bool]$lease.retryable) $details
        return 4
    }

    $exitCode = 1
    $heldBefore = $env:OMAI_LEASE_HELD
    try {
        Write-OmaiNotice ([ordered]@{ schema_version = $script:OmaiLeaseSchema; status = 'acquired'; resource = $resource; lease_id = $lease.lease_id; pid = $PID; max_duration_s = [int]$Settings.MaxDurationSec })
        $held = @()
        if ($heldBefore) { $held = @(($heldBefore -split ',') | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }
        if ($held -notcontains $resource) { $held += $resource }
        $heldNow = ($held -join ',')
        # Children of a holder must never wait on their own parent.
        $env:OMAI_LEASE_HELD = $heldNow

        $go = Get-Command $tokens[0] -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $go) {
            Write-OmaiError 'invalid_argument' ('go executable not found in PATH: ' + $tokens[0]) $false ([ordered]@{ reason = 'toolchain_missing' })
            return 2
        }
        $start = New-Object System.Diagnostics.ProcessStartInfo
        $start.FileName = $go.Source
        $start.Arguments = (($tokens | Select-Object -Skip 1 | ForEach-Object { ConvertTo-OmaiProcessArg $_ }) -join ' ')
        $start.UseShellExecute = $false
        $start.EnvironmentVariables['OMAI_LEASE_HELD'] = $heldNow

        $child = [System.Diagnostics.Process]::Start($start)
        $clock = [System.Diagnostics.Stopwatch]::StartNew()
        $overdueReported = $false
        while (-not $child.WaitForExit(1000)) {
            # A live owner is never evicted (R05): report once, then keep waiting.
            if (-not $overdueReported -and $clock.Elapsed.TotalSeconds -gt [int]$Settings.MaxDurationSec) {
                $overdueReported = $true
                $late = [int][math]::Floor($clock.Elapsed.TotalSeconds - [int]$Settings.MaxDurationSec)
                Write-OmaiLeaseLog -LockDir $lease.lock_dir -Event 'overdue' -Resource $resource -LeaseId $lease.lease_id -Agent ([string]$Settings.Agent) -Task ([string]$Settings.Task) -Details @{ holder_agent = [string]$Settings.Agent; holder_task_id = [string]$Settings.Task; owner_pid = $PID; overdue_by_s = $late; evicted = $false }
                Write-OmaiNotice ([ordered]@{ schema_version = $script:OmaiLeaseSchema; status = 'overdue'; resource = $resource; lease_id = $lease.lease_id; overdue_by_s = $late; evicted = $false })
                if (-not [bool]$Settings.NoReport) {
                    $text = 'resource_lease.v1 overdue ' + $resource + ': holder ' + [string]$Settings.Agent + ' (task ' + [string]$Settings.Task + ', lease_id ' + $lease.lease_id + ', pid ' + $PID + ') exceeded max_duration_s ' + [int]$Settings.MaxDurationSec + ' by ' + $late + ' s. The live owner is not evicted; ending it is the owner decision (R05).'
                    $sent = Send-OmaiLeaseReport -From ([string]$Settings.Agent) -Task ([string]$Settings.Task) -Text $text
                }
            }
        }
        $child.WaitForExit()
        $exitCode = $child.ExitCode
    }
    catch {
        Write-OmaiError 'internal' ('the wrapped command could not run: ' + $_.Exception.Message) $false ([ordered]@{})
        $exitCode = 1
    }
    finally {
        if ($heldBefore) { $env:OMAI_LEASE_HELD = $heldBefore } else { Remove-Item Env:OMAI_LEASE_HELD -ErrorAction SilentlyContinue }
        $outcome = Exit-OmaiLease $lease
        Write-OmaiNotice ([ordered]@{ schema_version = $script:OmaiLeaseSchema; status = $outcome.status; resource = $resource; lease_id = $lease.lease_id; reason = $outcome.reason })
    }
    return $exitCode
}

function Invoke-OmaiWithLeaseSelfTest {
    param([int]$LiveOwnerPid = 0)
    # Exercises the wrapper end to end with a stub `go` command. Nothing touches the real lock directory.
    $ErrorActionPreference = 'Stop'
    $results = New-Object System.Collections.Generic.List[object]
    $testDir = Join-Path ([System.IO.Path]::GetTempPath()) ('omai-withlease-selftest-' + [guid]::NewGuid().ToString('N'))
    $lock = Join-Path $testDir 'locks'
    $bin = Join-Path $testDir 'bin'
    $null = New-Item -ItemType Directory -Path $lock -Force
    $null = New-Item -ItemType Directory -Path $bin -Force
    if ($LiveOwnerPid -le 0) { $LiveOwnerPid = $PID }
    $savedHeld = $env:OMAI_LEASE_HELD
    $savedPath = $env:PATH
    $savedOut = $env:OMAI_SELFTEST_OUT
    $savedLease = $env:OMAI_SELFTEST_LEASE
    $savedExit = $env:OMAI_SELFTEST_EXIT
    $savedSleep = $env:OMAI_SELFTEST_SLEEP
    $outFile = Join-Path $testDir 'child.txt'
    $leasePath = Get-OmaiLeasePath $lock 'cpu-bench'

    function Assert-Wrapper([string]$Name, [bool]$Condition, [string]$Detail = '') {
        $results.Add([pscustomobject]@{ name = $Name; passed = [bool]$Condition; detail = $Detail })
    }
    function Read-ChildOutput {
        $text = @{}
        foreach ($line in @(Get-Content -LiteralPath $outFile -ErrorAction SilentlyContinue)) {
            $pair = $line -split '=', 2
            if ($pair.Count -eq 2) { $text[$pair[0]] = $pair[1] }
        }
        return $text
    }
    function Read-WrapperLog {
        $events = @()
        foreach ($line in @(Get-Content -LiteralPath (Join-Path $lock 'leases.log') -Encoding UTF8 -ErrorAction SilentlyContinue)) {
            if ($line.Trim()) { $events += , ($line | ConvertFrom-Json) }
        }
        return ,$events
    }
    function Invoke-Wrapper([string]$Command, [string[]]$Extra = @()) {
        if (Test-Path -LiteralPath $outFile) { Remove-Item -LiteralPath $outFile -Force }
        $arguments = @('-Resource', 'cpu-bench', '-Agent', 'selftest', '-Task', 'RES-01', '-LockDir', $lock, '-NoReport', '-TestCommand', $Command) + $Extra
        $process = Start-OmaiScriptProcess $wrapperPath $arguments
        $stdout = $process.StandardOutput.ReadToEnd()
        $stderr = $process.StandardError.ReadToEnd()
        $process.WaitForExit()
        $notice = $null
        foreach ($line in @($stderr -split "`r?`n")) {
            if ($line.Trim().StartsWith('{')) { try { $notice = ($line | ConvertFrom-Json) } catch { } }
        }
        return @{ exit_code = $process.ExitCode; notice = $notice; child = (Read-ChildOutput); stdout = $stdout }
    }
    function New-LiveLease {
        $null = New-Item -ItemType Directory -Path $leasePath -Force
        $record = [ordered]@{
            schema_version = $script:OmaiLeaseSchema; lease_id = (New-OmaiLeaseId); resource = 'cpu-bench'; agent = 'other'
            task_id = 'E2E-01'; pid = $LiveOwnerPid; process_start_utc = (Get-OmaiProcessStart $LiveOwnerPid)
            hostname = 'selftest'; acquired_at_utc = (Get-OmaiInvariantText (Get-Date)); max_duration_s = 600
            expected_vram_mb = 0; expected_ram_mb = 0; command = 'selftest'
        }
        [System.IO.File]::WriteAllText((Join-Path $leasePath 'owner.json'), (($record | ConvertTo-Json -Compress -Depth 4) + "`n"), $script:OmaiUtf8)
    }

    try {
        Remove-Item Env:OMAI_LEASE_HELD -ErrorAction SilentlyContinue
        $stub = @(
            '@echo off',
            '> "%OMAI_SELFTEST_OUT%" echo ARGS=%*',
            '>> "%OMAI_SELFTEST_OUT%" echo HELD=%OMAI_LEASE_HELD%',
            'if exist "%OMAI_SELFTEST_LEASE%" (>> "%OMAI_SELFTEST_OUT%" echo LEASE_PRESENT=1) else (>> "%OMAI_SELFTEST_OUT%" echo LEASE_PRESENT=0)',
            'if not "%OMAI_SELFTEST_SLEEP%"=="" ping -n %OMAI_SELFTEST_SLEEP% 127.0.0.1 >nul',
            'exit /b %OMAI_SELFTEST_EXIT%'
        )
        [System.IO.File]::WriteAllText((Join-Path $bin 'go.cmd'), ((($stub -join "`r`n")) + "`r`n"), $script:OmaiUtf8)
        $env:PATH = $bin + ';' + $savedPath
        $env:OMAI_SELFTEST_OUT = $outFile
        $env:OMAI_SELFTEST_LEASE = Join-Path $leasePath 'owner.json'
        $env:OMAI_SELFTEST_EXIT = '0'
        Remove-Item Env:OMAI_SELFTEST_SLEEP -ErrorAction SilentlyContinue

        # 1. Lifecycle: the child runs under the lease and the lease is gone afterwards.
        $run = Invoke-Wrapper 'go test -run NONE -bench . ./internal/compute/...'
        $events = Read-WrapperLog
        Assert-Wrapper 'lifecycle_holds_and_releases' ($run.exit_code -eq 0 -and $run.child['ARGS'] -eq 'test -run NONE -bench . ./internal/compute/...' -and $run.child['HELD'] -eq 'cpu-bench' -and $run.child['LEASE_PRESENT'] -eq '1' -and -not (Test-Path -LiteralPath $leasePath) -and @(Get-ChildItem -LiteralPath $lock -Directory).Count -eq 0 -and @($events | Where-Object { $_.event -eq 'acquire' }).Count -eq 1 -and @($events | Where-Object { $_.event -eq 'release' }).Count -eq 1) ('exit=' + $run.exit_code)
        Assert-Wrapper 'notices_go_to_stderr' ($null -ne $run.notice -and $run.notice.status -eq 'released' -and $run.notice.schema_version -eq $script:OmaiLeaseSchema -and [string]::IsNullOrWhiteSpace($run.stdout)) ''

        # 2. The child's exit code is the wrapper's exit code, and the lease is still released.
        $env:OMAI_SELFTEST_EXIT = '3'
        $run = Invoke-Wrapper 'go test ./internal/model/...'
        Assert-Wrapper 'child_exit_code_propagates' ($run.exit_code -eq 3 -and -not (Test-Path -LiteralPath $leasePath)) ('exit=' + $run.exit_code)
        $env:OMAI_SELFTEST_EXIT = '0'

        # 3. Anything that is not an in-process go test run is refused before acquiring.
        $run = Invoke-Wrapper 'omai train --data-root ./data --json'
        $stubRan = Test-Path -LiteralPath $outFile
        Assert-Wrapper 'refuses_omai_train' ($run.exit_code -eq 2 -and -not $stubRan -and -not (Test-Path -LiteralPath $leasePath) -and $null -ne $run.notice -and $run.notice.error.code -eq 'invalid_argument' -and $run.notice.error.details.reason -eq 'not_go_test') ('exit=' + $run.exit_code)
        $run = Invoke-Wrapper 'go build ./...'
        Assert-Wrapper 'refuses_non_test_go' ($run.exit_code -eq 2 -and -not (Test-Path -LiteralPath $outFile) -and -not (Test-Path -LiteralPath $leasePath)) ('exit=' + $run.exit_code)
        $run = Invoke-Wrapper ''
        Assert-Wrapper 'refuses_empty_command' ($run.exit_code -eq 2) ('exit=' + $run.exit_code)

        # 4. A resource held by a live owner: exit 4, the child never runs, the holder is untouched.
        New-LiveLease
        $run = Invoke-Wrapper 'go test ./internal/model/...'
        Assert-Wrapper 'busy_live_holder' ($run.exit_code -eq 4 -and -not (Test-Path -LiteralPath $outFile) -and (Test-Path -LiteralPath (Join-Path $leasePath 'owner.json')) -and $null -ne $run.notice -and $run.notice.error.code -eq 'lease_unavailable' -and $run.notice.error.retryable -eq $true -and $run.notice.error.details.holder.agent -eq 'other') ('exit=' + $run.exit_code)
        Remove-Item -LiteralPath $leasePath -Recurse -Force

        # 5. Nested acquisition is denied at once.
        $env:OMAI_LEASE_HELD = 'cpu-bench'
        $watch = [System.Diagnostics.Stopwatch]::StartNew()
        $run = Invoke-Wrapper 'go test ./internal/model/...'
        $watch.Stop()
        $events = Read-WrapperLog
        Assert-Wrapper 'nested_denied' ($run.exit_code -eq 4 -and -not (Test-Path -LiteralPath $outFile) -and $watch.Elapsed.TotalSeconds -lt 4 -and $null -ne $run.notice -and $run.notice.error.code -eq 'lease_unavailable' -and $run.notice.error.retryable -eq $false -and $run.notice.error.details.reason -eq 'nested' -and @($events | Where-Object { $_.event -eq 'nested_denied' }).Count -eq 1) ('exit=' + $run.exit_code)

        # 6. A resource already held by this process stays listed for the child.
        $env:OMAI_LEASE_HELD = 'gpu0'
        $run = Invoke-Wrapper 'go test -tags gpu ./internal/compute/...'
        Assert-Wrapper 'held_list_is_extended' ($run.exit_code -eq 0 -and $run.child['HELD'] -eq 'gpu0,cpu-bench' -and -not (Test-Path -LiteralPath $leasePath)) ('exit=' + $run.exit_code + ' held=' + $run.child['HELD'])
        Remove-Item Env:OMAI_LEASE_HELD -ErrorAction SilentlyContinue

        # 7. A child that outruns MaxDurationSec is reported as overdue and still released.
        $env:OMAI_SELFTEST_SLEEP = '4'
        $run = Invoke-Wrapper 'go test ./internal/model/...' @('-MaxDurationSec', '1')
        $events = Read-WrapperLog
        $overdue = @($events | Where-Object { $_.event -eq 'overdue' })
        $overdueReleases = @($events | Where-Object { $_.event -eq 'release' -and $overdue.Count -eq 1 -and $_.lease_id -eq $overdue[0].lease_id })
        Assert-Wrapper 'overdue_reported_not_killed' ($run.exit_code -eq 0 -and $overdue.Count -eq 1 -and $overdue[0].evicted -eq $false -and -not (Test-Path -LiteralPath $leasePath) -and $overdueReleases.Count -eq 1) ('exit=' + $run.exit_code + ' overdue=' + $overdue.Count + ' releases=' + $overdueReleases.Count)
        Remove-Item Env:OMAI_SELFTEST_SLEEP -ErrorAction SilentlyContinue

        # 8. Parameter validation of the wrapper itself.
        $run = Invoke-Wrapper 'go test ./internal/model/...' @('-MaxDurationSec', '7201')
        Assert-Wrapper 'max_duration_capped' ($run.exit_code -ne 0 -and -not (Test-Path -LiteralPath $leasePath)) ('exit=' + $run.exit_code)
    }
    finally {
        if ($null -eq $savedHeld) { Remove-Item Env:OMAI_LEASE_HELD -ErrorAction SilentlyContinue } else { $env:OMAI_LEASE_HELD = $savedHeld }
        $env:PATH = $savedPath
        foreach ($entry in @(@('OMAI_SELFTEST_OUT', $savedOut), @('OMAI_SELFTEST_LEASE', $savedLease), @('OMAI_SELFTEST_EXIT', $savedExit), @('OMAI_SELFTEST_SLEEP', $savedSleep))) {
            if ($entry[1]) { Set-Item -Path ('Env:' + $entry[0]) -Value $entry[1] } else { Remove-Item -Path ('Env:' + $entry[0]) -ErrorAction SilentlyContinue }
        }
        if (Test-Path -LiteralPath $testDir) { Remove-Item -LiteralPath $testDir -Recurse -Force -ErrorAction SilentlyContinue }
    }

    $failed = @($results | Where-Object { -not $_.passed }).Count
    foreach ($item in $results) {
        $state = 'fail'
        if ($item.passed) { $state = 'pass' }
        [Console]::Out.WriteLine('RESULT|' + $state + '|' + $item.name + '|' + $item.detail)
    }
    [Console]::Out.WriteLine('SUMMARY passed=' + ($results.Count - $failed) + ' failed=' + $failed)
    return $failed
}

if ($settings.SelfTest) {
    $outcome = @(Invoke-OmaiWithLeaseSelfTest -LiveOwnerPid ([int]$settings.OwnerPid))
    exit ([int]($outcome[-1]))
}
exit (Invoke-OmaiWithLease -Settings $settings)
