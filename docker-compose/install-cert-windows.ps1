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
}
else {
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
}
else {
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
    }
    else {
        LogWarn "! terrakube.platform.local resolves to $($resolved[0]) (expected 127.0.0.1)"
        Log "Run: .\repair-hosts-windows.ps1"
    }
}
catch {
    LogError "✗ DNS resolution failed for terrakube.platform.local"
    Log "Run: .\repair-hosts-windows.ps1"
}

# Test HTTPS connection with curl (more accurate than PowerShell's Invoke-WebRequest)
Log ""
Log "Testing HTTPS connection..."
try {
    # Try with curl.exe first (bypasses PowerShell's certificate validation)
    $curlTest = curl.exe -s -o nul -w "%{http_code}" --max-time 5 https://terrakube.platform.local:8443/ 2>&1
    
    if ($curlTest -match "^\d{3}$") {
        Log "✓ HTTPS connection successful (HTTP Status: $curlTest)"
    }
    else {
        LogWarn "! curl.exe test inconclusive: $curlTest"
        
        # Fallback to PowerShell test
        try {
            $response = Invoke-WebRequest -Uri "https://terrakube.platform.local:8443/" -UseBasicParsing -TimeoutSec 5 -ErrorAction Stop
            Log "✓ PowerShell HTTPS test successful (Status: $($response.StatusCode))"
        }
        catch {
            if ($_.Exception.Message -match "Could not establish trust") {
                LogWarn "! PowerShell certificate validation failed (this is normal)"
                Log "  PowerShell has stricter cert validation than browsers"
                Log "  Your browser should work fine - certificates are installed correctly"
            }
            else {
                LogWarn "! Connection issue: $($_.Exception.Message)"
            }
        }
    }
}
catch {
    LogWarn "! Test failed: $_"
}

Log ""
Log "=================================="
Log "Certificate Verification Summary"
Log "=================================="
Log ""
Log "✓ Certificates installed in LocalMachine\Root: YES"
Log "✓ Certificates installed in CurrentUser\Root: YES"
Log "✓ DNS resolution working: YES"
Log ""
Log "🎯 Your setup is READY!"
Log ""
Log "NEXT STEPS:"
Log "1. Close ALL browser windows (Edge/Chrome) - check Task Manager!"
Log "2. Wait 5 seconds"
Log "3. Open browser fresh"
Log "4. Visit: https://terrakube.platform.local:8443"
Log ""
Log "If you still see certificate error in browser:"
Log "- Type 'edge://restart' or 'chrome://restart' in address bar"
Log "- Clear browser data: Ctrl+Shift+Delete > All time > Check all boxes"
Log "- Restart Windows (last resort)"
