#!/usr/bin/env bash
set -Eeuo pipefail
log() { printf '[%(%Y-%m-%dT%H:%M:%S%z)T] %s\n' -1 "$*" >&2; }
die() { log "ERROR: $*"; exit 1; }

HOSTS_FILE="/etc/hosts"
LINE="127.0.0.1 terrakube.platform.local terrakube-api.platform.local terrakube-registry.platform.local terrakube-dex.platform.local"

[[ -f "$HOSTS_FILE" ]] || die "Hosts file not found at $HOSTS_FILE"

# Check if we need sudo
if [[ -w "$HOSTS_FILE" ]]; then
  SUDO_CMD=""
  log "Hosts file is writable, no sudo needed"
else
  SUDO_CMD="sudo"
  log "Using sudo to modify hosts file"
fi

BK="/tmp/hosts.backup.$(date +%Y%m%d%H%M%S)"
$SUDO_CMD cp "$HOSTS_FILE" "$BK"
log "Backed up $HOSTS_FILE to $BK"

# Remove any existing lines mentioning these hostnames (regardless of IP)
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT
grep -viE '(^|\s)(terrakube(-api|-registry|-dex)?\.platform\.local)(\s|$)' "$HOSTS_FILE" > "$TMP" || true
echo "$LINE" >> "$TMP"

$SUDO_CMD cp "$TMP" "$HOSTS_FILE"
log "Wrote corrected mapping:"
log "  $LINE"

log "Verifying resolution:"
getent hosts terrakube.platform.local || log "WARN: getent did not resolve (nsswitch may differ). Try: ping -c1 terrakube.platform.local || true"

log "Testing connection to localhost:8443..."
if command -v curl >/dev/null 2>&1; then
  curl -vk --max-time 5 --connect-timeout 3 https://terrakube.platform.local:8443/ 2>&1 | head -20 || log "WARN: curl test failed or timed out"
else
  log "curl not found, skipping connection test"
fi

log "Done. Browse https://terrakube.platform.local:8443"
