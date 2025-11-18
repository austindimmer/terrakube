# Fix Certificate Authority Error on Windows

## Problem

Browser shows `ERR_CERT_AUTHORITY_INVALID` when accessing `https://terrakube.platform.local:8443`

## Quick Fix

### Option 1: Automated Script (Recommended)

1. **Copy the install script to Windows:**

   - Open File Explorer
   - Navigate to: `\\wsl.localhost\Ubuntu\workspaces\effektivai\src\terrakube\docker-compose`
   - Copy `install-cert-windows.ps1` to your Windows desktop or any location

2. **Run as Administrator:**

   ```powershell
   # Right-click PowerShell and select "Run as Administrator"
   cd C:\Users\YourName\Desktop  # or wherever you copied the file
   .\install-cert-windows.ps1
   ```

3. **Close and reopen your browser completely**

4. **Run the hosts file fix:**
   ```powershell
   .\repair-hosts-windows.ps1
   ```

### Option 2: Manual Installation

1. **Copy the certificate:**

   ```powershell
   # In PowerShell as Administrator
   wsl.exe cp /workspaces/effektivai/src/terrakube/docker-compose/ssl/rootCA.pem $env:TEMP\rootCA.pem
   ```

2. **Install the certificate:**

   ```powershell
   certutil -addstore -f "Root" $env:TEMP\rootCA.pem
   ```

3. **Verify:**
   ```powershell
   Get-ChildItem -Path Cert:\LocalMachine\Root | Where-Object { $_.Subject -match "mkcert" }
   ```

### Option 3: GUI Installation

1. **Get the certificate file:**

   - Navigate to `\\wsl.localhost\Ubuntu\workspaces\effektivai\src\terrakube\docker-compose\ssl`
   - Copy `rootCA.pem` to Windows desktop

2. **Install via Windows Certificate Manager:**

   - Double-click `rootCA.pem`
   - Click "Install Certificate..."
   - Select "Local Machine" (requires Administrator)
   - Select "Place all certificates in the following store"
   - Click "Browse" → Select "Trusted Root Certification Authorities"
   - Click "Next" → "Finish"

3. **Restart browser completely**

## Verification

After installation, verify the certificate is trusted:

```powershell
# Check certificate is installed
Get-ChildItem Cert:\LocalMachine\Root | Where-Object { $_.Subject -match "mkcert" }

# Test HTTPS connection
curl.exe -v https://terrakube.platform.local:8443/ 2>&1 | Select-String "SSL certificate"
```

## Troubleshooting

### Certificate still not trusted after installation

1. **Clear browser SSL state:**

   - Chrome: `chrome://settings/security` → "Manage certificates" → "Trusted Root Certification Authorities" (verify mkcert is there)
   - Edge: `edge://settings/privacy` → "Clear browsing data" → Check "Cached images and files"

2. **Restart browser completely:**

   - Close ALL browser windows
   - Check Task Manager to ensure no browser processes are running
   - Reopen browser

3. **Clear DNS cache:**
   ```powershell
   ipconfig /flushdns
   ```

### "Access Denied" when running certutil

You must run PowerShell as Administrator. Right-click PowerShell and select "Run as Administrator".

### Cannot access WSL path

Make sure Docker Desktop is running, as it manages the WSL integration.

## Why This Happens

The Terrakube installation uses `mkcert` to generate a self-signed SSL certificate for local development. This certificate is signed by a custom Certificate Authority (CA) that your browser doesn't trust by default.

By installing the `rootCA.pem` to Windows Trusted Root Certification Authorities, you're telling Windows and your browser to trust any certificates signed by this CA.

## Security Note

The `mkcert` root CA is only valid for local development and only works for `*.platform.local` domains. It's safe to install for this purpose but should not be used in production environments.
