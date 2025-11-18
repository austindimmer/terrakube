#!/usr/bin/env bash
set -Eeuo pipefail

log() { printf '[%(%Y-%m-%dT%H:%M:%S%z)T] %s\n' -1 "$*" >&2; }

log "Restarting Terrakube services..."
docker-compose restart

log "Waiting for UI container to be ready..."
sleep 5

log "Applying UI configuration fix..."
./fix-ui-config.sh

log ""
log "✓ Restart complete and UI fixed!"
log "Refresh your browser: https://terrakube.platform.local:8443"
