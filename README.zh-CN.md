# Suricata 测试环境

[English](README.md) | **简体中文**

基于虚拟网卡的 Suricata 本地测试环境，无需多台机器，只需一台主机即可搭建完整的 Suricata 测试环境，用于测试和调试 Suricata 规则及流量检测功能。

## 网络拓扑

```
ns1 (10.200.1.1:8080) <---> br-test <---> ns2 (10.200.1.2:8081)
                               ^
                          Suricata 监听
```

- `ns1`、`ns2`：两个网络命名空间，模拟两台主机
- `br-test`：Linux 网桥，连接两个命名空间
- Suricata 监听网桥接口，捕获所有流量

## 前置要求

- Linux 系统（支持 network namespace）
- Root 权限
- 已安装 Suricata
- Python 3

## 文件说明

| 文件 | 说明 |
|------|------|
| `start.sh` | 一键启动整个测试环境 |
| `stop.sh` | 停止测试环境 |
| `cleanup.sh` | 清理环境（支持 `--all` 清理日志） |
| `run-test.sh` | 生成测试流量 |
| `suricata-test.yaml.in` | Suricata 配置模板 |
| `web-server.py` | 简单 HTTP 服务器 |
| `rules/` | 规则目录 |
| `logs/` | 日志输出目录 |

## 快速开始

### 1. 克隆项目

```bash
git clone https://github.com/YOUR_USERNAME/suricata-test-env.git
cd suricata-test-env
```

### 2. 启动环境

```bash
sudo ./start.sh
```

这会自动完成：
- 创建网桥和网络命名空间
- 配置虚拟网卡
- 启动 Suricata
- 启动两个 Web 服务器

### 3. 生成测试流量

```bash
# 从 ns1 访问 ns2
sudo ip netns exec ns1 curl http://10.200.1.2:8081/

# 从 ns2 访问 ns1
sudo ip netns exec ns2 curl http://10.200.1.1:8080/

# POST 请求
sudo ip netns exec ns1 curl -X POST -H "Content-Type: application/json" \
    -d '{"user":"test"}' http://10.200.1.2:8081/api

# 或运行批量测试
sudo ./run-test.sh
```

### 4. 查看检测结果

```bash
# 实时查看告警
tail -f logs/fast.log

# 查看 HTTP 事件
grep '"event_type":"http"' logs/eve.json | python3 -m json.tool

# 查看所有告警
grep '"event_type":"alert"' logs/eve.json | python3 -m json.tool

# 统计事件类型
grep -o '"event_type":"[^"]*"' logs/eve.json | sort | uniq -c
```

### 5. 停止/清理环境

```bash
# 停止环境
sudo ./stop.sh

# 清理环境（保留日志）
sudo ./cleanup.sh

# 清理环境（包括日志）
sudo ./cleanup.sh --all
```

## 自定义规则

编辑 `rules/test.rules` 添加自定义规则：

```
# 检测 HTTP GET 请求
alert http any any -> any any (msg:"TEST - HTTP GET"; flow:to_server,established; content:"GET"; http_method; sid:1000001; rev:1;)

# 检测特定 URI
alert http any any -> any any (msg:"TEST - Login Request"; flow:to_server,established; content:"/login"; http_uri; sid:1000002; rev:1;)
```

修改规则后重启 Suricata：

```bash
sudo ./stop.sh
sudo ./start.sh
```

## 常见问题

### 网络不通

检查命名空间和网桥是否创建成功：

```bash
ip netns list
ip link show br-test
```

### Suricata 未启动

检查进程和日志：

```bash
pgrep -a suricata
cat logs/suricata.log
```

### 权限问题

确保以 root 权限运行脚本：

```bash
sudo ./start.sh
```

## License

MIT License
