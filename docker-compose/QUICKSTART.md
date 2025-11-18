# Terrakube Host Access - Quick Start

## Status: ✅ Linux Side Complete

The Linux/devcontainer setup is **complete and working**. Terrakube is accessible from within the devcontainer at:

- **https://terrakube.platform.local:8443**

## For Windows Host Access

### Step 1: Install SSL Certificate (CRITICAL!)

**⚠️ You MUST do this first or browser will show `ERR_CERT_AUTHORITY_INVALID`**

**Option A - Automated (Recommended):**

```powershell
# Copy install script to Windows desktop via File Explorer:
# Navigate to: \\wsl.localhost\Ubuntu\workspaces\effektivai\src\terrakube\docker-compose
# Copy: install-cert-windows.ps1

# Run as Administrator in PowerShell
.\install-cert-windows.ps1
```

**Option B - Manual:**

```powershell
# Copy certificate from WSL
wsl.exe cp /workspaces/effektivai/src/terrakube/docker-compose/ssl/rootCA.pem $env:TEMP\rootCA.pem

# Install to Trusted Root
certutil -addstore -f "Root" $env:TEMP\rootCA.pem
```

### Step 2: Fix Hosts File

```powershell
# Copy repair-hosts-windows.ps1 from WSL to Windows
# Then run as Administrator:
.\repair-hosts-windows.ps1
```

### Step 3: Open Browser

Navigate to: **https://terrakube.platform.local:8443**

**⚠️ IMPORTANT - White Screen Fix:**

After EVERY container restart, you must run this in the devcontainer:

```bash
cd /workspaces/effektivai/src/terrakube/docker-compose
./fix-ui-config.sh
```

Then **hard refresh** your browser (Ctrl+F5 or Ctrl+Shift+R).

**Why?** Docker-out-of-Docker doesn't properly mount `env-config.js`, so it must be injected after each restart.

**Tip:** Use `./restart-and-fix.sh` instead of `docker-compose restart` to automatically apply the fix.

Login with:

- Username: `admin@example.com`
- Password: `admin`

---

## Files Overview

### Linux/Devcontainer Scripts (Already Run)

- ✅ `publish-traefik-ports.sh` - Publishes Traefik to host ports 8080 & 8443
- ✅ `setup-hosts-devcontainer.sh` - Configures /etc/hosts in devcontainer
- ✅ `quick-diagnose.sh` - Diagnostic tool for troubleshooting
- 🔧 `fix-ui-config.sh` - Fixes white screen issue (port 8443 configuration)

### Windows Host Scripts (Copy & Run These)

- 📋 `rootCA.pem` - SSL certificate authority (needed by Windows)
- 🔧 `repair-hosts-windows.ps1` - Fixes Windows hosts file
- 🔧 `setup-terrakube-host-windows.ps1` - Installs SSL cert and tests connectivity

### Additional Files

- ⚙️ `docker-compose.override.yml` - Auto-generated port mappings
- 📖 `HOST_ACCESS_SETUP.md` - Complete detailed guide
- 📖 `QUICKSTART.md` - This file

### Linux Host (Non-Devcontainer)

If you need to access from a Linux host OS (not the devcontainer), run:

- `repair-hosts-linux.sh` - Fixes /etc/hosts on Linux host

---

## Troubleshooting

### White screen in browser?

This happens when the UI configuration doesn't include port 8443. **Fix it:**

```bash
# In devcontainer
cd /workspaces/effektivai/src/terrakube/docker-compose
./fix-ui-config.sh
```

Then **hard refresh** your browser: `Ctrl+F5` (Windows) or `Cmd+Shift+R` (Mac)

### Windows can't connect?

1. **Check ports are published:**

   ```bash
   # In devcontainer
   docker ps --filter name=traefik
   # Should show: 0.0.0.0:8443->443/tcp
   ```

2. **Re-run publish script if needed:**

   ```bash
   cd /workspaces/effektivai/src/terrakube/docker-compose
   ./publish-traefik-ports.sh
   ```

3. **Verify hosts file:**

   ```powershell
   notepad C:\Windows\System32\drivers\etc\hosts
   # Should contain: 127.0.0.1 terrakube.platform.local ...
   ```

4. **Run diagnostics:**
   ```bash
   # In devcontainer
   ./quick-diagnose.sh
   ```

### Certificate warnings?

Re-run the certificate installer:

```powershell
.\setup-terrakube-host-windows.ps1 -RootCAPath .\rootCA.pem
```

Or manually:

```powershell
certutil -enterprise -f -addstore "Root" .\rootCA.pem
```

---

## Architecture Diagram

```
┌─────────────────────────────────────────────────────────┐
│ Windows Host                                            │
│                                                          │
│  Browser → https://terrakube.platform.local:8443        │
│                     ↓                                    │
│  Hosts File: 127.0.0.1 terrakube.platform.local         │
│                     ↓                                    │
│  Port 8443 (Docker Desktop forwards to Linux)           │
└──────────────────────────┬──────────────────────────────┘
                           │
                           ↓
┌─────────────────────────────────────────────────────────┐
│ Docker Host (Linux / WSL)                               │
│                                                          │
│  Port 8443 → Traefik Container (443)                    │
│                     ↓                                    │
│  Traefik Routes:                                         │
│  ├─→ terrakube.platform.local → terrakube-ui           │
│  ├─→ terrakube-api.platform.local → terrakube-api      │
│  ├─→ terrakube-dex.platform.local → terrakube-dex      │
│  └─→ terrakube-registry.platform.local → registry       │
└─────────────────────────────────────────────────────────┘
```

---

## Current Status

✅ **Devcontainer**: Working  
✅ **Port Publishing**: Active (8443→443)  
✅ **SSL Certificates**: Generated  
✅ **Docker Compose**: Running (all 10 containers)  
⏳ **Windows Host**: Awaiting setup (run PowerShell scripts)

---

## Next Steps

1. **Copy the 3 files** to Windows
2. **Run the 2 PowerShell scripts** as Administrator
3. **Open browser** to https://terrakube.platform.local:8443
4. **Login** with admin@example.com / admin

**See `HOST_ACCESS_SETUP.md` for detailed documentation.**
