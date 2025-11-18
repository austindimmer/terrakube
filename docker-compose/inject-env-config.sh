#!/bin/sh
# Script to inject env-config.js into running terrakube-ui container
# This fixes the white screen issue when using port 8443

ENV_CONFIG="/usr/share/nginx/html/env-config.js"

cat > "$ENV_CONFIG" << 'EOF'
window._env_ = {
    REACT_APP_TERRAKUBE_API_URL: "https://terrakube-api.platform.local:8443/api/v1/",
    REACT_APP_CLIENT_ID: "terrakube-app",
    REACT_APP_AUTHORITY: "https://terrakube-dex.platform.local:8443/dex",
    REACT_APP_REDIRECT_URI: "https://terrakube.platform.local:8443",
    REACT_APP_REGISTRY_URI: "https://terrakube-registry.platform.local:8443",
    REACT_APP_SCOPE: "email openid profile offline_access groups",
}
EOF

echo "env-config.js created successfully at $ENV_CONFIG"
