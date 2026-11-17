$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$port = 8000
$serverScript = Join-Path $projectRoot 'serve_dashboard.py'

Write-Host "Starting the dashboard from: $projectRoot"
Write-Host "The public URL will remain active while this window is open."
Write-Host "Only the dashboard, course PDFs, and assignment files are shared."

$server = Start-Process -FilePath 'python' `
  -ArgumentList @($serverScript, $port) `
  -WorkingDirectory $projectRoot `
  -PassThru `
  -WindowStyle Hidden

try {
  Start-Sleep -Seconds 1
  try {
    Invoke-WebRequest -Uri "http://localhost:$port/dashboard.html" -UseBasicParsing -TimeoutSec 4 | Out-Null
  } catch {
    throw "The dashboard server did not start on port $port. Check whether another app is already using that port."
  }
  Write-Host "Local server running on http://localhost:$port/dashboard.html"
  Write-Host "Opening a temporary public tunnel..."
  npx --yes localtunnel --port $port
}
finally {
  if ($server -and -not $server.HasExited) {
    Stop-Process -Id $server.Id -Force
  }
}
