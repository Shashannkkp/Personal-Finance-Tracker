# Personal Finance Tracker - Windows setup script
# Run from project root: .\setup.ps1

$ErrorActionPreference = "Stop"
$ProjectRoot = $PSScriptRoot
$BackendDir = Join-Path $ProjectRoot "back-end"
$FrontendDir = Join-Path $ProjectRoot "front-end"

Write-Host "=== Personal Finance Tracker Setup ===" -ForegroundColor Cyan

# 1. Check prerequisites
Write-Host "`nChecking prerequisites..." -ForegroundColor Yellow
$javaOk = $false
try { java -version 2>&1 | Out-Null; $javaOk = $true } catch {}
if (-not $javaOk) { Write-Error "Java is not installed. Install JDK 17 from https://adoptium.net/" }

$nodeOk = $false
try { node -v | Out-Null; $nodeOk = $true } catch {}
if (-not $nodeOk) { Write-Error "Node.js is not installed. Install from https://nodejs.org/" }

Write-Host "  Java: OK" -ForegroundColor Green
Write-Host "  Node.js: OK" -ForegroundColor Green

# 2. Find PostgreSQL psql
$psqlPaths = @(
    "C:\Program Files\PostgreSQL\17\bin\psql.exe",
    "C:\Program Files\PostgreSQL\16\bin\psql.exe",
    "C:\Program Files\PostgreSQL\15\bin\psql.exe"
)
$psql = $psqlPaths | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $psql) {
    Write-Host "`nPostgreSQL not found. Install with:" -ForegroundColor Red
    Write-Host "  winget install PostgreSQL.PostgreSQL.17" -ForegroundColor White
    Write-Host "Remember the password you set for the 'postgres' user during install." -ForegroundColor Yellow
    exit 1
}
Write-Host "  PostgreSQL: OK ($psql)" -ForegroundColor Green

# 3. Database password (must match application.properties)
$dbPassword = $env:PFT_DB_PASSWORD
if (-not $dbPassword) {
    $dbPassword = Read-Host "Enter PostgreSQL 'postgres' user password (same as in application.properties)"
}
$env:PGPASSWORD = $dbPassword

# 4. Create database
Write-Host "`nCreating database 'expenses'..." -ForegroundColor Yellow
$createDb = "SELECT 1 FROM pg_database WHERE datname = 'expenses'"
$dbExists = & $psql -U postgres -h localhost -tAc $createDb 2>$null
if ($dbExists -match "1") {
    Write-Host "  Database 'expenses' already exists." -ForegroundColor Green
} else {
    & $psql -U postgres -h localhost -c "CREATE DATABASE expenses;" 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "  Database 'expenses' created." -ForegroundColor Green
    } else {
        Write-Error "Failed to create database. Check PostgreSQL is running and password is correct."
    }
}

# 5. Install frontend dependencies
Write-Host "`nInstalling frontend dependencies..." -ForegroundColor Yellow
Push-Location $FrontendDir
npm install
Pop-Location
Write-Host "  Frontend dependencies installed." -ForegroundColor Green

# 6. Download backend dependencies
Write-Host "`nDownloading backend dependencies (first run may take a few minutes)..." -ForegroundColor Yellow
Push-Location $BackendDir
.\mvnw.cmd dependency:go-offline -q
Pop-Location
Write-Host "  Backend dependencies ready." -ForegroundColor Green

Write-Host "`n=== Setup complete ===" -ForegroundColor Cyan
Write-Host "Start the app in two terminals:" -ForegroundColor White
Write-Host "  Terminal 1 (backend):  cd back-end; .\mvnw.cmd spring-boot:run" -ForegroundColor Gray
Write-Host "  Terminal 2 (frontend): cd front-end; npm run dev" -ForegroundColor Gray
Write-Host "Then open http://localhost:5173" -ForegroundColor White
