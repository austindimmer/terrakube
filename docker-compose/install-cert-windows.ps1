#Requires -RunAsAdministrator

<#
.SYNOPSIS
    Install Terrakube mkcert root certificate on Windows host.

.DESCRIPTION
    This script copies the rootCA.pem from WSL and installs it to Windows Trusted Root store.

.EXAMPLE
    # Run as Administrator in PowerShell
    .\install-cert-windows.ps1
#>

param(
    [string]$WSLDistro = "Ubuntu"
)

$ErrorActionPreference = "Stop"

function Log([string]$m) { 
    Write-Host ("[{0}] {1}" -f (Get-Date).ToString("s"), $m) -ForegroundColor Green
}

function Die([string]$m) { 
    Write-Host ("[{0}] ERROR: {1}" -f (Get-Date).ToString("s"), $m) -ForegroundColor Red
    exit 1 
}

Log "Terrakube Certificate Installation"
Log "=================================="

# Try to find the certificate in WSL
$wslPath = "/workspaces/effektivai/src/terrakube/docker-compose/ssl/rootCA.pem"
$tempCert = "$env:TEMP\terrakube-rootCA.pem"

Log "Copying certificate from WSL to Windows..."
try {
    # Try to copy from WSL using wsl.exe
    $cmd = "wsl.exe -d $WSLDistro -- cat $wslPath"
    $certContent = Invoke-Expression $cmd
    
    if (-not $certContent) {
        Die "Failed to read certificate from WSL path: $wslPath"
    }
    
    $certContent | Out-File -FilePath $tempCert -Encoding ASCII -NoNewline
    Log "Certificate copied to: $tempCert"
}
catch {
    Die "Failed to copy certificate from WSL: $_`n`nMake sure Docker Desktop is running and WSL is accessible."
}

# Verify the file looks like a PEM certificate
$content = Get-Content $tempCert -Raw
if ($content -notmatch "BEGIN CERTIFICATE") {
    Die "File does not appear to be a valid PEM certificate"
}

Log "Installing certificate..."
try {
    # Import using certutil (most reliable method)
    $result = certutil -addstore -f "Root" $tempCert 2>&1
    
    if ($LASTEXITCODE -eq 0) {
        Log "✓ Certificate installed successfully to Trusted Root Certification Authorities"
    }
    else {
        Die "certutil failed: $result"
    }
}
catch {
    Die "Failed to install certificate: $_"
}

# Verify installation
Log "Verifying installation..."
$installed = Get-ChildItem -Path Cert:\LocalMachine\Root | Where-Object { 
    $_.Subject -match "mkcert" -or $_.Issuer -match "mkcert"
}

if ($installed) {
    Log "✓ Certificate verified in Trusted Root store:"
    foreach ($c in $installed) {
        Log "  Subject: $($c.Subject)"
        Log "  Thumbprint: $($c.Thumbprint)"
        Log "  Valid Until: $($c.NotAfter)"
    }
}
else {
    Die "Could not verify certificate installation"
}

# Clean up
Remove-Item -Path $tempCert -Force -ErrorAction SilentlyContinue