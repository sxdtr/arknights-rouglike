# 同盟服务（联合行动：破阵 v1.0.10）

为「远程同盟 · 六位房间号」提供内存房间目录与 WebSocket 中继。只有房主客户端运行地牢模拟，服务端只负责分配席位（P1–P4）与转发报文。

## Windows 免安装启动

双击或运行 `start.cmd`（使用自带 `runtime\python.exe` 与 `joint-relay.pyz`，无需额外安装 Python 或依赖）：

```cmd
start.cmd
start.cmd --bind 0.0.0.0 --port 27873 --rooms 32
```

## Linux / macOS / 源码运行

需要 Python 3.11+ 与 `websockets==17.4`（见 `requirements.txt`）：

```sh
./start.sh
# 或
python3 relay.py --bind 0.0.0.0 --port 27873 --rooms 32
```

## 参数说明

| 参数 | 默认值 | 说明 |
| --- | --- | --- |
| `--bind` | `0.0.0.0` | 监听网卡地址 |
| `--port` | `27873` | 监听端口 |
| `--rooms` | `32` | 最大并发房间数（1–512） |
| `--cert` / `--key` | 无 | 成对传入 PEM 证书链与私钥以开启 `wss://` |

## 玩家连接方式

- 所有玩家选择「远程同盟」→「六位房间号」，填写**同一可访问的服务地址**（如 `ws://你的公网IP或域名:27873` 或 `wss://域名:27873`）。
- 房主建房后把六位数字密钥发给队友，队友填入地址和密钥即可加入。
- 若玩家使用 HTTPS 网页版，服务端需开启 `wss://`（或经反向代理终止 TLS）。
- 本包内包含 `websockets` 的许可证 `websockets-LICENSE.txt` 及内置 Python 许可证 `runtime\LICENSE.txt`。
