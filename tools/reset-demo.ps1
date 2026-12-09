<#
.SYNOPSIS
  Puts the local DevLink demo database back to its clean demo state. Safe to run again.

.DESCRIPTION
  1. Takes a verified backup of the current database (BACKUP WITH CHECKSUM, RESTORE VERIFYONLY,
     DBCC CHECKDB, copy outside the container, SHA-256 compared).
  2. Restores the clean demo snapshot (made once with -SaveClean), after checking its SHA-256.
     Without a snapshot it skips this step.
  3. Runs tools/seed-demo.sql, which only adds what is missing (on a clean snapshot it changes nothing).
  4. Ends every session left from before the reset (all devices sign in again).
  5. Prints the demo counts.

  Works with the Docker SQL Server used for development (container "devlink-sql", database "DevLink").
  The SA password stays inside the container; this script never reads or prints it.

.EXAMPLE
  powershell -File tools\reset-demo.ps1              # reset before or after a demo
  powershell -File tools\reset-demo.ps1 -SaveClean   # once: keep the current state as the clean snapshot
#>
param(
    [string]$Container = 'devlink-sql',
    [string]$Database = 'DevLink',
    [string]$BackupRoot = (Join-Path $HOME 'DevLink-backups'),
    [switch]$SaveClean
)

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$cleanDir = Join-Path $BackupRoot 'demo-clean'
$cleanBak = Join-Path $cleanDir 'devlink-demo-clean.bak'

# Runs a SQL file inside the container. The password stays in the container (sqlcmd reads SQLCMDPASSWORD),
# so no argument needs quoting; Windows PowerShell would strip inner quotes and add a byte-order mark to pipes.
function Invoke-SqlFile([string]$Path, [string[]]$Options) {
    $inside = '/tmp/devlink-reset.sql'
    docker cp $Path "${Container}:$inside" | Out-Null
    $out = docker exec $Container sh -c "SQLCMDPASSWORD=`$MSSQL_SA_PASSWORD /opt/mssql-tools18/bin/sqlcmd -C -S localhost -U sa -b -f 65001 $($Options -join ' ') -i $inside"
    $code = $LASTEXITCODE
    docker exec -u 0 $Container rm -f $inside | Out-Null
    if ($code -ne 0) { throw "SQL failed (exit $code): $($out -join ' ')" }
    $out
}

function Invoke-Sql([string]$Query, [switch]$Quiet) {
    $file = [System.IO.Path]::GetTempFileName()
    [System.IO.File]::WriteAllText($file, $Query, (New-Object System.Text.UTF8Encoding $false))
    try { $out = Invoke-SqlFile $file @('-h', '-1', '-W') } finally { Remove-Item $file -Force }
    if (-not $Quiet) { $out }
}

function Save-VerifiedBackup([string]$Folder, [string]$Name) {
    $inside = "/var/opt/mssql/data/$Name"
    Invoke-Sql "BACKUP DATABASE [$Database] TO DISK = N'$inside' WITH INIT, COPY_ONLY, CHECKSUM; RESTORE VERIFYONLY FROM DISK = N'$inside' WITH CHECKSUM; DBCC CHECKDB([$Database]) WITH NO_INFOMSGS;" -Quiet
    New-Item -ItemType Directory -Force $Folder | Out-Null
    $target = Join-Path $Folder $Name
    docker cp "${Container}:$inside" $target | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Could not copy the backup out of the container." }
    $inContainer = (docker exec $Container sha256sum $inside).Split(' ')[0].ToUpper()
    $outside = (Get-FileHash -Algorithm SHA256 $target).Hash
    if ($inContainer -ne $outside) { throw "Backup copy does not match (SHA-256)." }
    Set-Content -Encoding ascii -Path "$target.sha256" -Value "$outside  $Name"
    docker exec -u 0 $Container rm -f $inside | Out-Null
    return $target
}

# 1. Verified backup of the current state.
$stamp = Get-Date -Format 'yyyy-MM-dd-HHmmss'
$backup = Save-VerifiedBackup (Join-Path $BackupRoot "devlink-db-$stamp") "devlink-before-reset.bak"
Write-Host "Backup:   $backup (verified, SHA-256 OK, CHECKDB clean)"

if ($SaveClean) {
    New-Item -ItemType Directory -Force $cleanDir | Out-Null
    Copy-Item $backup $cleanBak -Force
    Copy-Item "$backup.sha256" "$cleanBak.sha256" -Force
    Write-Host "Snapshot: $cleanBak saved as the clean demo state."
}
elseif (Test-Path $cleanBak) {
    # 2. Restore the clean snapshot, after checking it is the file that was saved.
    $expected = (Get-Content "$cleanBak.sha256").Split(' ')[0]
    if ((Get-FileHash -Algorithm SHA256 $cleanBak).Hash -ne $expected) { throw "The clean snapshot's SHA-256 does not match; not restoring." }
    $inside = '/var/opt/mssql/data/devlink-demo-clean.bak'
    docker cp $cleanBak "${Container}:$inside" | Out-Null
    docker exec -u 0 $Container chown mssql $inside 2>$null | Out-Null
    Invoke-Sql "ALTER DATABASE [$Database] SET SINGLE_USER WITH ROLLBACK IMMEDIATE; RESTORE DATABASE [$Database] FROM DISK = N'$inside' WITH REPLACE, CHECKSUM; ALTER DATABASE [$Database] SET MULTI_USER; DBCC CHECKDB([$Database]) WITH NO_INFOMSGS;" -Quiet
    docker exec -u 0 $Container rm -f $inside | Out-Null
    Write-Host "Restored: clean demo snapshot (CHECKDB clean)"
}
else {
    Write-Host "No clean snapshot yet ($cleanBak); run once with -SaveClean. Continuing with the seed only."
}

# 3. Seed: adds only what is missing.
$null = Invoke-SqlFile (Join-Path $repo 'tools\seed-demo.sql') @('-d', $Database)
Write-Host "Seed:     tools/seed-demo.sql applied"

# 4. End every sign-in left over from before the reset, so the health card starts from zero
#    and an old browser tab is sent back to sign-in instead of acting on reset data.
$ended = Invoke-Sql @"
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON; -- the session tables have filtered indexes
DECLARE @now datetime2 = SYSUTCDATETIME();
UPDATE [$Database].dbo.RefreshTokens SET Status = 'Revoked', RevokedAt = @now WHERE Status = 'Active';
UPDATE [$Database].dbo.AuthSessions SET Status = 'Revoked', RevokedAt = @now, RevokeReason = 'demo_reset' WHERE Status = 'Active';
SELECT @@ROWCOUNT;
"@
Write-Host "Sessions: $(($ended | Select-Object -Last 1).Trim()) old sign-ins ended"

# 5. Counts.
Write-Host ""
Write-Host "Demo data now:"
Invoke-Sql @"
SET NOCOUNT ON;
SELECT 'Customers', COUNT(*) FROM [$Database].dbo.Users WHERE UserType = 'Customer'
UNION ALL SELECT 'Programmers', COUNT(*) FROM [$Database].dbo.Users WHERE UserType = 'Programmer'
UNION ALL SELECT 'Projects (posts)', COUNT(*) FROM [$Database].dbo.Posts WHERE IsDeleted = 0
UNION ALL SELECT 'Web projects', COUNT(*) FROM [$Database].dbo.Posts WHERE IsDeleted = 0 AND Domain = 'Web'
UNION ALL SELECT 'Mobile projects', COUNT(*) FROM [$Database].dbo.Posts WHERE IsDeleted = 0 AND Domain = 'Mobile'
UNION ALL SELECT 'Embedded projects', COUNT(*) FROM [$Database].dbo.Posts WHERE IsDeleted = 0 AND Domain = 'Embedded'
UNION ALL SELECT 'Applications', COUNT(*) FROM [$Database].dbo.PostApplications
UNION ALL SELECT 'Engagements active', COUNT(*) FROM [$Database].dbo.Engagements WHERE Status = 'Active'
UNION ALL SELECT 'Engagements delivered', COUNT(*) FROM [$Database].dbo.Engagements WHERE Status = 'Delivered'
UNION ALL SELECT 'Engagements completed', COUNT(*) FROM [$Database].dbo.Engagements WHERE Status = 'Completed'
UNION ALL SELECT 'Engagements needing help', COUNT(*) FROM [$Database].dbo.Engagements WHERE Status IN ('Active','Delivered') AND (RevisionsUsed >= 2 OR CancellationRequestedBy IS NOT NULL)
UNION ALL SELECT 'Reviews', COUNT(*) FROM [$Database].dbo.EngagementReviews
UNION ALL SELECT 'Messages', COUNT(*) FROM [$Database].dbo.EngagementMessages
UNION ALL SELECT 'Scope changes', COUNT(*) FROM [$Database].dbo.EngagementChangeRequests;
"@ | ForEach-Object { $p = $_ -split '\s{1,}(?=\d+$)'; if ($p.Count -eq 2) { '  {0,-26} {1}' -f $p[0], $p[1] } }
