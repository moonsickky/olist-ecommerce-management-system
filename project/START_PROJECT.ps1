param(
    [switch]$NoBrowser
)

$ErrorActionPreference = 'Stop'

$projectRoot = $PSScriptRoot
$codexRoot = Split-Path -Parent $projectRoot
$mysqlRoot = Join-Path $codexRoot 'olist-mysql-local'
$mysqlConfig = Join-Path $mysqlRoot 'my.ini'
$credentialFile = Join-Path $mysqlRoot 'LOCAL_CREDENTIALS.txt'
$mysqlExe = 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysqld.exe'

function Test-LocalPort {
    param([int]$Port)
    return [bool](Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue)
}

function Wait-LocalPort {
    param(
        [int]$Port,
        [int]$TimeoutSeconds = 30
    )

    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    while ((Get-Date) -lt $deadline) {
        if (Test-LocalPort -Port $Port) {
            return
        }
        Start-Sleep -Milliseconds 500
    }
    throw "Port $Port did not start listening within $TimeoutSeconds seconds."
}

if (-not (Test-Path -LiteralPath $mysqlExe)) {
    throw "MySQL executable not found: $mysqlExe"
}
if (-not (Test-Path -LiteralPath $mysqlConfig)) {
    throw "MySQL configuration not found: $mysqlConfig"
}
if (-not (Test-Path -LiteralPath $credentialFile)) {
    throw "Local credential file not found: $credentialFile"
}

$credentialText = Get-Content -Raw -LiteralPath $credentialFile
$passwordMatch = [regex]::Match(
    $credentialText,
    '(?im)password\s*[:=]\s*(\S+)'
)
if (-not $passwordMatch.Success) {
    throw 'Could not read the local database password from LOCAL_CREDENTIALS.txt.'
}

$env:OLIST_DB_HOST = '127.0.0.1'
$env:OLIST_DB_PORT = '3308'
$env:OLIST_DB_USER = 'olist_app'
$env:OLIST_DB_PASSWORD = $passwordMatch.Groups[1].Value
$env:OLIST_DB_NAME = 'olist_db'

if (-not (Test-LocalPort -Port 3308)) {
    Start-Process `
        -FilePath $mysqlExe `
        -ArgumentList "--defaults-file=$mysqlConfig", '--console' `
        -WorkingDirectory $mysqlRoot `
        -WindowStyle Hidden
    Wait-LocalPort -Port 3308
}

if (-not (Test-LocalPort -Port 8000)) {
    $pythonExe = (Get-Command python -ErrorAction Stop).Source
    Start-Process `
        -FilePath $pythonExe `
        -ArgumentList '-m', 'uvicorn', 'database.app:app', '--host', '127.0.0.1', '--port', '8000' `
        -WorkingDirectory $projectRoot `
        -WindowStyle Hidden
    Wait-LocalPort -Port 8000
}

if (-not (Test-LocalPort -Port 5173)) {
    $pnpmExe = (Get-Command pnpm.cmd -ErrorAction Stop).Source
    Start-Process `
        -FilePath $pnpmExe `
        -ArgumentList 'dev', '--host', '127.0.0.1', '--port', '5173' `
        -WorkingDirectory (Join-Path $projectRoot 'frontend') `
        -WindowStyle Hidden
    Wait-LocalPort -Port 5173
}

Write-Host 'Olist is running:'
Write-Host '  Frontend: http://127.0.0.1:5173/'
Write-Host '  API docs: http://127.0.0.1:8000/docs'

if (-not $NoBrowser) {
    Start-Process 'http://127.0.0.1:5173/'
}
