#Requires -RunAsAdministrator

<#
.SYNOPSIS
    Setup Terrakube SSL certificate and verify connectivity on Windows host.

.DESCRIPTION
    This script installs the Terrakube root CA certificate and tests HTTPS connectivity.

.PARAMETER RootCAPath
    Path to the rootCA.pem file (default: .\rootCA.pem)

.PARAMETER HttpsPort
    HTTPS port to test (default: 8443)

.EXAMPLE
    .\setup-terrakube-host-windows.ps1 -RootCAPath .\rootCA.pem -HttpsPort 8443
#>

param(
    [string]$RootCAPath = ".\rootCA.pem",
    [int]$HttpsPort = 8443
)

$ErrorActionPreference = "Stop"

function Log([string]$m) { 
    Write-Host ("[{0}] {1}" -f (Get-Date).ToString("s"), $m) -ForegroundColor Green
}

function LogWarn([string]$m) { 
    Write-Host ("[{0}] WARN: {1}" -f (Get-Date).ToString("s"), $m) -ForegroundColor Yellow
}

function LogError([string]$m) { 
    Write-Host ("[{0}] ERROR: {1}" -f (Get-Date).ToString("s"), $m) -ForegroundColor Red
}

function Die([string]$m) { 
    LogError $m
    exit 1 
}

# Admin check
$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Die "Please run this script as Administrator."
}

Log "Terrakube Windows Host Setup"
Log "============================="

# Check if certificate file exists
if (-not (Test-Path $RootCAPath)) {
    Die "Certificate file not found: $RootCAPath"
}

Log "Found certificate: $RootCAPath"

# Import the certificate
try {
    Log "Installing certificate to Trusted Root Certification Authorities..."
    
    # Import to Local Machine Root store
    $cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2
    $cert.Import((Resolve-Path $RootCAPath).Path)
    
    $store = New-Object System.Security.Cryptography.X509Certificates.X509Store(
        [System.Security.Cryptography.X509Certificates.StoreName]::Root,
        [System.Security.Cryptography.X509Certificates.StoreLocation]::LocalMachine
    )
    
    $store.Open([System.Security.Cryptography.X509Certificates.OpenFlags]::ReadWrite)
    
    # Check if already installed
    $existingCert = $store.Certificates | Where-Object { $_.Thumbprint -eq $cert.Thumbprint }
    if ($existingCert) {
        Log "Certificate already installed (Thumbprint: $($cert.Thumbprint))"
    }
    else {
        $store.Add($cert)
        Log "Certificate installed successfully (Thumbprint: $($cert.Thumbprint))"
    }
    
    $store.Close()
    
    Log "Certificate Subject: $($cert.Subject)"
    Log "Certificate Issuer: $($cert.Issuer)"
    Log "Valid From: $($cert.NotBefore)"
    Log "Valid Until: $($cert.NotAfter)"
    
}
catch {
    LogError "Failed to install certificate: $_"
    
    # Fallback to certutil
    Log "Trying alternative method with certutil..."
    try {
        $result = certutil -enterprise -f -addstore "Root" $RootCAPath 2>&1
        if ($LASTEXITCODE -eq 0) {
            Log "Certificate installed via certutil"
        }
        else {
            Die "certutil failed: $result"
        }
    }
    catch {
        Die "Both methods failed to install certificate"
    }
}

# Verify certificate is installed
Log "Verifying certificate installation..."
try {
    $installed = Get-ChildItem -Path Cert:\LocalMachine\Root | Where-Object { 
        $_.Subject -match "mkcert" -or $_.Issuer -match "mkcert"
    }
    
    if ($installed) {
        Log "Certificate verified in Trusted Root store"
        foreach ($c in $installed) {
            Log "  - Subject: $($c.Subject)"
            Log "    Thumbprint: $($c.Thumbprint)"
        }
    }
    else {
        LogWarn "Could not verify mkcert certificate in store"
    }
}
catch {
    LogWarn "Could not verify certificate: $_"
}

# Test network connectivity
Log ""
Log "Testing connectivity..."
Log "======================"

$testUrl = "https://terrakube.platform.local:$HttpsPort/"

# Check name resolution
Log "Testing name resolution..."
try {
    $resolved = [System.Net.Dns]::GetHostAddresses("terrakube.platform.local")
    if ($resolved) {
        Log "terrakube.platform.local resolves to: $($resolved -join ', ')"
        if ($resolved[0].ToString() -eq "127.0.0.1") {
            Log "✓ Correctly resolves to 127.0.0.1"
        }
        else {
            LogWarn "Resolves to $($resolved[0]) instead of 127.0.0.1 - check hosts file"
        }
    }
}
catch {
    LogError "Name resolution failed: $_"
    LogWarn "Make sure you ran repair-hosts-windows.ps1 first"
}

# Test HTTPS connection
Log "Testing HTTPS connection to $testUrl..."
try {
    $response = Invoke-WebRequest -Uri $testUrl -UseBasicParsing -TimeoutSec 10
    Log "✓ Connection successful!"
    Log "  Status Code: $($response.StatusCode)"
    Log "  Content Length: $($response.Content.Length) bytes"
    
    if ($response.Content -match "Terrakube") {
        Log "✓ Terrakube UI is responding"
    }
}
catch {
    LogWarn "HTTPS connection test failed: $($_.Exception.Message)"
    
    if ($_.Exception.Message -match "unable to connect") {
        LogWarn "Check that Traefik ports are published on the Docker host"
        Log "Run this in the devcontainer:"
        Log "  cd /workspaces/effektivai/src/terrakube/docker-compose"
        Log "  ./quick-diagnose.sh"
    }
    elseif ($_.Exception.Message -match "certificate") {
        LogWarn "Certificate issue - browser may still show warnings"
    }
}

# Test with curl if available
if (Get-Command curl.exe -ErrorAction SilentlyContinue) {
    Log ""
    Log "Testing with curl..."
    try {
        $curlOutput = curl.exe -k -s -o nul -w "HTTP Status: %{http_code}\nTime: %{time_total}s\n" $testUrl 2>&1
        Log $curlOutput
    }
    catch {
        LogWarn "curl test failed: $_"
    }
}

Log ""
Log "Setup complete!"
Log "==============="
Log ""
Log "Next steps:"
Log "1. Open your browser to: $testUrl"
Log "2. You should see the Terrakube login page"
Log "3. Default credentials:"
Log "   Username: admin@example.com"
Log "   Password: admin"
Log ""
Log "If you see certificate warnings:"
Log "- Try restarting your browser"
Log "- Check certificate is in Trusted Root: certutil -store Root | findstr mkcert"
Log ""

# Offer to open browser
$openBrowser = Read-Host "Open browser to Terrakube now? (y/n)"
if ($openBrowser -eq 'y' -or $openBrowser -eq 'Y') {
    Start-Process $testUrl
}
