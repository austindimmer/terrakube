$ErrorActionPreference = "Stop"
function Log([string]$m) { Write-Host ("[{0}] {1}" -f (Get-Date).ToString("s"), $m) }
function Die([string]$m) { Write-Error $m; exit 1 }

# Admin check
$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Die "Please run this script as Administrator."
}

$hosts = "$env:SystemRoot\System32\drivers\etc\hosts"
if (-not (Test-Path $hosts)) { Die "hosts file not found: $hosts" }

$bk = "$hosts.backup.$(Get-Date -Format 'yyyyMMddHHmmss')"
Copy-Item -Path $hosts -Destination $bk -Force
Log "Backed up hosts to $bk"

$content = Get-Content -Raw -Path $hosts -Encoding ASCII
# Remove any line containing the target hostnames (regardless of IP)
$pattern = '(?im)^\s*\S+\s+.*\b(terrakube(?:-api|-registry|-dex)?\.platform\.local)\b.*$'
$filtered = ($content -replace $pattern, '').TrimEnd()

$line = "127.0.0.1 terrakube.platform.local terrakube-api.platform.local terrakube-registry.platform.local terrakube-dex.platform.local"
$filtered = $filtered + "`r`n" + $line + "`r`n"

Set-Content -Path $hosts -Value $filtered -Encoding ASCII
Log "Wrote corrected mapping:"
Log "  $line"

# Optional: flush resolver cache
try { ipconfig /flushdns | Out-Host } catch { }

# Quick resolution check
try {
    Log "Testing name resolution with ping (should resolve to 127.0.0.1)..."
    ping -n 1 terrakube.platform.local | Out-Host
}
catch {
    Log "Ping test failed (ICMP blocked or other issue)."
}

Log "Done. Ensure Traefik is published to host 8443, then browse https://terrakube.platform.local:8443"
