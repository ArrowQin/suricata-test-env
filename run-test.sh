#!/bin/bash
# Generate test traffic

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="${SCRIPT_DIR}/logs"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }

if [[ $EUID -ne 0 ]]; then
    echo -e "\033[0;31m[ERROR]\033[0m This script requires root privileges to run"
    exit 1
fi

# Check if environment is ready
if ! ip netns list | grep -q "^ns1"; then
    log_warn "Test environment not started, please run: ${SCRIPT_DIR}/start.sh"
    exit 1
fi

echo "========== Starting to generate test traffic =========="
echo ""

# HTTP GET request
log_info "Sending GET request..."
ip netns exec ns1 curl -s http://10.200.1.2:8081/ > /dev/null
ip netns exec ns2 curl -s http://10.200.1.1:8080/ > /dev/null
log_info "GET request completed"

# HTTP POST request
log_info "Sending POST request..."
ip netns exec ns1 curl -s -X POST \
    -H "Content-Type: application/json" \
    -d '{"test":"data","user":"admin"}' \
    http://10.200.1.2:8081/api > /dev/null
log_info "POST request completed"

# Multiple requests
log_info "Sending batch requests..."
for i in {1..5}; do
    ip netns exec ns1 curl -s "http://10.200.1.2:8081/page${i}" > /dev/null
done
log_info "Batch requests completed"

echo ""
echo "========== Test traffic generation completed =========="
echo ""
echo "View detection results:"
echo "  tail -f ${LOG_DIR}/fast.log"
echo "  grep 'event_type' ${LOG_DIR}/eve.json | head -20"
echo ""
