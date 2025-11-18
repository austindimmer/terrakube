#!/usr/bin/env bash
set -Eeuo pipefail
log() { printf '[%(%Y-%m-%dT%H:%M:%S%z)T] %s\n' -1 "$*" >&2; }
die() { log "ERROR: $*"; exit 1; }

HOSTS_FILE="/etc/hosts"
LINE="127.0.0.1 terrakube.platform.local terrakube-api.platform.local terrakube-registry.platform.local terrakube-dex.platform.local"

[[ -f "$HOSTS_FILE" ]] || die "Hosts file not found at $HOSTS_FILE"
BK="/etc/hosts.backup.$(date +%Y%m%d%H%M%S)"
sudo cp "$HOSTS_FILE" "$BK"
log "Backed up $HOSTS_FILE to $BK"

# Remove any existing lines mentioning these hostnames (regardless of IP)
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT
grep -viE '(^|\s)(terrakube(-api|-registry|-dex)?\.platform\.local)(\s|$)' "$HOSTS_FILE" > "$TMP" || true
echo "$LINE" >> "$TMP"

sudo cp "$TMP" "$HOSTS_FILE"
log "Wrote corrected mapping:"
log "  $LINE"

log "Verifying resolution:"
getent hosts terrakube.platform.local || log "WARN: getent did not resolve (nsswitch may differ). Try: ping -c1 terrakube.platform.local || true"

log "Done. Browse https://terrakube.platform.local:8443"
