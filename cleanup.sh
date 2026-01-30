#!/bin/bash
# Cleanup Suricata test environment

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="${SCRIPT_DIR}/logs"

RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m'

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }

if [[ $EUID -ne 0 ]]; then
    echo -e "${RED}[ERROR]${NC} This script requires root privileges to run"
    exit 1
fi

# Stop services first
"${SCRIPT_DIR}/stop.sh" 2>/dev/null || true

log_info "Cleaning up network environment..."

# Delete network namespaces
for ns in ns1 ns2; do
    if ip netns list | grep -q "^${ns}"; then
        log_info "Deleting namespace ${ns}..."
        ip netns del "$ns" 2>/dev/null || true
    fi
done

# Delete veth interfaces
for veth in veth1-br veth2-br; do
    if ip link show "$veth" &>/dev/null; then
        log_info "Deleting interface ${veth}..."
        ip link del "$veth" 2>/dev/null || true
    fi
done

# Delete bridge
if ip link show br-test &>/dev/null; then
    log_info "Deleting bridge br-test..."
    ip link set br-test down 2>/dev/null || true
    ip link del br-test 2>/dev/null || true
fi

# Cleanup logs (if --all is specified)
if [[ "$1" == "--all" ]]; then
    log_info "Cleaning up log files..."
    rm -rf "${LOG_DIR}"/*.log "${LOG_DIR}"/*.json "${LOG_DIR}"/*.pid
fi

log_info "Cleanup completed"
