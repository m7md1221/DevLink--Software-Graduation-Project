<#
.SYNOPSIS
  Starts everything the DevLink demo needs: database, email inbox, API and web app, each in its own window.

.DESCRIPTION
  1. devlink-sql    the existing SQL Server container (port 1433)
  2. devlink-mail   Mailpit, a local inbox: SMTP on 1025, web page on http://localhost:8025
                    (created on first use; no real email leaves this computer)
  3. the API        http://localhost:5133
  4. the web app    the release build in frontend/build/web on http://localhost:5200
  A part that already runs is left alone, so running this again only starts what is missing.
  Close a window to stop the API or the web app. Closing a container's window leaves the container running.

.EXAMPLE
  powershell -File tools\start-demo.ps1
  powershell -File tools\start-demo.ps1 -NoBrowser
#>
param([switch]$NoBrowser)

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$mailImage = 'axllent/mailpit:v1.35.1'

function Test-Port([int]$Port) {
    $client = New-Object System.Net.Sockets.TcpClient
    try { $client.Connect('127.0.0.1', $Port); $true } catch { $false } finally { $client.Dispose() }
}

# "localhost" may answer on IPv6 only, so web addresses are checked by name.
function Test-Url([string]$Url) {
    try { (Invoke-WebRequest $Url -UseBasicParsing -TimeoutSec 5).StatusCode -eq 200 } catch { $false }
}

function Wait-For([string]$Name, [scriptblock]$Ready, [int]$Seconds) {
    $end = (Get-Date).AddSeconds($Seconds)
    while (-not (& $Ready)) {
        if ((Get-Date) -gt $end) { throw "$Name did not start within $Seconds seconds. See its window." }
        Start-Sleep -Milliseconds 700
    }
    Write-Host "$Name is ready."
}

function Open-Window([string]$Title, [string]$Folder, [string]$Command) {
    $script = "`$Host.UI.RawUI.WindowTitle = '$Title'; $Command"
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($script))
    Start-Process powershell -WorkingDirectory $Folder -WindowStyle Minimized -ArgumentList '-NoProfile', '-NoExit', '-EncodedCommand', $encoded
}

# Windows PowerShell turns a native program's error output into errors, so only exit codes are read here.
function Invoke-Docker([string[]]$Arguments) {
    $previous = $ErrorActionPreference
    $ErrorActionPreference = 'SilentlyContinue'
    try { & docker @Arguments 2>$null } finally { $ErrorActionPreference = $previous }
}

if (-not (Test-Path (Join-Path $repo 'frontend\build\web\index.html'))) {
    throw 'There is no web build yet. In frontend, run: flutter build web --release --no-web-resources-cdn'
}

Invoke-Docker @('info', '--format', '{{.ServerVersion}}') | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Host 'Starting Docker Desktop...'
    Start-Process (Join-Path $env:ProgramFiles 'Docker\Docker\Docker Desktop.exe') -WindowStyle Minimized
    Wait-For 'Docker' { Invoke-Docker @('info', '--format', '{{.ServerVersion}}') | Out-Null; $LASTEXITCODE -eq 0 } 150
}

$containers = @(Invoke-Docker @('ps', '-a', '--format', '{{.Names}}'))
$running = @(Invoke-Docker @('ps', '--format', '{{.Names}}'))

if ($containers -notcontains 'devlink-sql') { throw 'The devlink-sql container does not exist. See README.md.' }
if ($running -notcontains 'devlink-sql') {
    Open-Window 'DevLink database' $repo 'docker start devlink-sql; docker logs -f --tail 5 devlink-sql'
}

if ($containers -notcontains 'devlink-mail') {
    # Published on this computer only. Messages are kept in memory and go away with the container.
    Open-Window 'DevLink email inbox' $repo "docker run -d --name devlink-mail --restart unless-stopped --memory 64m -p 127.0.0.1:1025:1025 -p 127.0.0.1:8025:8025 -e MP_MAX_MESSAGES=200 $mailImage; docker logs -f devlink-mail"
}
elseif ($running -notcontains 'devlink-mail') {
    Open-Window 'DevLink email inbox' $repo 'docker start devlink-mail; docker logs -f --tail 5 devlink-mail'
}

Wait-For 'Database (1433)' { Test-Port 1433 } 90
Wait-For 'Email inbox (8025)' { Test-Url 'http://127.0.0.1:8025/' } 120

if (-not (Test-Url 'http://localhost:5133/swagger/index.html')) {
    Open-Window 'DevLink API' (Join-Path $repo 'backend') 'dotnet run --launch-profile http'
}
if (-not (Test-Url 'http://localhost:5200/')) {
    Open-Window 'DevLink web app' $repo 'node tools\serve-web.mjs frontend\build\web 5200'
}
Wait-For 'API (5133)' { Test-Url 'http://localhost:5133/swagger/index.html' } 180
Wait-For 'Web app (5200)' { Test-Url 'http://localhost:5200/' } 30

Write-Host ''
Write-Host 'App:     http://localhost:5200'
Write-Host 'Admin:   http://localhost:5200/#/admin'
Write-Host 'Emails:  http://localhost:8025'
if (-not $NoBrowser) { Start-Process 'http://localhost:5200' }
