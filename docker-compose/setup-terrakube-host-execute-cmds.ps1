cd /workspaces/effektivai/src/terrakube/docker-compose


chmod +x setup-terrakube-host.sh
# Optionally: export HOST_HTTPS_PORT=443
./setup-terrakube-host.sh ./rootCA.pem

# In an elevated PowerShell window:
Set-Location C:\path\to\effektivai\src\terrakube\docker-compose
.\setup-terrakube-host.ps1 -RootCAPath .\rootCA.pem -HttpsPort 8443
