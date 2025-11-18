#!/usr/bin/env bash
# Fix Terrakube UI configuration for port 8443
# Run this after 'docker-compose up' to fix the white screen issue

set -Eeuo pipefail

log() { printf '[%(%Y-%m-%dT%H:%M:%S%z)T] %s\n' -1 "$*" >&2; }

log "Fixing Terrakube UI configuration for port 8443..."

# Check if container is running
if ! docker ps --format '{{.Names}}' | grep -q '^terrakube-ui$'; then
    log "ERROR: terrakube-ui container is not running"
    exit 1
fi

# Inject the correct configuration
docker exec -u root terrakube-ui sh -c 'cat > /usr/share/nginx/html/env-config.js << "EOF"
window._env_ = {
    REACT_APP_TERRAKUBE_API_URL: "https://terrakube-api.platform.local:8443/api/v1/",
    REACT_APP_CLIENT_ID: "terrakube-app",
    REACT_APP_AUTHORITY: "https://terrakube-dex.platform.local:8443/dex",
    REACT_APP_REDIRECT_URI: "https://terrakube.platform.local:8443",
    REACT_APP_REGISTRY_URI: "https://terrakube-registry.platform.local:8443",
    REACT_APP_SCOPE: "email openid profile offline_access groups",
}
EOF'

# Verify it worked
if docker exec terrakube-ui cat /usr/share/nginx/html/env-config.js | grep -q "8443"; then
    log "✓ Configuration fixed successfully"
    log "✓ All URLs now include port 8443"
    log ""
    log "Please refresh your browser (Ctrl+F5 or Cmd+Shift+R)"
    log "The white screen should now be fixed."
else
    log "ERROR: Configuration fix failed"
    exit 1
fi
