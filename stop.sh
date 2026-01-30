#!/bin/bash
# Stop Suricata test environment

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="${SCRIPT_DIR}/logs"

RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m'

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

if [[ $EUID -ne 0 ]]; then
    log_error "This script requires root privileges to run"
    exit 1
fi

log_info "Stopping test environment..."

# Stop Suricata
if [[ -f "${LOG_DIR}/suricata.pid" ]]; then
    PID=$(cat "${LOG_DIR}/suricata.pid")
    if kill -0 "$PID" 2>/dev/null; then
        log_info "Stopping Suricata (PID: $PID)..."
        kill "$PID" 2>/dev/null || true
        sleep 1
    fi
    rm -f "${LOG_DIR}/suricata.pid"
fi

# Stop Web servers
for pidfile in "${LOG_DIR}/web1.pid" "${LOG_DIR}/web2.pid"; do
    if [[ -f "$pidfile" ]]; then
        PID=$(cat "$pidfile")
        if kill -0 "$PID" 2>/dev/null; then
            log_info "Stopping Web server (PID: $PID)..."
            kill "$PID" 2>/dev/null || true
        fi
        rm -f "$pidfile"
    fi
done

# Kill any remaining processes
pkill -f "web-server.py" 2>/dev/null || true
pkill -f "suricata.*br-test" 2>/dev/null || true

log_info "Test environment stopped"
