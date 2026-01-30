# Suricata Test Environment

**English** | [简体中文](README.zh-CN.md)

A local Suricata test environment based on virtual network interfaces that allows you to build a complete Suricata testing environment on a single machine for testing and debugging Suricata rules and traffic detection capabilities.

## Network Topology

```
ns1 (10.200.1.1:8080) <---> br-test <---> ns2 (10.200.1.2:8081)
                               ^
                          Suricata Listener
```

- `ns1`, `ns2`: Two network namespaces simulating two hosts
- `br-test`: Linux bridge connecting the two namespaces
- Suricata listens on bridge interface to capture all traffic

## Prerequisites

- Linux system (supports network namespace)
- Root privileges
- Suricata installed
- Python 3

## File Descriptions

| File | Description |
|------|------|
| `start.sh` | One-click startup of the entire test environment |
| `stop.sh` | Stop the test environment |
| `cleanup.sh` | Cleanup environment (supports `--all` to clean logs) |
| `run-test.sh` | Generate test traffic |
| `suricata-test.yaml.in` | Suricata configuration template |
| `web-server.py` | Simple HTTP server |
| `rules/` | Rules directory |
| `logs/` | Log output directory |

## Quick Start

### 1. Clone the Project

```bash
git clone https://github.com/YOUR_USERNAME/suricata-test-env.git
cd suricata-test-env
```

### 2. Start the Environment

```bash
sudo ./start.sh
```

This will automatically:
- Create bridge and network namespaces
- Configure virtual network interfaces
- Start Suricata
- Start two Web servers

### 3. Generate Test Traffic

```bash
# Access ns2 from ns1
sudo ip netns exec ns1 curl http://10.200.1.2:8081/

# Access ns1 from ns2
sudo ip netns exec ns2 curl http://10.200.1.1:8080/

# POST request
sudo ip netns exec ns1 curl -X POST -H "Content-Type: application/json" \
    -d '{"user":"test"}' http://10.200.1.2:8081/api

# Or run batch test
sudo ./run-test.sh
```

### 4. View Detection Results

```bash
# View alerts in real-time
tail -f logs/fast.log

# View HTTP events
grep '"event_type":"http"' logs/eve.json | python3 -m json.tool

# View all alerts
grep '"event_type":"alert"' logs/eve.json | python3 -m json.tool

# Count event types
grep -o '"event_type":"[^"]*"' logs/eve.json | sort | uniq -c
```

### 5. Stop/Cleanup Environment

```bash
# Stop environment
sudo ./stop.sh

# Cleanup environment (keep logs)
sudo ./cleanup.sh

# Cleanup environment (including logs)
sudo ./cleanup.sh --all
```

## Custom Rules

Edit `rules/test.rules` to add custom rules:

```
# Detect HTTP GET requests
alert http any any -> any any (msg:"TEST - HTTP GET"; flow:to_server,established; content:"GET"; http_method; sid:1000001; rev:1;)

# Detect specific URI
alert http any any -> any any (msg:"TEST - Login Request"; flow:to_server,established; content:"/login"; http_uri; sid:1000002; rev:1;)
```

Restart Suricata after modifying rules:

```bash
sudo ./stop.sh
sudo ./start.sh
```

## FAQ

### Network Unreachable

Check if namespace and bridge are created successfully:

```bash
ip netns list
ip link show br-test
```

### Suricata Not Starting

Check process and logs:

```bash
pgrep -a suricata
cat logs/suricata.log
```

### Permission Issues

Make sure to run scripts with root privileges:

```bash
sudo ./start.sh
```

## License

MIT License
