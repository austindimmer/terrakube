param(
  [string]$RootCAPath = ".\rootCA.pem",
  [int]$HttpsPort = 8443
)

$ErrorActionPreference = "Stop"
function Log([string]$m) { Write-Host ("[{0}] {1}" -f (Get-Date).ToString("s"), $m) }
function Die([string]$m) { Write-Error $m; exit 1 }

# Admin check
$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
  Die "Please run this script as Administrator."
}

if (-not (Test-Path $RootCAPath)) { Die "rootCA not found: $RootCAPath" }

# Import CA
Log "Importing root CA into LocalMachine\Root ..."
# certutil supports PEM; enterprise switch avoids some policy prompts
& certutil -enterprise -f -addstore "Root" $RootCAPath | Out-Host

# Update hosts file
$hosts = "$env:SystemRoot\System32\drivers\etc\hosts"
$line = "127.0.0.1 terrakube.platform.local terrakube-api.platform.local terrakube-registry.platform.local terrakube-dex.platform.local"
$hostsText = Get-Content -Raw -Path $hosts
if ($hostsText -notmatch "terrakube\.platform\.local") {
  Log "Adding Terrakube entries to hosts ..."
  Add-Content -Path $hosts -Value "`r`n$line`r`n"
}
else {
  Log "Hosts entries already present; skipping."
}

# Quick test (uses Windows curl)
try {
  Log "Testing HTTPS connectivity to https://terrakube.platform.local:$HttpsPort/ ..."
  & curl.exe -vk --max-time 10 "https://terrakube.platform.local:$HttpsPort/" | Out-Host
}
catch {
  Log "curl test failed (service may still be starting or port differs)."
}

Log "Done. Open https://terrakube.platform.local:$HttpsPort/ in your browser."
