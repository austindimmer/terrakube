#!/usr/bin/env bash
set -Eeuo pipefail

log() { printf '[%(%Y-%m-%dT%H:%M:%S%z)T] %s\n' -1 "$*" >&2; }
die() { log "ERROR: $*"; exit 1; }

HOST_HTTPS_PORT="${HOST_HTTPS_PORT:-8443}"
HOSTS_LINE="127.0.0.1 terrakube.platform.local terrakube-api.platform.local terrakube-registry.platform.local terrakube-dex.platform.local"

ROOTCA="${1:-rootCA.pem}"
[[ -f "${ROOTCA}" ]] || die "rootCA PEM not found at '${ROOTCA}'. Run this from the folder containing rootCA.pem or pass the path as arg."

OS="$(uname -s)"
log "Detected OS: ${OS}"

install_ca() {
  case "${OS}" in
    Darwin)
      log "Installing rootCA.pem into macOS System keychain..."
      sudo security add-trusted-cert -d -r trustRoot -k /Library/Keychains/System.keychain "${ROOTCA}" || die "Failed to install CA on macOS."
      ;;
    Linux)
      log "Installing rootCA.pem into Linux trust store..."
      sudo install -m 0644 "${ROOTCA}" /usr/local/share/ca-certificates/terrakube-rootCA.crt
      sudo update-ca-certificates || die "update-ca-certificates failed."
      ;;
    *)
      die "Unsupported OS: ${OS}"
      ;;
  esac
  log "Root CA installed."
}

update_hosts() {
  local hosts="/etc/hosts"
  log "Ensuring hosts entry present in ${hosts} ..."
  if ! grep -q "terrakube.platform.local" "${hosts}"; then
    echo "${HOSTS_LINE}" | sudo tee -a "${hosts}" >/dev/null
    log "Added: ${HOSTS_LINE}"
  else
    log "Hosts entries already present; skipping."
  fi
}

test_https() {
  if command -v curl >/dev/null 2>&1; then
    log "Testing HTTPS connectivity to https://terrakube.platform.local:${HOST_HTTPS_PORT}/ ..."
    set +e
    curl -vk --max-time 10 "https://terrakube.platform.local:${HOST_HTTPS_PORT}/" | head -20 || true
    set -e
  else
    log "curl not found; skipping test."
  fi
}

install_ca
update_hosts
test_https
log "Setup complete. Open https://terrakube.platform.local:${HOST_HTTPS_PORT}/ in your browser."
