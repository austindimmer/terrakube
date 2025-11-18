#!/usr/bin/env bash
set -Eeuo pipefail
echo "== Compose services =="
(docker compose config --services || docker-compose config --services) 2>/dev/null || true

echo "== Compose ps (with override if present) =="
if [[ -f docker-compose.override.yml ]]; then
  docker compose -f docker-compose.yml -f docker-compose.override.yml ps || true
else
  docker compose -f docker-compose.yml ps || true
fi

echo "== Traefik container and ports =="
CID="$(docker ps --format '{{.ID}}\t{{.Names}}' | grep -i traefik | awk '{print $1}' | head -n1 || true)"
echo "CID=$CID"
[[ -n "$CID" ]] && { docker port "$CID" || true; docker logs "$CID" --tail=200 || true; }

echo "== Host listeners for 8443 =="
(ss -ltnp 2>/dev/null | grep ':8443 ') || (netstat -an 2>/dev/null | grep -E '[:.]8443\s+LISTEN' || true)

echo "== Hosts entries on this machine (devcontainer/WSL) =="
grep -E 'terrakube.*platform\.local' /etc/hosts || true

echo "== Done =="
