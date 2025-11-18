#!/usr/bin/env bash
# TEST SCRIPT - Verify Terrakube is accessible from devcontainer
# Run this to confirm everything is working before trying Windows setup

set -Eeuo pipefail

echo "======================================"
echo "Terrakube Connectivity Test"
echo "======================================"
echo ""

# Color codes
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

pass() { echo -e "${GREEN}✓${NC} $1"; }
fail() { echo -e "${RED}✗${NC} $1"; }
warn() { echo -e "${YELLOW}⚠${NC} $1"; }

# Test 1: Check if containers are running
echo "Test 1: Docker containers..."
if docker ps --filter name=terrakube | grep -q terrakube-api; then
    pass "terrakube-api is running"
else
    fail "terrakube-api is not running"
    exit 1
fi

if docker ps --filter name=terrakube | grep -q terrakube-traefik; then
    pass "terrakube-traefik is running"
else
    fail "terrakube-traefik is not running"
    exit 1
fi

# Test 2: Check port bindings
echo ""
echo "Test 2: Port bindings..."
if docker port terrakube-traefik | grep -q '443.*0.0.0.0:8443'; then
    pass "Port 8443 is bound to Traefik (443)"
else
    fail "Port 8443 is NOT bound"
    echo "  Run: ./publish-traefik-ports.sh"
    exit 1
fi

# Test 3: Check hosts file
echo ""
echo "Test 3: Hosts file configuration..."
if grep -q 'terrakube.platform.local' /etc/hosts; then
    if grep 'terrakube.platform.local' /etc/hosts | grep -q '127.0.0.1'; then
        pass "Hosts file correctly points to 127.0.0.1"
    else
        warn "Hosts file exists but may not point to 127.0.0.1"
        grep 'terrakube.platform.local' /etc/hosts
    fi
else
    fail "Hosts file missing terrakube entries"
    echo "  Run: ./setup-hosts-devcontainer.sh"
    exit 1
fi

# Test 4: Name resolution
echo ""
echo "Test 4: DNS resolution..."
if getent hosts terrakube.platform.local | grep -q '127.0.0.1'; then
    pass "terrakube.platform.local resolves to 127.0.0.1"
else
    fail "Name resolution not working correctly"
    exit 1
fi

# Test 5: HTTPS connectivity to UI
echo ""
echo "Test 5: HTTPS connectivity..."
if curl -k -s --max-time 5 https://terrakube.platform.local:8443/ | grep -q 'Terrakube'; then
    pass "Terrakube UI is accessible (https://terrakube.platform.local:8443/)"
else
    fail "Cannot reach Terrakube UI"
    exit 1
fi

# Test 6: API health check
echo ""
echo "Test 6: API health check..."
if curl -k -s --max-time 5 https://terrakube-api.platform.local:8443/actuator/health | grep -q '"status":"UP"'; then
    pass "Terrakube API is healthy"
else
    fail "API health check failed"
    exit 1
fi

# Test 7: Dex authentication service
echo ""
echo "Test 7: Dex authentication service..."
if curl -k -s --max-time 5 https://terrakube-dex.platform.local:8443/dex/.well-known/openid-configuration | grep -q 'issuer'; then
    pass "Dex authentication service is responding"
else
    fail "Dex service not responding"
    exit 1
fi

echo ""
echo "======================================"
echo -e "${GREEN}All tests passed!${NC}"
echo "======================================"
echo ""
echo "Terrakube is fully accessible from the devcontainer."
echo ""
echo "Next steps for Windows host access:"
echo "1. Copy files to Windows:"
echo "   - rootCA.pem"
echo "   - repair-hosts-windows.ps1"
echo "   - setup-terrakube-host-windows.ps1"
echo ""
echo "2. Run in PowerShell (as Administrator):"
echo "   .\\repair-hosts-windows.ps1"
echo "   .\\setup-terrakube-host-windows.ps1 -RootCAPath .\\rootCA.pem"
echo ""
echo "3. Open browser to: https://terrakube.platform.local:8443"
echo ""
echo "See QUICKSTART.md for detailed instructions."
