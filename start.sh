#!/bin/bash
# Suricata Test Environment Startup Script
# Creates an isolated test network using virtual network interfaces

set -e

# Get script directory (project root)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="${SCRIPT_DIR}/logs"
RULES_DIR="${SCRIPT_DIR}/rules"
CONFIG_TEMPLATE="${SCRIPT_DIR}/suricata-test.yaml.in"
CONFIG_FILE="${SCRIPT_DIR}/suricata-test.yaml"

# Color definitions
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# Check root privileges
if [[ $EUID -ne 0 ]]; then
    log_error "This script requires root privileges to run"
    exit 1
fi

# Check if Suricata is installed
if ! command -v suricata &> /dev/null; then
    log_error "Suricata not found, please install it first"
    exit 1
fi

# Create necessary directories
mkdir -p "${LOG_DIR}" "${RULES_DIR}"

# Generate config file from template
if [[ -f "${CONFIG_TEMPLATE}" ]]; then
    sed "s|{{BASE_DIR}}|${SCRIPT_DIR}|g" "${CONFIG_TEMPLATE}" > "${CONFIG_FILE}"
    log_info "Generated config file: ${CONFIG_FILE}"
fi

# Ensure rule files exist
if [[ ! -f "${RULES_DIR}/test.rules" ]]; then
    cat > "${RULES_DIR}/test.rules" << 'EOF'
# Test rules
alert http any any -> any any (msg:"TEST - HTTP Request Detected"; flow:to_server,established; sid:1000001; rev:1;)
alert http any any -> any any (msg:"TEST - HTTP POST Request"; flow:to_server,established; content:"POST"; http_method; sid:1000002; rev:1;)
EOF
    log_info "Created default test rules: ${RULES_DIR}/test.rules"
fi

log_info "Starting to create test network environment..."

# Cleanup any existing old environment
"${SCRIPT_DIR}/cleanup.sh" 2>/dev/null || true

# Create bridge
log_info "Creating bridge br-test..."
ip link add br-test type bridge
ip link set br-test up
ip addr add 10.200.1.254/24 dev br-test

# Create namespace ns1
log_info "Creating namespace ns1..."
ip netns add ns1
ip link add veth1 type veth peer name veth1-br
ip link set veth1 netns ns1
ip link set veth1-br master br-test
ip link set veth1-br up
ip netns exec ns1 ip addr add 10.200.1.1/24 dev veth1
ip netns exec ns1 ip link set veth1 up
ip netns exec ns1 ip link set lo up
ip netns exec ns1 ip route add default via 10.200.1.254

# Create namespace ns2
log_info "Creating namespace ns2..."
ip netns add ns2
ip link add veth2 type veth peer name veth2-br
ip link set veth2 netns ns2
ip link set veth2-br master br-test
ip link set veth2-br up
ip netns exec ns2 ip addr add 10.200.1.2/24 dev veth2
ip netns exec ns2 ip link set veth2 up
ip netns exec ns2 ip link set lo up
ip netns exec ns2 ip route add default via 10.200.1.254

# Verify network connectivity
log_info "Verifying network connectivity..."
if ip netns exec ns1 ping -c 1 -W 1 10.200.1.2 &>/dev/null; then
    log_info "ns1 -> ns2 network connected"
else
    log_warn "ns1 -> ns2 network unreachable, please check configuration"
fi

# Start Web servers
log_info "Starting Web servers..."
ip netns exec ns1 python3 "${SCRIPT_DIR}/web-server.py" 8080 10.200.1.1 > "${LOG_DIR}/web1.log" 2>&1 &
echo $! > "${LOG_DIR}/web1.pid"
ip netns exec ns2 python3 "${SCRIPT_DIR}/web-server.py" 8081 10.200.1.2 > "${LOG_DIR}/web2.log" 2>&1 &
echo $! > "${LOG_DIR}/web2.pid"

sleep 1

# Start Suricata
log_info "Starting Suricata..."
suricata -c "${CONFIG_FILE}" -i br-test -D --pidfile "${LOG_DIR}/suricata.pid" -l "${LOG_DIR}"

sleep 2

# Verify Suricata is started
if pgrep -f "suricata.*br-test" > /dev/null; then
    log_info "Suricata started, listening on br-test interface"
else
    log_error "Suricata failed to start, please check logs: ${LOG_DIR}/suricata.log"
    exit 1
fi

echo ""
log_info "========== Test environment is ready =========="
echo ""
echo "Network Topology:"
echo "  ns1 (10.200.1.1:8080) <---> br-test <---> ns2 (10.200.1.2:8081)"
echo ""
echo "Test commands:"
echo "  ip netns exec ns1 curl http://10.200.1.2:8081/"
echo "  ip netns exec ns2 curl http://10.200.1.1:8080/"
echo ""
echo "View alerts:"
echo "  tail -f ${LOG_DIR}/fast.log"
echo ""
echo "View EVE logs:"
echo "  tail -f ${LOG_DIR}/eve.json"
echo ""
echo "Stop environment:"
echo "  ${SCRIPT_DIR}/stop.sh"
echo ""
