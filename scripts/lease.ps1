<#
.SYNOPSIS
    Machine-local resource leases for OmAI Engine (contract C9, `resource_lease.v1`, ADR-012).

.DESCRIPTION
    Guarantees one owner per run for the exclusive resources `gpu0` and `cpu-bench`.
    The lock directory is machine-local and outside every repository: `-LockDir`,
    then `$OMAI_LOCK_DIR`, then `<TEMP>\omai-locks`.

    On-disk format (shared with the Go package `internal/lease`, RES-02):
      <lock_dir>/<resource>.lease/owner.json           the live lease, published atomically
      <lock_dir>/<resource>.lease.tmp-<lease_id>/       staging directory of a pending acquire
      <lock_dir>/<resource>.lease.stale-<utc>-<id>/     a broken lease whose owner is dead (kept)
      <lock_dir>/<resource>.lease.released-<id>/        tombstone used while releasing (deleted)
      <lock_dir>/leases.log                             one JSON object per line per event

    A lease is stale only when its owner is not alive (PID gone, or process start time
    differs). Time alone never makes a lease stale: a live owner past its deadline is
    overdue, is reported and logged, and is never evicted (R05).

    Acquire, wait and release in one process (dot-source this file first):
      $lease = Enter-OmaiLease -Resource gpu0 -Agent <agent> -Task <task> -MaxDurationSec 1800
      if ($lease.status -eq 'acquired') { try { ... } finally { Exit-OmaiLease $lease } }

    One-shot command line:
      powershell -NoProfile -File scripts/lease.ps1 -Action Status  -Resource gpu0
      powershell -NoProfile -File scripts/lease.ps1 -Action Acquire -Resource gpu0 -Agent <agent> -Task <task>
      powershell -NoProfile -File scripts/lease.ps1 -Action Release -Resource gpu0 -LeaseId <32-hex>
      powershell -NoProfile -File scripts/lease.ps1 -Action Break   -Resource gpu0
      powershell -NoProfile -File scripts/lease.ps1 -SelfTest

.PARAMETER Action
    Acquire, Status, Release or Break. Empty when the script is dot-sourced as a library.
.PARAMETER Resource
    `gpu0` (any CUDA work) or `cpu-bench` (benchmarks, timed runs and non-light training).
.PARAMETER Agent
    Agent identifier recorded in owner.json and used as the sender of TheDelegator reports.
.PARAMETER Task
    Task identifier recorded as `task_id`.
.PARAMETER MaxDurationSec
    Declared upper bound of the run. Above 7200 s requires owner approval (R05), so it is refused.
.PARAMETER TimeoutSec
    Seconds to wait for a busy resource, polling every 2 s. 0 fails at once.
.PARAMETER LeaseId
    Handle of the lease to release. A release only succeeds when it matches owner.json.
.PARAMETER OwnerPid
    Process that does the work and therefore owns the lease. Default: the parent of this
    process for the command line, or the current process for the library.
.PARAMETER ExpectedVramMb
    Before taking `gpu0`, `nvidia-smi` must report free VRAM of at least this value plus 1024 MB.
.PARAMETER ExpectedRamMb
    Declared RAM need, recorded in owner.json.
.PARAMETER Command
    Description of the work, recorded in owner.json.
.PARAMETER LockDir
    Overrides the lock directory. Use it for isolated tests.
.PARAMETER NoReport
    Skips the TheDelegator progress reports.
.PARAMETER SelfTest
    Runs the C9 proof cases in a private temporary lock directory and exits 0 when all pass.

.NOTES
    Requires Windows PowerShell 5.1 or later. ASCII only on purpose: 5.1 reads BOM-less files as ANSI.
#>
[CmdletBinding()]
param(
    [string]$Action = '',
    [string]$Resource = '',
    [string]$Agent = '',
    [string]$Task = '',
    [ValidateRange(1, 7200)][int]$MaxDurationSec = 1800,
    [ValidateRange(0, 86400)][int]$TimeoutSec = 0,
    [string]$LeaseId = '',
    [int]$OwnerPid = 0,
    [ValidateRange(0, 1048576)][int]$ExpectedVramMb = 0,
    [ValidateRange(0, 1048576)][int]$ExpectedRamMb = 0,
    [string]$Command = '',
    [string]$LockDir = '',
    [switch]$NoReport,
    [switch]$SelfTest
)

$script:OmaiLeaseSchema = 'resource_lease.v1'
$script:OmaiLeaseResources = @('gpu0', 'cpu-bench')
$script:OmaiLeasePollSeconds = 2
$script:OmaiLeaseScriptPath = $PSCommandPath
$script:OmaiLeaseScriptRoot = $PSScriptRoot
$script:OmaiLeaseOverdueSeen = @{}
$script:OmaiLeaseBusPath = $null
$script:OmaiUtf8 = New-Object System.Text.UTF8Encoding($false)
$script:OmaiInvariant = [System.Globalization.CultureInfo]::InvariantCulture

function Get-OmaiInvariantText([datetime]$Value) {
    return $Value.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ss.fffZ', $script:OmaiInvariant)
}

function ConvertTo-OmaiTimestamp($Value) {
    # Canonical form of an RFC 3339 instant, or $null when it cannot be read.
    # Accepts text and also a DateTime: PowerShell 7 ConvertFrom-Json already turns ISO dates
    # into DateTime values, and casting those to text would lose the zone and the milliseconds.
    $utc = ConvertTo-OmaiUtcDateTime $Value
    if ($null -eq $utc) { return $null }
    return (Get-OmaiInvariantText $utc)
}

function ConvertTo-OmaiUtcDateTime($Value) {
    if ($null -eq $Value) { return $null }
    if ($Value -is [datetime]) { return $Value.ToUniversalTime() }
    $text = [string]$Value
    $parsed = [datetime]::MinValue
    if ([datetime]::TryParse($text, $script:OmaiInvariant, [System.Globalization.DateTimeStyles]::RoundtripKind, [ref]$parsed)) {
        return $parsed.ToUniversalTime()
    }
    return $null
}

function Resolve-OmaiLockDir([string]$LockDir) {
    $dir = $LockDir
    if (-not $dir) { $dir = $env:OMAI_LOCK_DIR }
    if (-not $dir) { $dir = Join-Path ([System.IO.Path]::GetTempPath()) 'omai-locks' }
    if (-not (Test-Path -LiteralPath $dir)) { $null = New-Item -ItemType Directory -Path $dir -Force }
    return (Resolve-Path -LiteralPath $dir).ProviderPath
}

function Get-OmaiLeasePath([string]$LockDir, [string]$Resource) {
    return (Join-Path $LockDir ($Resource + '.lease'))
}

function New-OmaiLeaseId {
    $bytes = New-Object byte[] 16
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try { $rng.GetBytes($bytes) } finally { $rng.Dispose() }
    return ([System.BitConverter]::ToString($bytes)).Replace('-', '').ToLowerInvariant()
}

function Get-OmaiProcessStart([int]$ProcessId) {
    # Canonical UTC start time of a live process, or $null when the process is gone.
    # Throws when the start time cannot be read so that callers never treat "unknown" as "dead".
    $process = $null
    try { $process = Get-Process -Id $ProcessId -ErrorAction Stop } catch { return $null }
    try { return (Get-OmaiInvariantText $process.StartTime) } catch { throw "start time of pid $ProcessId is not readable" }
}

function Test-OmaiOwnerAlive($Owner) {
    # C9: the owner is alive while a process with its pid exists and its start time is equal.
    if ($null -eq $Owner) { return $false }
    if ($null -eq $Owner.PSObject.Properties['pid']) { return $false }
    $start = $null
    try { $start = Get-OmaiProcessStart ([int]$Owner.pid) } catch { return $true }
    if (-not $start) { return $false }
    $recorded = ConvertTo-OmaiTimestamp $Owner.process_start_utc
    if (-not $recorded) { return $true }
    return ($start -eq $recorded)
}

function Get-OmaiOwnerRecord([string]$LeaseDir) {
    $file = Join-Path $LeaseDir 'owner.json'
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { return $null }
    try { return (Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json) } catch { return $null }
}

function Get-OmaiOverdueState($Owner) {
    $acquired = ConvertTo-OmaiUtcDateTime $Owner.acquired_at_utc
    if ($null -eq $acquired) { return $null }
    $max = 0
    try { $max = [int]$Owner.max_duration_s } catch { return $null }
    if ($max -le 0) { return $null }
    $late = ((Get-Date).ToUniversalTime() - $acquired.AddSeconds($max)).TotalSeconds
    if ($late -gt 0) { return @{ overdue_by_s = [int][math]::Floor($late) } }
    return $null
}

function Write-OmaiLeaseLog {
    param(
        [string]$LockDir, [Parameter(Mandatory = $true)][string]$Event, [string]$Resource = '',
        [string]$LeaseId = '', [string]$Agent = '', [string]$Task = '', [hashtable]$Details = @{}
    )
    $entry = [ordered]@{
        timestamp_utc = (Get-OmaiInvariantText (Get-Date))
        event         = $Event
        resource      = $Resource
        lease_id      = $LeaseId
        agent         = $Agent
        task_id       = $Task
        pid           = $PID
    }
    foreach ($key in (@($Details.Keys) | Sort-Object)) { $entry[$key] = $Details[$key] }
    $line = ($entry | ConvertTo-Json -Compress -Depth 4)
    $path = Join-Path $LockDir 'leases.log'
    for ($attempt = 0; $attempt -lt 5; $attempt++) {
        try { [System.IO.File]::AppendAllText($path, $line + "`n", $script:OmaiUtf8); return } catch { Start-Sleep -Milliseconds 50 }
    }
}

function Test-OmaiNestedLease([string]$Resource) {
    # A holder exports OMAI_LEASE_HELD to its children; a child never waits on its own parent.
    $held = @()
    if ($env:OMAI_LEASE_HELD) {
        $held = @(($env:OMAI_LEASE_HELD -split ',') | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    }
    return ($held -contains $Resource)
}

function Get-OmaiFreeVramMb {
    # Minimum free VRAM reported by nvidia-smi in MB, or $null when it cannot be verified.
    $smi = Get-Command 'nvidia-smi.exe' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $smi) { $smi = Get-Command 'nvidia-smi' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1 }
    if (-not $smi) { return $null }
    try {
        $lines = @(& $smi.Source '--query-gpu=memory.free' '--format=csv,noheader,nounits' 2>$null)
        if ($LASTEXITCODE -ne 0) { return $null }
        $minimum = $null
        foreach ($line in $lines) {
            $value = 0.0
            if (-not [double]::TryParse(([string]$line).Trim(), [System.Globalization.NumberStyles]::Float, $script:OmaiInvariant, [ref]$value)) { return $null }
            if ($null -eq $minimum -or $value -lt $minimum) { $minimum = $value }
        }
        if ($null -eq $minimum) { return $null }
        return [int]$minimum
    } catch { return $null }
}

function Move-OmaiLeaseDir([string]$Source, [string]$Destination) {
    # Atomic directory rename that never replaces an existing destination.
    # Returns 'moved', 'exists' (the destination is already there) or 'failed'.
    for ($attempt = 0; $attempt -lt 3; $attempt++) {
        try { [System.IO.Directory]::Move($Source, $Destination); return 'moved' }
        catch [System.IO.IOException] {
            if (Test-Path -LiteralPath $Destination) { return 'exists' }
            Start-Sleep -Milliseconds 50
        }
    }
    return 'failed'
}

function Remove-OmaiDeadTempLeases {
    param([string]$LockDir, [string]$Resource, [string]$Agent = '', [string]$Task = '')
    # A leftover staging directory may be removed once its creator is not alive.
    $pattern = $Resource + '.lease.tmp-*'
    foreach ($dir in @(Get-ChildItem -LiteralPath $LockDir -Directory -Filter $pattern -ErrorAction SilentlyContinue)) {
        $creator = Get-OmaiOwnerRecord $dir.FullName
        if ($null -eq $creator) { continue }
        if (Test-OmaiOwnerAlive $creator) { continue }
        try {
            Remove-Item -LiteralPath $dir.FullName -Recurse -Force -ErrorAction Stop
            Write-OmaiLeaseLog -LockDir $LockDir -Event 'tmp_removed' -Resource $Resource -LeaseId ([string]$creator.lease_id) -Agent $Agent -Task $Task -Details @{ owner_pid = $creator.pid }
        } catch { }
    }
}

function Resolve-OmaiBusPath {
    # TheDelegator is a sibling of the canonical checkout, not of the worktree a script runs in.
    if ($null -ne $script:OmaiLeaseBusPath) { return $script:OmaiLeaseBusPath }
    $script:OmaiLeaseBusPath = ''
    $repo = Split-Path -Parent $script:OmaiLeaseScriptRoot
    $candidates = @((Join-Path (Split-Path -Parent $repo) 'thedelegator/bin/delegator.mjs'))
    $git = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($git) {
        try {
            Push-Location $repo
            $common = @(& $git.Source rev-parse --path-format=absolute --git-common-dir 2>$null)
            if ($LASTEXITCODE -eq 0 -and $common.Count -gt 0) {
                $canonical = Split-Path -Parent ([string]$common[0]).Trim()
                $candidates = @((Join-Path (Split-Path -Parent $canonical) 'thedelegator/bin/delegator.mjs')) + $candidates
            }
        } catch { } finally { Pop-Location }
    }
    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath $candidate -PathType Leaf) { $script:OmaiLeaseBusPath = $candidate; break }
    }
    return $script:OmaiLeaseBusPath
}

function Send-OmaiLeaseReport {
    param([string]$From, [string]$To = 'all', [string]$Task = '', [string]$Text)
    # Best effort: TheDelegator has no lease command yet, so visibility is a progress_report.
    # Returns 'sent' or the reason the report was not delivered.
    if (-not $From) { return 'agent_missing' }
    $bus = Resolve-OmaiBusPath
    if (-not $bus) { return 'bus_not_found' }
    if (-not (Get-Command node -CommandType Application -ErrorAction SilentlyContinue)) { return 'node_not_found' }
    $busArgs = @($bus, 'say', ('--from=' + $From), ('--to=' + $To), '--type=progress_report')
    if ($Task) { $busArgs += ('--task=' + $Task) }
    $busArgs += ('--text=' + $Text)
    try {
        Push-Location (Split-Path -Parent $script:OmaiLeaseScriptRoot)
        $reply = @(& node @busArgs 2>&1)
        if ($LASTEXITCODE -eq 0) { return 'sent' }
        $last = [string](@($reply | Where-Object { "$_".Trim() })[-1])
        return ('send_failed: ' + $last.Substring(0, [math]::Min(160, $last.Length)))
    } catch { return ('send_failed: ' + $_.Exception.Message) } finally { Pop-Location }
}

function Enter-OmaiLease {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][ValidateSet('gpu0', 'cpu-bench')][string]$Resource,
        [string]$Agent = '',
        [string]$Task = '',
        [ValidateRange(1, 7200)][int]$MaxDurationSec = 1800,
        [ValidateRange(0, 86400)][int]$TimeoutSec = 0,
        [int]$OwnerPid = $PID,
        [ValidateRange(0, 1048576)][int]$ExpectedVramMb = 0,
        [ValidateRange(0, 1048576)][int]$ExpectedRamMb = 0,
        [string]$Command = '',
        [string]$LockDir = '',
        [switch]$NoReport
    )
    $LockDir = Resolve-OmaiLockDir $LockDir
    $leasePath = Get-OmaiLeasePath $LockDir $Resource
    $result = [ordered]@{
        status = 'busy'; resource = $Resource; lock_dir = $LockDir; lease_id = $null
        holder = $null; reason = $null; message = $null; retryable = $true; owner = $null
    }

    if (Test-OmaiNestedLease $Resource) {
        Write-OmaiLeaseLog -LockDir $LockDir -Event 'nested_denied' -Resource $Resource -Agent $Agent -Task $Task -Details @{ held = $env:OMAI_LEASE_HELD }
        $result.status = 'nested'
        $result.reason = 'nested'
        $result.retryable = $false
        $result.message = 'resource ' + $Resource + ' is already listed in OMAI_LEASE_HELD; a nested acquire never waits on its parent'
        return $result
    }

    if ($Resource -eq 'gpu0') {
        $free = Get-OmaiFreeVramMb
        $required = $ExpectedVramMb + 1024
        if ($null -eq $free) {
            Write-OmaiLeaseLog -LockDir $LockDir -Event 'preflight_failed' -Resource $Resource -Agent $Agent -Task $Task -Details @{ reason = 'vram_unverified' }
            $result.status = 'vram_unverified'
            $result.reason = 'vram_unverified'
            $result.retryable = $false
            $result.message = 'nvidia-smi did not report free VRAM, so gpu0 cannot be verified'
            return $result
        }
        if ($free -lt $required) {
            Write-OmaiLeaseLog -LockDir $LockDir -Event 'preflight_failed' -Resource $Resource -Agent $Agent -Task $Task -Details @{ reason = 'vram_insufficient'; free_vram_mb = $free; required_vram_mb = $required }
            $result.status = 'vram_insufficient'
            $result.reason = 'vram_insufficient'
            $result.message = 'free VRAM is ' + $free + ' MB but gpu0 needs at least ' + $required + ' MB'
            return $result
        }
    }

    $ownerStart = $null
    try { $ownerStart = Get-OmaiProcessStart $OwnerPid } catch { $ownerStart = 'unreadable' }
    if ($ownerStart -eq 'unreadable') {
        $result.status = 'invalid_owner'
        $result.reason = 'owner_start_unreadable'
        $result.retryable = $false
        $result.message = 'the start time of owner pid ' + $OwnerPid + ' cannot be read'
        return $result
    }
    if (-not $ownerStart) {
        $result.status = 'invalid_owner'
        $result.reason = 'owner_not_running'
        $result.retryable = $false
        $result.message = 'owner pid ' + $OwnerPid + ' is not running'
        return $result
    }

    $deadline = (Get-Date).AddSeconds($TimeoutSec)
    $leaseId = New-OmaiLeaseId
    while ($true) {
        Remove-OmaiDeadTempLeases -LockDir $LockDir -Resource $Resource -Agent $Agent -Task $Task
        $staging = Join-Path $LockDir ($Resource + '.lease.tmp-' + $leaseId)
        if (Test-Path -LiteralPath $staging) { Remove-Item -LiteralPath $staging -Recurse -Force -ErrorAction SilentlyContinue }
        $null = New-Item -ItemType Directory -Path $staging -Force
        $owner = [ordered]@{
            schema_version = $script:OmaiLeaseSchema; lease_id = $leaseId; resource = $Resource
            agent = $Agent; task_id = $Task; pid = $OwnerPid; process_start_utc = $ownerStart
            hostname = $env:COMPUTERNAME; acquired_at_utc = (Get-OmaiInvariantText (Get-Date))
            max_duration_s = $MaxDurationSec; expected_vram_mb = $ExpectedVramMb
            expected_ram_mb = $ExpectedRamMb; command = $Command
        }
        [System.IO.File]::WriteAllText((Join-Path $staging 'owner.json'), (($owner | ConvertTo-Json -Compress -Depth 4) + "`n"), $script:OmaiUtf8)

        $publish = Move-OmaiLeaseDir $staging $leasePath
        if ($publish -eq 'moved') {
            Write-OmaiLeaseLog -LockDir $LockDir -Event 'acquire' -Resource $Resource -LeaseId $leaseId -Agent $Agent -Task $Task -Details @{ owner_pid = $OwnerPid; max_duration_s = $MaxDurationSec }
            $result.status = 'acquired'
            $result.lease_id = $leaseId
            $result.owner = $owner
            if (-not $NoReport -and $Agent) {
                $text = 'resource_lease.v1 acquired ' + $Resource + ' by ' + $Agent + ' for ' + $Task + ': lease_id ' + $leaseId + ', pid ' + $OwnerPid + ', max_duration_s ' + $MaxDurationSec
                $sent = Send-OmaiLeaseReport -From $Agent -Task $Task -Text $text
                if ($sent -ne 'sent') { Write-OmaiLeaseLog -LockDir $LockDir -Event 'report_failed' -Resource $Resource -LeaseId $leaseId -Agent $Agent -Task $Task -Details @{ reason = $sent } }
            }
            return $result
        }
        if (Test-Path -LiteralPath $staging) { Remove-Item -LiteralPath $staging -Recurse -Force -ErrorAction SilentlyContinue }
        if ($publish -eq 'failed') {
            Write-OmaiLeaseLog -LockDir $LockDir -Event 'publish_failed' -Resource $Resource -Agent $Agent -Task $Task
            $result.status = 'error'
            $result.reason = 'publish_failed'
            $result.retryable = $false
            $result.message = 'the lease directory could not be renamed'
            return $result
        }

        # Busy: judge the current holder before waiting.
        $holder = Get-OmaiOwnerRecord $leasePath
        if ($null -eq $holder) {
            # Without a readable owner record liveness cannot be judged; the directory is never touched.
            Write-OmaiLeaseLog -LockDir $LockDir -Event 'owner_record_missing' -Resource $Resource -Agent $Agent -Task $Task
            $result.reason = 'owner_record_missing'
            $result.retryable = $false
            $result.message = 'resource ' + $Resource + ' is held by a lease without a readable owner record'
        }
        elseif (-not (Test-OmaiOwnerAlive $holder)) {
            $stale = $leasePath + '.stale-' + ((Get-Date).ToUniversalTime().ToString('yyyyMMddTHHmmssfffZ', $script:OmaiInvariant)) + '-' + [string]$holder.lease_id
            if ((Move-OmaiLeaseDir $leasePath $stale) -eq 'moved') {
                Write-OmaiLeaseLog -LockDir $LockDir -Event 'break' -Resource $Resource -LeaseId ([string]$holder.lease_id) -Agent $Agent -Task $Task -Details @{ reason = 'owner_not_alive'; owner_pid = $holder.pid; stale_dir = (Split-Path -Leaf $stale) }
                continue
            }
            # Another waiter broke it first: fall through and look again after the poll interval.
            $result.reason = 'holder_changed'
        }
        else {
            $result.holder = $holder
            $result.reason = 'held'
            $result.message = 'resource ' + $Resource + ' is held by ' + [string]$holder.agent + ' (task ' + [string]$holder.task_id + ', pid ' + [string]$holder.pid + ')'
            $overdue = Get-OmaiOverdueState $holder
            if ($null -ne $overdue) {
                $holderId = [string]$holder.lease_id
                Write-OmaiLeaseLog -LockDir $LockDir -Event 'overdue' -Resource $Resource -LeaseId $holderId -Agent $Agent -Task $Task -Details @{ holder_agent = [string]$holder.agent; holder_task_id = [string]$holder.task_id; owner_pid = $holder.pid; overdue_by_s = $overdue.overdue_by_s; evicted = $false }
                if (-not $NoReport -and $Agent -and -not $script:OmaiLeaseOverdueSeen.ContainsKey($holderId)) {
                    $script:OmaiLeaseOverdueSeen[$holderId] = $true
                    $text = 'resource_lease.v1 overdue ' + $Resource + ': holder ' + [string]$holder.agent + ' (task ' + [string]$holder.task_id + ', lease_id ' + $holderId + ', pid ' + [string]$holder.pid + ') exceeded max_duration_s ' + [string]$holder.max_duration_s + ' by ' + $overdue.overdue_by_s + ' s. The live owner is not evicted; ending it is the owner decision (R05).'
                    $sent = Send-OmaiLeaseReport -From $Agent -To ([string]$holder.agent) -Task $Task -Text $text
                    if ($sent -ne 'sent') { Write-OmaiLeaseLog -LockDir $LockDir -Event 'report_failed' -Resource $Resource -LeaseId $holderId -Agent $Agent -Task $Task -Details @{ reason = $sent } }
                }
            }
        }
        if ((Get-Date) -ge $deadline) { return $result }
        Start-Sleep -Seconds $script:OmaiLeasePollSeconds
    }
}

function Exit-OmaiLease {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)]$Handle)
    # Releases only a lease whose owner.json still carries the handle's lease_id.
    $Resource = [string]$Handle.resource
    $leaseId = [string]$Handle.lease_id
    $LockDir = Resolve-OmaiLockDir ([string]$Handle.lock_dir)
    $Agent = [string]$Handle.agent
    $Task = [string]$Handle.task_id
    if ($Handle -is [System.Collections.IDictionary] -and $Handle.Contains('owner') -and $Handle['owner']) {
        $Agent = [string]$Handle['owner'].agent
        $Task = [string]$Handle['owner'].task_id
    }
    $leasePath = Get-OmaiLeasePath $LockDir $Resource
    $outcome = [ordered]@{ status = 'skipped'; resource = $Resource; lease_id = $leaseId; reason = $null }

    if (-not (Test-Path -LiteralPath $leasePath)) {
        $outcome.reason = 'lease_missing'
        Write-OmaiLeaseLog -LockDir $LockDir -Event 'release_skipped' -Resource $Resource -LeaseId $leaseId -Agent $Agent -Task $Task -Details @{ reason = 'lease_missing' }
        return $outcome
    }
    $owner = Get-OmaiOwnerRecord $leasePath
    if ($null -eq $owner -or [string]$owner.lease_id -ne $leaseId) {
        $outcome.reason = 'lease_id_mismatch'
        Write-OmaiLeaseLog -LockDir $LockDir -Event 'release_skipped' -Resource $Resource -LeaseId $leaseId -Agent $Agent -Task $Task -Details @{ reason = 'lease_id_mismatch'; current_lease_id = [string]$owner.lease_id }
        return $outcome
    }
    # A one-shot release passes only the handle: the owner record completes the audit trail.
    if (-not $Agent) { $Agent = [string]$owner.agent }
    if (-not $Task) { $Task = [string]$owner.task_id }
    $tombstone = $leasePath + '.released-' + $leaseId
    if ((Move-OmaiLeaseDir $leasePath $tombstone) -ne 'moved') {
        $outcome.reason = 'rename_failed'
        Write-OmaiLeaseLog -LockDir $LockDir -Event 'release_skipped' -Resource $Resource -LeaseId $leaseId -Agent $Agent -Task $Task -Details @{ reason = 'rename_failed' }
        return $outcome
    }
    # Re-check inside the tombstone: a successor's lease must never be deleted.
    $inside = Get-OmaiOwnerRecord $tombstone
    if ($null -eq $inside -or [string]$inside.lease_id -ne $leaseId) {
        $null = Move-OmaiLeaseDir $tombstone $leasePath
        $outcome.reason = 'lease_id_mismatch_after_rename'
        Write-OmaiLeaseLog -LockDir $LockDir -Event 'release_skipped' -Resource $Resource -LeaseId $leaseId -Agent $Agent -Task $Task -Details @{ reason = 'lease_id_mismatch_after_rename' }
        return $outcome
    }
    Remove-Item -LiteralPath $tombstone -Recurse -Force -ErrorAction SilentlyContinue
    $outcome.status = 'released'
    Write-OmaiLeaseLog -LockDir $LockDir -Event 'release' -Resource $Resource -LeaseId $leaseId -Agent $Agent -Task $Task -Details @{ owner_pid = $owner.pid }
    return $outcome
}

function Get-OmaiLeaseStatus {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][ValidateSet('gpu0', 'cpu-bench')][string]$Resource, [string]$LockDir = '')
    $LockDir = Resolve-OmaiLockDir $LockDir
    $leasePath = Get-OmaiLeasePath $LockDir $Resource
    $status = [ordered]@{
        schema_version = $script:OmaiLeaseSchema; resource = $Resource; state = 'free'; lock_dir = $LockDir
        owner = $null; owner_alive = $null; overdue = $false; overdue_by_s = 0; nested = [bool](Test-OmaiNestedLease $Resource)
    }
    if (-not (Test-Path -LiteralPath $leasePath)) { return $status }
    $owner = Get-OmaiOwnerRecord $leasePath
    $status.owner = $owner
    if ($null -eq $owner) { $status.state = 'unknown'; return $status }
    $status.owner_alive = [bool](Test-OmaiOwnerAlive $owner)
    if (-not $status.owner_alive) { $status.state = 'stale'; return $status }
    $status.state = 'held'
    $overdue = Get-OmaiOverdueState $owner
    if ($null -ne $overdue) { $status.overdue = $true; $status.overdue_by_s = $overdue.overdue_by_s }
    return $status
}

function Break-OmaiStaleLease {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][ValidateSet('gpu0', 'cpu-bench')][string]$Resource, [string]$LockDir = '', [string]$Agent = '', [string]$Task = '')
    # Breaks the lease only when its owner is not alive; a live owner is never evicted.
    $LockDir = Resolve-OmaiLockDir $LockDir
    $leasePath = Get-OmaiLeasePath $LockDir $Resource
    $outcome = [ordered]@{ status = 'skipped'; resource = $Resource; reason = $null }
    if (-not (Test-Path -LiteralPath $leasePath)) { $outcome.reason = 'lease_missing'; return $outcome }
    $owner = Get-OmaiOwnerRecord $leasePath
    if ($null -eq $owner) { $outcome.reason = 'owner_record_missing'; return $outcome }
    if (Test-OmaiOwnerAlive $owner) { $outcome.reason = 'owner_alive'; return $outcome }
    $stale = $leasePath + '.stale-' + ((Get-Date).ToUniversalTime().ToString('yyyyMMddTHHmmssfffZ', $script:OmaiInvariant)) + '-' + [string]$owner.lease_id
    if ((Move-OmaiLeaseDir $leasePath $stale) -ne 'moved') { $outcome.reason = 'rename_failed'; return $outcome }
    $outcome.status = 'broken'
    Write-OmaiLeaseLog -LockDir $LockDir -Event 'break' -Resource $Resource -LeaseId ([string]$owner.lease_id) -Agent $Agent -Task $Task -Details @{ reason = 'owner_not_alive'; owner_pid = $owner.pid; stale_dir = (Split-Path -Leaf $stale) }
    return $outcome
}

function ConvertTo-OmaiProcessArg([string]$Argument) {
    # Quotes one argument for a Windows command line (CRT rules).
    if ($Argument.Length -gt 0 -and $Argument -notmatch '[\s"]') { return $Argument }
    $builder = New-Object System.Text.StringBuilder
    [void]$builder.Append('"')
    $backslashes = 0
    foreach ($char in $Argument.ToCharArray()) {
        if ($char -eq '\') { $backslashes++; continue }
        if ($char -eq '"') {
            [void]$builder.Append(('\' * (2 * $backslashes + 1)))
            [void]$builder.Append('"')
            $backslashes = 0
            continue
        }
        if ($backslashes -gt 0) { [void]$builder.Append(('\' * $backslashes)); $backslashes = 0 }
        [void]$builder.Append($char)
    }
    if ($backslashes -gt 0) { [void]$builder.Append(('\' * (2 * $backslashes))) }
    [void]$builder.Append('"')
    return $builder.ToString()
}

function Split-OmaiCommandLine([string]$CommandLine) {
    # Splits one command line string into arguments, honouring double quotes.
    $tokens = New-Object System.Collections.Generic.List[string]
    $current = New-Object System.Text.StringBuilder
    $quoted = $false
    $started = $false
    foreach ($char in $CommandLine.ToCharArray()) {
        if ($char -eq '"') { $quoted = -not $quoted; $started = $true; continue }
        if (-not $quoted -and [char]::IsWhiteSpace($char)) {
            if ($started) { $tokens.Add($current.ToString()); $null = $current.Clear(); $started = $false }
            continue
        }
        [void]$current.Append($char)
        $started = $true
    }
    if ($started) { $tokens.Add($current.ToString()) }
    return $tokens.ToArray()
}

function Write-OmaiJson($Object) {
    # Machine-readable output goes straight to stdout; script output streams stay clean.
    [Console]::Out.WriteLine(($Object | ConvertTo-Json -Compress -Depth 6))
}

function Start-OmaiScriptProcess([string]$ScriptPath, [string[]]$Arguments) {
    # Runs a project script in a separate instance of the current PowerShell host.
    $info = New-Object System.Diagnostics.ProcessStartInfo
    $info.FileName = (Get-Process -Id $PID).Path
    $info.Arguments = '-NoProfile -ExecutionPolicy Bypass -File ' + (ConvertTo-OmaiProcessArg $ScriptPath) + ' ' + (($Arguments | ForEach-Object { ConvertTo-OmaiProcessArg $_ }) -join ' ')
    $info.UseShellExecute = $false
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    return [System.Diagnostics.Process]::Start($info)
}

function Invoke-OmaiLeaseSelfTest {
    [CmdletBinding()]
    param([switch]$IncludeWrapper)
    # Proves the C9 cases in a private temporary lock directory. Nothing touches the real one.
    $results = New-Object System.Collections.Generic.List[object]
    $testDir = Join-Path ([System.IO.Path]::GetTempPath()) ('omai-lease-selftest-' + [guid]::NewGuid().ToString('N'))
    $lock = Join-Path $testDir 'locks'
    $null = New-Item -ItemType Directory -Path $lock -Force
    $savedHeld = $env:OMAI_LEASE_HELD
    $savedLock = $env:OMAI_LOCK_DIR

    function Assert-Lease([string]$Name, [bool]$Condition, [string]$Detail = '') {
        $results.Add([pscustomobject]@{ name = $Name; passed = [bool]$Condition; detail = $Detail })
    }
    function New-FakeLease([string]$LeaseResource, [int]$OwnerProcessId, [string]$StartUtc, [datetime]$AcquiredUtc, [int]$MaxSeconds) {
        $id = New-OmaiLeaseId
        $dir = Get-OmaiLeasePath $lock $LeaseResource
        $null = New-Item -ItemType Directory -Path $dir -Force
        $record = [ordered]@{
            schema_version = $script:OmaiLeaseSchema; lease_id = $id; resource = $LeaseResource; agent = 'selftest'
            task_id = 'RES-01'; pid = $OwnerProcessId; process_start_utc = $StartUtc; hostname = 'selftest'
            acquired_at_utc = (Get-OmaiInvariantText $AcquiredUtc); max_duration_s = $MaxSeconds
            expected_vram_mb = 0; expected_ram_mb = 0; command = 'selftest'
        }
        [System.IO.File]::WriteAllText((Join-Path $dir 'owner.json'), (($record | ConvertTo-Json -Compress -Depth 4) + "`n"), $script:OmaiUtf8)
        return $record
    }
    function Read-TestLog {
        $events = @()
        foreach ($line in @(Get-Content -LiteralPath (Join-Path $lock 'leases.log') -Encoding UTF8 -ErrorAction SilentlyContinue)) {
            if ($line.Trim()) { $events += , ($line | ConvertFrom-Json) }
        }
        return ,$events
    }

    try {
        Remove-Item Env:OMAI_LEASE_HELD -ErrorAction SilentlyContinue
        $myStart = Get-OmaiProcessStart $PID
        $leasePath = Get-OmaiLeasePath $lock 'cpu-bench'

        # 1. Two competitors, one winner: the no-replace rename decides.
        $common = @('-Action', 'Acquire', '-Resource', 'cpu-bench', '-Agent', 'selftest', '-Task', 'RES-01', '-LockDir', $lock, '-OwnerPid', "$PID", '-NoReport')
        $racers = @((Start-OmaiScriptProcess $script:OmaiLeaseScriptPath $common), (Start-OmaiScriptProcess $script:OmaiLeaseScriptPath $common))
        $wins = 0
        foreach ($racer in $racers) {
            $null = $racer.StandardOutput.ReadToEnd()
            $null = $racer.StandardError.ReadToEnd()
            $racer.WaitForExit()
            if ($racer.ExitCode -eq 0) { $wins++ }
        }
        $held = Get-OmaiOwnerRecord $leasePath
        $rawRecord = ''
        if (Test-Path -LiteralPath (Join-Path $leasePath 'owner.json') -PathType Leaf) { $rawRecord = [System.IO.File]::ReadAllText((Join-Path $leasePath 'owner.json')) }
        Assert-Lease 'two_competitors_one_winner' ($wins -eq 1 -and $null -ne $held) ('winners=' + $wins)
        Assert-Lease 'owner_record_schema' ($null -ne $held -and $held.schema_version -eq $script:OmaiLeaseSchema -and $held.lease_id -match '^[0-9a-f]{32}$' -and $held.pid -eq $PID -and (ConvertTo-OmaiTimestamp $held.process_start_utc) -eq $myStart -and $rawRecord -match '"process_start_utc":"\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}Z"' -and $held.max_duration_s -eq 1800 -and $held.agent -eq 'selftest' -and $held.task_id -eq 'RES-01') ''
        $released = Exit-OmaiLease @{ resource = 'cpu-bench'; lease_id = [string]$held.lease_id; lock_dir = $lock }
        Assert-Lease 'release_with_matching_id' ($released.status -eq 'released' -and -not (Test-Path -LiteralPath $leasePath) -and @(Get-ChildItem -LiteralPath $lock -Directory -Filter 'cpu-bench.lease.released-*').Count -eq 0) ('status=' + $released.status)

        # 2. An existing destination is never replaced, even without an owner record.
        $null = New-Item -ItemType Directory -Path $leasePath -Force
        [System.IO.File]::WriteAllText((Join-Path $leasePath 'sentinel.txt'), 'keep', $script:OmaiUtf8)
        $busy = Enter-OmaiLease -Resource cpu-bench -Agent selftest -Task RES-01 -LockDir $lock -OwnerPid $PID -NoReport
        Assert-Lease 'existing_destination_not_replaced' ($busy.status -eq 'busy' -and (Test-Path -LiteralPath (Join-Path $leasePath 'sentinel.txt')) -and @(Get-ChildItem -LiteralPath $lock -Directory -Filter 'cpu-bench.lease.tmp-*').Count -eq 0) ('status=' + $busy.status + ' reason=' + $busy.reason)
        Remove-Item -LiteralPath $leasePath -Recurse -Force

        # 3. Dead owner: a finished process can no longer hold the resource.
        $ghost = Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\cmd.exe') -ArgumentList '/c exit 0' -PassThru -WindowStyle Hidden
        $ghost.WaitForExit()
        $dead = New-FakeLease 'cpu-bench' $ghost.Id '2000-01-01T00:00:00.000Z' (Get-Date).ToUniversalTime().AddMinutes(-5) 600
        $afterDead = Enter-OmaiLease -Resource cpu-bench -Agent selftest -Task RES-01 -LockDir $lock -OwnerPid $PID -NoReport
        $staleDirs = @(Get-ChildItem -LiteralPath $lock -Directory -Filter ('cpu-bench.lease.stale-*-' + $dead.lease_id))
        Assert-Lease 'dead_owner_is_broken' ($afterDead.status -eq 'acquired' -and $staleDirs.Count -eq 1 -and (Test-Path -LiteralPath (Join-Path $staleDirs[0].FullName 'owner.json'))) ('status=' + $afterDead.status)
        $null = Exit-OmaiLease $afterDead

        # 4. Reused PID: same number, different start time, is not the owner.
        $reusedStart = Get-OmaiInvariantText ((Get-Date).ToUniversalTime().AddSeconds(-5))
        $reused = New-FakeLease 'cpu-bench' $PID $reusedStart (Get-Date).ToUniversalTime().AddMinutes(-5) 600
        $afterReused = Enter-OmaiLease -Resource cpu-bench -Agent selftest -Task RES-01 -LockDir $lock -OwnerPid $PID -NoReport
        Assert-Lease 'reused_pid_is_not_owner' ($afterReused.status -eq 'acquired' -and @(Get-ChildItem -LiteralPath $lock -Directory -Filter ('cpu-bench.lease.stale-*-' + $reused.lease_id)).Count -eq 1) ('status=' + $afterReused.status)

        # 5. The previous owner releases late, after a successor holds the resource.
        $lateRelease = Exit-OmaiLease @{ resource = 'cpu-bench'; lease_id = [string]$reused.lease_id; lock_dir = $lock }
        $successor = Get-OmaiOwnerRecord $leasePath
        Assert-Lease 'late_release_skips_successor' ($lateRelease.status -eq 'skipped' -and $lateRelease.reason -eq 'lease_id_mismatch' -and $null -ne $successor -and $successor.lease_id -eq $afterReused.lease_id -and (Test-Path -LiteralPath $leasePath)) ('status=' + $lateRelease.status)
        $null = Exit-OmaiLease $afterReused

        # 6. Live owner past the deadline: reported as overdue, never evicted.
        $live = New-FakeLease 'cpu-bench' $PID $myStart (Get-Date).ToUniversalTime().AddHours(-1) 60
        $statusHeld = Get-OmaiLeaseStatus -Resource cpu-bench -LockDir $lock
        $watch = [System.Diagnostics.Stopwatch]::StartNew()
        $afterLive = Enter-OmaiLease -Resource cpu-bench -Agent selftest -Task RES-01 -LockDir $lock -OwnerPid $PID -TimeoutSec 2 -NoReport
        $watch.Stop()
        $still = Get-OmaiOwnerRecord $leasePath
        $events = Read-TestLog
        $overdueLines = @($events | Where-Object { $_.event -eq 'overdue' -and $_.lease_id -eq $live.lease_id })
        $breakLines = @($events | Where-Object { $_.event -eq 'break' -and $_.lease_id -eq $live.lease_id })
        Assert-Lease 'live_owner_overdue_not_evicted' ($afterLive.status -eq 'busy' -and $afterLive.retryable -and $null -ne $afterLive.holder -and $afterLive.holder.lease_id -eq $live.lease_id -and $null -ne $still -and $still.lease_id -eq $live.lease_id -and $statusHeld.state -eq 'held' -and $statusHeld.overdue -and $overdueLines.Count -ge 1 -and $overdueLines[0].evicted -eq $false -and $breakLines.Count -eq 0) ('status=' + $afterLive.status)
        Assert-Lease 'waiter_polls_until_timeout' ($watch.Elapsed.TotalSeconds -ge 2 -and $watch.Elapsed.TotalSeconds -lt 8) ('elapsed_s=' + [int]$watch.Elapsed.TotalSeconds)
        $notBroken = Break-OmaiStaleLease -Resource cpu-bench -LockDir $lock
        Assert-Lease 'break_refuses_live_owner' ($notBroken.status -eq 'skipped' -and $notBroken.reason -eq 'owner_alive' -and (Test-Path -LiteralPath $leasePath)) ('reason=' + $notBroken.reason)
        $manualBreak = Break-OmaiStaleLease -Resource gpu0 -LockDir $lock
        Assert-Lease 'break_without_lease' ($manualBreak.status -eq 'skipped' -and $manualBreak.reason -eq 'lease_missing') ''
        Remove-Item -LiteralPath $leasePath -Recurse -Force

        # 7. Nested acquisition is denied at once and never waits.
        $env:OMAI_LEASE_HELD = 'cpu-bench'
        $watch.Restart()
        $nested = Enter-OmaiLease -Resource cpu-bench -Agent selftest -Task RES-01 -LockDir $lock -OwnerPid $PID -TimeoutSec 10 -NoReport
        $watch.Stop()
        $events = Read-TestLog
        Assert-Lease 'nested_acquire_denied' ($nested.status -eq 'nested' -and -not $nested.retryable -and $watch.Elapsed.TotalSeconds -lt 1 -and -not (Test-Path -LiteralPath $leasePath) -and @($events | Where-Object { $_.event -eq 'nested_denied' }).Count -eq 1) ('status=' + $nested.status)
        $env:OMAI_LEASE_HELD = 'gpu0'
        Assert-Lease 'other_held_resource_does_not_block' (-not (Test-OmaiNestedLease 'cpu-bench')) ''
        Remove-Item Env:OMAI_LEASE_HELD -ErrorAction SilentlyContinue

        # 8. A staging directory of a dead creator is removed; of a live creator is kept.
        $deadTemp = Join-Path $lock ('cpu-bench.lease.tmp-' + (New-OmaiLeaseId))
        $null = New-Item -ItemType Directory -Path $deadTemp -Force
        [System.IO.File]::WriteAllText((Join-Path $deadTemp 'owner.json'), ((@{ lease_id = 'dead'; pid = $ghost.Id; process_start_utc = '2000-01-01T00:00:00.000Z' } | ConvertTo-Json -Compress) + "`n"), $script:OmaiUtf8)
        $liveTemp = Join-Path $lock ('cpu-bench.lease.tmp-' + (New-OmaiLeaseId))
        $null = New-Item -ItemType Directory -Path $liveTemp -Force
        [System.IO.File]::WriteAllText((Join-Path $liveTemp 'owner.json'), ((@{ lease_id = 'live'; pid = $PID; process_start_utc = $myStart } | ConvertTo-Json -Compress) + "`n"), $script:OmaiUtf8)
        $fresh = Enter-OmaiLease -Resource cpu-bench -Agent selftest -Task RES-01 -LockDir $lock -OwnerPid $PID -NoReport
        Assert-Lease 'dead_creator_tmp_removed_live_kept' ($fresh.status -eq 'acquired' -and -not (Test-Path -LiteralPath $deadTemp) -and (Test-Path -LiteralPath $liveTemp)) ('status=' + $fresh.status)
        Remove-Item -LiteralPath $liveTemp -Recurse -Force
        $null = Exit-OmaiLease $fresh
        $doubleRelease = Exit-OmaiLease $fresh
        Assert-Lease 'release_twice_is_skipped' ($doubleRelease.status -eq 'skipped' -and $doubleRelease.reason -eq 'lease_missing') ('reason=' + $doubleRelease.reason)

        # 9. The audit log holds one JSON object per line; the CLI speaks JSON with exit codes.
        $events = Read-TestLog
        $kinds = @($events | ForEach-Object { $_.event } | Sort-Object -Unique)
        Assert-Lease 'log_is_json_lines' ($kinds -contains 'acquire' -and $kinds -contains 'release' -and $kinds -contains 'break' -and $kinds -contains 'overdue' -and $kinds -contains 'release_skipped' -and $kinds -contains 'nested_denied' -and $kinds -contains 'tmp_removed' -and @($events | Where-Object { -not $_.timestamp_utc -or -not $_.event -or -not $_.resource }).Count -eq 0) ('events=' + ($kinds -join ','))

        $cliStatus = Start-OmaiScriptProcess $script:OmaiLeaseScriptPath @('-Action', 'Status', '-Resource', 'cpu-bench', '-LockDir', $lock)
        $cliStatusOut = $cliStatus.StandardOutput.ReadToEnd()
        $null = $cliStatus.StandardError.ReadToEnd()
        $cliStatus.WaitForExit()
        Assert-Lease 'cli_status_is_json' ($cliStatus.ExitCode -eq 0 -and (($cliStatusOut | ConvertFrom-Json).state) -eq 'free') ('exit=' + $cliStatus.ExitCode)

        $cliVram = Start-OmaiScriptProcess $script:OmaiLeaseScriptPath @('-Action', 'Acquire', '-Resource', 'gpu0', '-Agent', 'selftest', '-Task', 'RES-01', '-LockDir', $lock, '-NoReport', '-ExpectedVramMb', '1048576')
        $cliVramOut = $cliVram.StandardOutput.ReadToEnd()
        $null = $cliVram.StandardError.ReadToEnd()
        $cliVram.WaitForExit()
        $cliVramError = $null
        try { $cliVramError = ($cliVramOut | ConvertFrom-Json).error } catch { }
        Assert-Lease 'cli_vram_preflight_refuses' ($cliVram.ExitCode -eq 4 -and $null -ne $cliVramError -and $cliVramError.code -eq 'lease_unavailable' -and -not (Test-Path -LiteralPath (Get-OmaiLeasePath $lock 'gpu0'))) ('exit=' + $cliVram.ExitCode + ' out=' + $cliVramOut.Trim())

        $cliUsage = Start-OmaiScriptProcess $script:OmaiLeaseScriptPath @('-Action', 'Acquire', '-Resource', 'cpu-bench', '-LockDir', $lock, '-NoReport')
        $null = $cliUsage.StandardOutput.ReadToEnd()
        $null = $cliUsage.StandardError.ReadToEnd()
        $cliUsage.WaitForExit()
        Assert-Lease 'cli_usage_error' ($cliUsage.ExitCode -eq 2 -and -not (Test-Path -LiteralPath $leasePath)) ('exit=' + $cliUsage.ExitCode)
    }
    finally {
        if ($null -eq $savedHeld) { Remove-Item Env:OMAI_LEASE_HELD -ErrorAction SilentlyContinue } else { $env:OMAI_LEASE_HELD = $savedHeld }
        if ($savedLock) { $env:OMAI_LOCK_DIR = $savedLock } else { Remove-Item Env:OMAI_LOCK_DIR -ErrorAction SilentlyContinue }
        if (Test-Path -LiteralPath $testDir) { Remove-Item -LiteralPath $testDir -Recurse -Force -ErrorAction SilentlyContinue }
    }

    if ($IncludeWrapper) {
        $wrapper = Join-Path $script:OmaiLeaseScriptRoot 'with-lease.ps1'
        if (-not (Test-Path -LiteralPath $wrapper)) {
            $results.Add([pscustomobject]@{ name = 'wrapper_selftest'; passed = $false; detail = 'with-lease.ps1 not found' })
        }
        else {
            $child = Start-OmaiScriptProcess $wrapper @('-SelfTest', '-OwnerPid', "$PID")
            $childOut = $child.StandardOutput.ReadToEnd()
            $null = $child.StandardError.ReadToEnd()
            $child.WaitForExit()
            $lines = @($childOut -split "`r?`n" | Where-Object { $_.StartsWith('RESULT|') })
            if ($lines.Count -eq 0) { $results.Add([pscustomobject]@{ name = 'wrapper_selftest'; passed = $false; detail = ('exit=' + $child.ExitCode) }) }
            foreach ($line in $lines) {
                $parts = $line -split '\|', 4
                $results.Add([pscustomobject]@{ name = 'wrapper_' + $parts[2]; passed = ($parts[1] -eq 'pass'); detail = $parts[3] })
            }
        }
    }

    $failed = @($results | Where-Object { -not $_.passed }).Count
    foreach ($item in $results) {
        if ($item.passed) { Write-Host ('PASS ' + $item.name) } else { Write-Host ('FAIL ' + $item.name + ' :: ' + $item.detail) }
    }
    Write-Host ('SUMMARY passed=' + ($results.Count - $failed) + ' failed=' + $failed)
    return $failed
}

function Invoke-OmaiLeaseCli {
    param(
        [string]$Action = '', [string]$Resource = '', [string]$Agent = '', [string]$Task = '',
        [int]$MaxDurationSec = 1800, [int]$TimeoutSec = 0, [string]$LeaseId = '', [int]$OwnerPid = 0,
        [int]$ExpectedVramMb = 0, [int]$ExpectedRamMb = 0, [string]$Command = '', [string]$LockDir = '',
        [switch]$NoReport
    )
    $ErrorActionPreference = 'Stop'
    if ($Action -notin @('Acquire', 'Status', 'Release', 'Break')) {
        Write-Host 'Usage: lease.ps1 -Action Acquire|Status|Release|Break -Resource gpu0|cpu-bench [-Agent ID] [-Task ID] [-LeaseId ID] [-OwnerPid PID] [-MaxDurationSec N] [-TimeoutSec N] [-LockDir DIR] [-NoReport]  |  lease.ps1 -SelfTest'
        return 2
    }
    if ($Resource -notin $script:OmaiLeaseResources) {
        Write-Host ('-Resource must be one of: ' + ($script:OmaiLeaseResources -join ', '))
        return 2
    }
    $pathArgs = @{ Resource = $Resource; LockDir = $LockDir }
    switch ($Action) {
        'Status' {
            Write-OmaiJson (Get-OmaiLeaseStatus @pathArgs)
            return 0
        }
        'Break' {
            $outcome = Break-OmaiStaleLease -Resource $Resource -LockDir $LockDir -Agent $Agent -Task $Task
            Write-OmaiJson ([ordered]@{ schema_version = $script:OmaiLeaseSchema; status = $outcome.status; resource = $Resource; reason = $outcome.reason })
            if ($outcome.status -eq 'broken') { return 0 }
            return 4
        }
        'Release' {
            if (-not $LeaseId) { Write-Host '-LeaseId is required to release'; return 2 }
            $outcome = Exit-OmaiLease ([ordered]@{ resource = $Resource; lease_id = $LeaseId; lock_dir = $LockDir })
            Write-OmaiJson ([ordered]@{ schema_version = $script:OmaiLeaseSchema; status = $outcome.status; resource = $Resource; lease_id = $LeaseId; reason = $outcome.reason })
            if ($outcome.status -eq 'released') { return 0 }
            return 4
        }
        'Acquire' {
            if (-not $Agent) { Write-Host '-Agent is required to acquire'; return 2 }
            if ($OwnerPid -le 0) {
                # The process that does the work is the caller, not this short-lived command.
                $OwnerPid = $PID
                try { $OwnerPid = [int](Get-CimInstance -ClassName Win32_Process -Filter ('ProcessId=' + $PID)).ParentProcessId } catch { $OwnerPid = $PID }
            }
            $lease = Enter-OmaiLease -Resource $Resource -Agent $Agent -Task $Task -MaxDurationSec $MaxDurationSec -TimeoutSec $TimeoutSec -OwnerPid $OwnerPid -ExpectedVramMb $ExpectedVramMb -ExpectedRamMb $ExpectedRamMb -Command $Command -LockDir $LockDir -NoReport:$NoReport
            if ($lease.status -eq 'acquired') {
                Write-OmaiJson ([ordered]@{ schema_version = $script:OmaiLeaseSchema; status = 'acquired'; resource = $Resource; lease_id = $lease.lease_id; lock_dir = $lease.lock_dir; owner = $lease.owner })
                return 0
            }
            if ($lease.status -eq 'invalid_owner') {
                Write-OmaiJson ([ordered]@{ schema_version = 'error_envelope.v1'; error = [ordered]@{ code = 'invalid_argument'; message = $lease.message; retryable = $false; details = [ordered]@{ reason = $lease.reason } } })
                return 2
            }
            $details = [ordered]@{ reason = $lease.reason }
            if ($null -ne $lease.holder) { $details.holder = $lease.holder }
            if ($lease.status -eq 'nested') { $details.reason = 'nested'; $details.held = $env:OMAI_LEASE_HELD }
            Write-OmaiJson ([ordered]@{ schema_version = 'error_envelope.v1'; error = [ordered]@{ code = 'lease_unavailable'; message = $lease.message; retryable = [bool]$lease.retryable; details = $details } })
            return 4
        }
    }
    return 1
}

if ($MyInvocation.InvocationName -ne '.') {
    if ($SelfTest) {
        if ($Resource -or $Action) { Write-Host '-SelfTest cannot be combined with -Action or -Resource'; exit 2 }
        $outcome = @(Invoke-OmaiLeaseSelfTest -IncludeWrapper)
        exit ([int]($outcome[-1]))
    }
    exit (Invoke-OmaiLeaseCli -Action $Action -Resource $Resource -Agent $Agent -Task $Task -MaxDurationSec $MaxDurationSec -TimeoutSec $TimeoutSec -LeaseId $LeaseId -OwnerPid $OwnerPid -ExpectedVramMb $ExpectedVramMb -ExpectedRamMb $ExpectedRamMb -Command $Command -LockDir $LockDir -NoReport:$NoReport)
}
