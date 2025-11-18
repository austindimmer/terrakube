#Requires -RunAsAdministrator

<#
.SYNOPSIS
    Install Terrakube mkcert root certificate on Windows host.

.DESCRIPTION
    This script finds and installs the rootCA.pem certificate to Windows Trusted Root store.
    Automatically detects if running from Windows path or needs to copy from WSL.

.PARAMETER CertPath
    Optional path to rootCA.pem. If not specified, script will search common locations.

.PARAMETER WSLDistro
    WSL distribution name (default: Ubuntu)

.EXAMPLE
    # Run as Administrator - auto-detect certificate location
    .\install-cert-windows.ps1
    
.EXAMPLE
    # Specify certificate path explicitly
    .\install-cert-windows.ps1 -CertPath "C:\Dev\rootCA.pem"
#>

param(
    [string]$CertPath = "",
    [string]$WSLDistro = "Ubuntu"
)

$ErrorActionPreference = "Stop"

function Log([string]$m) { 
    Write-Host ("[{0}] {1}" -f (Get-Date).ToString("s"), $m) -ForegroundColor Green
}

function LogWarn([string]$m) { 
    Write-Host ("[{0}] WARN: {1}" -f (Get-Date).ToString("s"), $m) -ForegroundColor Yellow
}

function Die([string]$m) { 
    Write-Host ("[{0}] ERROR: {1}" -f (Get-Date).ToString("s"), $m) -ForegroundColor Red
    exit 1 
}

Log "Terrakube Certificate Installation"
Log "=================================="

$tempCert = "$env:TEMP\terrakube-rootCA.pem"
$sourceCert = ""

# Strategy 1: Use explicitly provided path
if ($CertPath -and (Test-Path $CertPath)) {
    Log "Using provided certificate path: $CertPath"
    $sourceCert = $CertPath
}
# Strategy 2: Look in current directory
elseif (Test-Path ".\rootCA.pem") {
    Log "Found rootCA.pem in current directory"
    $sourceCert = Resolve-Path ".\rootCA.pem"
}
elseif (Test-Path ".\ssl\rootCA.pem") {
    Log "Found rootCA.pem in .\ssl directory"
    $sourceCert = Resolve-Path ".\ssl\rootCA.pem"
}
# Strategy 3: Try script directory
elseif (Test-Path "$PSScriptRoot\rootCA.pem") {
    Log "Found rootCA.pem in script directory"
    $sourceCert = "$PSScriptRoot\rootCA.pem"
}
elseif (Test-Path "$PSScriptRoot\ssl\rootCA.pem") {
    Log "Found rootCA.pem in script ssl directory"
    $sourceCert = "$PSScriptRoot\ssl\rootCA.pem"
}
# Strategy 4: Try common Windows paths
else {
    $commonPaths = @(
        "C:\Dev\EffektivAI\effektiv-ai\src\terrakube\docker-compose\rootCA.pem",
        "C:\Dev\EffektivAI\effektiv-ai\src\terrakube\docker-compose\ssl\rootCA.pem"
    )
    
    foreach ($path in $commonPaths) {
        if (Test-Path $path) {
            Log "Found certificate at: $path"
            $sourceCert = $path
            break
        }
    }
}

# Strategy 5: Try WSL path as last resort
if (-not $sourceCert) {
    Log "Certificate not found in Windows paths, trying WSL..."
    $wslPaths = @(
        "/workspaces/effektivai/src/terrakube/docker-compose/ssl/rootCA.pem",
        "/workspaces/effektivai/src/terrakube/docker-compose/rootCA.pem"
    )
    
    foreach ($wslPath in $wslPaths) {
        try {
            Log "Attempting to read from WSL: $wslPath"
            $certContent = wsl.exe -d $WSLDistro -- cat $wslPath 2>$null
            
            if ($certContent -and ($certContent -match "BEGIN CERTIFICATE")) {
                $certContent | Out-File -FilePath $tempCert -Encoding ASCII
                Log "Certificate copied from WSL to: $tempCert"
                $sourceCert = $tempCert
                break
            }
        }
        catch {
            LogWarn "Failed to read from WSL path: $wslPath"
        }
    }
}

if (-not $sourceCert) {
    Die @"
Could not find rootCA.pem certificate!

Tried:
- Current directory (.\rootCA.pem)
- Script directory ($PSScriptRoot)
- Common Windows paths
- WSL paths via wsl.exe

Please either:
1. Run this script from the docker-compose directory, OR
2. Provide the path: .\install-cert-windows.ps1 -CertPath "C:\path\to\rootCA.pem"
"@
}

# Copy to temp location if not already there
if ($sourceCert -ne $tempCert) {
    try {
        Copy-Item -Path $sourceCert -Destination $tempCert -Force
        Log "Certificate copied to temp location: $tempCert"
    }
    catch {
        Die "Failed to copy certificate: $_"
    }
}

# Verify the file looks like a PEM certificate
Log "Verifying certificate file format..."
$content = Get-Content $tempCert -Raw
if ($content -notmatch "BEGIN CERTIFICATE") {
    Die @"
File does not appear to be a valid PEM certificate!

Certificate file: $tempCert
Content preview: $($content.Substring(0, [Math]::Min(200, $content.Length)))

The file should start with '-----BEGIN CERTIFICATE-----'
"@
}
Log "✓ Valid PEM certificate format detected"

Log "Installing certificate to LocalMachine store..."
try {
    # Import to LocalMachine\Root using certutil (most reliable method)
    $result = certutil -addstore -f "Root" $tempCert 2>&1
    
    if ($LASTEXITCODE -eq 0) {
        Log "✓ Certificate installed to LocalMachine\Root"
    }
    else {
        Die "certutil failed for LocalMachine: $result"
    }
}
catch {
    Die "Failed to install certificate to LocalMachine: $_"
}

# Also install to CurrentUser store (required for some browsers like Edge/Chrome)
Log "Installing certificate to CurrentUser store..."
try {
    $result = certutil -addstore -user -f "Root" $tempCert 2>&1
    
    if ($LASTEXITCODE -eq 0) {
        Log "✓ Certificate installed to CurrentUser\Root"
    }
    else {
        LogWarn "Failed to install to CurrentUser store: $result"
        Log "This may cause browser certificate warnings"
    }
}
catch {
    LogWarn "Failed to install certificate to CurrentUser: $_"
    Log "Some browsers may still show certificate warnings"
}

# Verify installation in both stores
Log "Verifying installation..."

# Check LocalMachine\Root
$installedLM = Get-ChildItem -Path Cert:\LocalMachine\Root | Where-Object { 
    $_.Subject -match "mkcert" -or $_.Issuer -match "mkcert"
}

if ($installedLM) {
    Log "✓ Certificate verified in LocalMachine\Root:"
    foreach ($c in $installedLM) {
        Log "  Subject: $($c.Subject)"
        Log "  Thumbprint: $($c.Thumbprint)"
        Log "  Valid Until: $($c.NotAfter)"
    }
}
else {
    Die "Could not verify certificate in LocalMachine\Root"
}

# Check CurrentUser\Root
$installedCU = Get-ChildItem -Path Cert:\CurrentUser\Root -ErrorAction SilentlyContinue | Where-Object { 
    $_.Subject -match "mkcert" -or $_.Issuer -match "mkcert"
}

if ($installedCU) {
    Log "✓ Certificate verified in CurrentUser\Root"
}
else {
    LogWarn "! Certificate not found in CurrentUser\Root (browsers may show warnings)"
}

# Clean up
Remove-Item -Path $tempCert -Force -ErrorAction SilentlyContinue

Log ""
Log "✓ Installation complete!"
Log ""
Log "CRITICAL: Close ALL browser windows and processes now!"
Log "Then reopen browser and visit: https://terrakube.platform.local:8443"
Log ""
Log "Next steps:"
Log "1. Close ALL Edge/Chrome windows (check Task Manager)"
Log "2. Wait 5 seconds"
Log "3. Reopen browser"
Log "4. Visit: https://terrakube.platform.local:8443"
Log ""
Log "If certificate error persists:"
Log "- Clear browser cache: Ctrl+Shift+Delete > All time"
Log "- For Chrome: Visit chrome://restart in address bar"
Log "- For Edge: Visit edge://restart in address bar"
Log "- Run verify-cert-windows.ps1 to check certificate installation"
Log "2. Run: .\repair-hosts-windows.ps1"
Log "3. Visit: https://terrakube.platform.local:8443"
Log ""
Log "If browser still shows certificate error:"
Log "- Clear browser cache and SSL state"
Log "- For Chrome: Settings > Privacy > Clear browsing data > Cached images and files"
Log "- For Edge: Settings > Privacy > Clear browsing data"
