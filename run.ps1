# Run Personal Finance Tracker (Windows)
$ProjectRoot = $PSScriptRoot
$BackendDir = Join-Path $ProjectRoot "back-end"
$FrontendDir = Join-Path $ProjectRoot "front-end"

$psql = @(
    "C:\Program Files\PostgreSQL\17\bin\psql.exe",
    "C:\Program Files\PostgreSQL\16\bin\psql.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1

$dbPassword = $env:DB_PASSWORD
if (-not $dbPassword) {
    $localProps = Join-Path $BackendDir "src\main\resources\application-local.properties"
    if (Test-Path $localProps) {
        $match = Select-String -Path $localProps -Pattern '^\s*spring\.datasource\.password\s*=\s*(.+)\s*$'
        if ($match) { $dbPassword = $match.Matches[0].Groups[1].Value.Trim() }
    }
}
if (-not $dbPassword) {
    $dbPassword = Read-Host "Enter PostgreSQL password for user 'postgres'"
}
$env:DB_PASSWORD = $dbPassword
$env:PGPASSWORD = $dbPassword

if ($psql) {
    $dbExists = & $psql -U postgres -h localhost -tAc "SELECT 1 FROM pg_database WHERE datname = 'expenses'" 2>$null
    if ($dbExists -notmatch "1") {
        Write-Host "Creating database 'expenses'..."
        & $psql -U postgres -h localhost -c "CREATE DATABASE expenses;"
    }
}

Write-Host "Starting backend on http://localhost:8081 ..."
Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd '$BackendDir'; `$env:DB_PASSWORD='$dbPassword'; .\mvnw.cmd spring-boot:run"

Write-Host "Starting frontend on http://localhost:5173 ..."
Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd '$FrontendDir'; npm run dev"

Write-Host "Done. Open http://localhost:5173 in your browser."
