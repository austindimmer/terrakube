#Requires -RunAsAdministrator

<#
.SYNOPSIS
    Verify mkcert certificate installation and troubleshoot certificate issues.
#>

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

Log "Terrakube Certificate Verification"
Log "=================================="
Log ""

# Check LocalMachine\Root store
Log "Checking LocalMachine\Root certificate store..."
$rootCerts = Get-ChildItem -Path Cert:\LocalMachine\Root | Where-Object { 
    $_.Subject -match "mkcert" -or $_.Issuer -match "mkcert"
}

if ($rootCerts) {
    Log "✓ Found mkcert certificate(s) in LocalMachine\Root:"
    foreach ($cert in $rootCerts) {
        Log "  Subject: $($cert.Subject)"
        Log "  Issuer: $($cert.Issuer)"
        Log "  Thumbprint: $($cert.Thumbprint)"
        Log "  Valid: $($cert.NotBefore) to $($cert.NotAfter)"
        Log ""
    }
} else {
    LogError "✗ No mkcert certificates found in LocalMachine\Root store!"
    Log ""
    Log "Run: .\install-cert-windows.ps1"
    exit 1
}

# Check CurrentUser\Root store (sometimes browsers check here too)
Log "Checking CurrentUser\Root certificate store..."
$userRootCerts = Get-ChildItem -Path Cert:\CurrentUser\Root -ErrorAction SilentlyContinue | Where-Object { 
    $_.Subject -match "mkcert" -or $_.Issuer -match "mkcert"
}

if ($userRootCerts) {
    Log "✓ Found mkcert certificate(s) in CurrentUser\Root"
} else {
    LogWarn "! No mkcert certificates in CurrentUser\Root (this may be needed for some browsers)"
    Log ""
    Log "To install in CurrentUser store:"
    Log "  1. Open certmgr.msc"
    Log "  2. Expand Trusted Root Certification Authorities > Certificates"
    Log "  3. Right-click > All Tasks > Import"
    Log "  4. Import rootCA.pem to CurrentUser\Root"
    Log ""
}

# Test name resolution
Log "Testing DNS resolution..."
try {
    $resolved = [System.Net.Dns]::GetHostAddresses("terrakube.platform.local")
    if ($resolved[0].ToString() -eq "127.0.0.1") {
        Log "✓ terrakube.platform.local resolves to 127.0.0.1"
    } else {
        LogWarn "! terrakube.platform.local resolves to $($resolved[0]) (expected 127.0.0.1)"
        Log "Run: .\repair-hosts-windows.ps1"
    }
} catch {
    LogError "✗ DNS resolution failed for terrakube.platform.local"
    Log "Run: .\repair-hosts-windows.ps1"
}

# Test HTTPS connection
Log ""
Log "Testing HTTPS connection..."
try {
    $response = Invoke-WebRequest -Uri "https://terrakube.platform.local:8443/" -UseBasicParsing -TimeoutSec 5 -ErrorAction Stop
    Log "✓ HTTPS connection successful (Status: $($response.StatusCode))"
} catch {
    if ($_.Exception.Message -match "certificate") {
        LogError "✗ Certificate validation failed!"
        Log ""
        Log "SOLUTION: Install certificate in BOTH LocalMachine AND CurrentUser stores"
        Log ""
        Log "Quick fix - run in PowerShell as Administrator:"
        Log "  certutil -addstore -user Root rootCA.pem"
        Log ""
    } else {
        LogWarn "! Connection issue: $($_.Exception.Message)"
    }
}

Log ""
Log "Certificate Check Complete"
Log ""
Log "If browser still shows certificate error:"
Log "1. Install cert in CurrentUser store: certutil -addstore -user Root rootCA.pem"
Log "2. Close ALL browser windows completely"
Log "3. Clear browser cache: Ctrl+Shift+Delete > All time > Cookies and cache"
Log "4. Restart browser"
Log "5. For Chrome: Visit chrome://restart"
Log "6. For Edge: Visit edge://restart"
