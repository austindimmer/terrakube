# Terrakube Host Access Setup

This guide helps you access Terrakube from your Windows host machine when running inside a Docker-in-Docker devcontainer.

## Overview

Terrakube runs in Docker containers inside your devcontainer. To access it from your Windows host browser:

1. ✅ **Publish Traefik ports** to the host (Done on Linux side)
2. **Configure Windows hosts file** to resolve `*.platform.local` to `127.0.0.1`
3. **Trust the SSL certificate** on Windows
4. **Access via browser** at `https://terrakube.platform.local:8443`

---

## ✅ Linux Side Setup (Already Complete)

The following has already been done in the devcontainer:

1. **Published ports**: Traefik is now listening on `0.0.0.0:8443->443` and `0.0.0.0:8080->80`
2. **Updated /etc/hosts**: Inside the devcontainer, hostnames resolve to `127.0.0.1`
3. **Verified connectivity**: Terrakube UI is responding on port 8443

---

## Windows Host Setup

### Prerequisites

- Administrator access on your Windows machine
- PowerShell 5.1 or later
- The `rootCA.pem` file from this directory (it should already exist)

### Step 1: Copy Files to Windows

Copy these files from your devcontainer to your Windows machine:

```
/workspaces/effektivai/src/terrakube/docker-compose/
├── rootCA.pem                       # SSL Certificate Authority
├── repair-hosts-windows.ps1         # Fix hosts file
└── setup-terrakube-host-windows.ps1 # Install CA cert (see below)
```

You can use WSL to copy them:

```bash
# From within the devcontainer
cd /workspaces/effektivai/src/terrakube/docker-compose
cp rootCA.pem repair-hosts-windows.ps1 setup-terrakube-host-windows.ps1 /mnt/c/temp/
```

### Step 2: Fix Windows Hosts File

Open **PowerShell as Administrator** and run:

```powershell
cd C:\temp
.\repair-hosts-windows.ps1
```

This script will:

- Backup your current hosts file
- Remove any old `10.25.25.253` entries for `*.platform.local`
- Add correct `127.0.0.1` mappings
- Flush DNS cache
- Test name resolution

**Expected output:**

```
[2025-11-18T...] Backed up hosts to C:\Windows\System32\drivers\etc\hosts.backup.20251118...
[2025-11-18T...] Wrote corrected mapping:
[2025-11-18T...]   127.0.0.1 terrakube.platform.local terrakube-api.platform.local ...
```

### Step 3: Trust the SSL Certificate

Run the certificate installation script:

```powershell
cd C:\temp
.\setup-terrakube-host-windows.ps1 -RootCAPath .\rootCA.pem -HttpsPort 8443
```

This installs the certificate authority into Windows Trusted Root Certification Authorities.

**Alternative manual method:**

```powershell
certutil -enterprise -f -addstore "Root" .\rootCA.pem
```

### Step 4: Test Connection

#### Test with curl:

```powershell
curl.exe -vk https://terrakube.platform.local:8443/
```

#### Test with browser:

Open your browser to: **[https://terrakube.platform.local:8443](https://terrakube.platform.local:8443)**

You should see the Terrakube login page.

---

## Troubleshooting

### Port 8443 connection refused

**Check if ports are published:**

```bash
# In devcontainer
docker ps --filter name=traefik
```

Look for: `0.0.0.0:8443->443/tcp` in the PORTS column.

**If not visible**, re-run:

```bash
cd /workspaces/effektivai/src/terrakube/docker-compose
./publish-traefik-ports.sh
```

### Certificate warnings in browser

**Verify certificate is installed:**

```powershell
# List certificates
certutil -store Root | findstr "mkcert"
```

**Re-import if needed:**

```powershell
certutil -enterprise -f -addstore "Root" .\rootCA.pem
```

### Name resolution fails

**Check hosts file:**

```powershell
notepad C:\Windows\System32\drivers\etc\hosts
```

Should contain:

```
127.0.0.1 terrakube.platform.local terrakube-api.platform.local terrakube-registry.platform.local terrakube-dex.platform.local
```

**Flush DNS:**

```powershell
ipconfig /flushdns
```

### Using a different port

If port 8443 is busy, you can use a different port:

```bash
# In devcontainer
cd /workspaces/effektivai/src/terrakube/docker-compose
HOST_HTTPS_PORT=9443 ./publish-traefik-ports.sh
```

Then access via: `https://terrakube.platform.local:9443`

---

## Default Credentials

Once you can access the UI, use these credentials to log in:

- **Username**: `admin@example.com`
- **Password**: `admin`

(These are configured in the LDAP service - see `config-ldap.ldif`)

---

## Architecture

```
Windows Host Browser
    |
    | https://terrakube.platform.local:8443
    v
Windows Hosts File (127.0.0.1)
    |
    v
Windows Loopback
    |
    v
Docker Desktop Port Forwarding (8443)
    |
    v
Linux Host (Docker Host)
    |
    v
Docker Network (terrakube-network)
    |
    v
Traefik Container (port 443)
    |
    +---> terrakube-ui (UI)
    +---> terrakube-api (API)
    +---> terrakube-dex (Auth)
    +---> terrakube-registry (Registry)
```

---

## Quick Reference Commands

### Linux (Devcontainer)

```bash
# Check if everything is running
cd /workspaces/effektivai/src/terrakube/docker-compose
./quick-diagnose.sh

# View Traefik logs
docker logs terrakube-traefik

# Restart Terrakube
docker-compose restart

# View all container status
docker-compose ps
```

### Windows (Host)

```powershell
# Test connection
curl.exe -vk https://terrakube.platform.local:8443/

# Check what's listening on 8443 (should show docker-proxy)
netstat -ano | findstr :8443

# View hosts file
notepad C:\Windows\System32\drivers\etc\hosts

# Check certificate
certutil -store Root | findstr "mkcert"
```

---

## Files Created

- `docker-compose.override.yml` - Auto-generated port bindings
- `publish-traefik-ports.sh` - Script to publish Traefik ports
- `setup-hosts-devcontainer.sh` - Configure devcontainer /etc/hosts
- `repair-hosts-linux.sh` - Fix Linux host /etc/hosts (for Linux host OS)
- `repair-hosts-windows.ps1` - Fix Windows hosts file
- `setup-terrakube-host-windows.ps1` - Windows certificate installer
- `quick-diagnose.sh` - Diagnostic script

---

## Support

If issues persist:

1. Run `./quick-diagnose.sh` in the devcontainer
2. Check Traefik logs: `docker logs terrakube-traefik`
3. Verify all containers are running: `docker-compose ps`
4. Check the port binding with: `docker port terrakube-traefik`
