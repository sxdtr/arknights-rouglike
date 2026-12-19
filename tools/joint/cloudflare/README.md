# Cloudflare Workers 同盟服务（免公网 IP / 免内网穿透）

将「联合行动：破阵」协议 `110` 的 WebSocket 中继托管到 **Cloudflare Workers + SQLite Durable Objects**，无需购买公网 IP、无需端口转发或 FRP。部署后会获得一个自带 TLS 的 `wss://<子域>.workers.dev` 地址，Windows、Android 与 HTTPS 网页版均可直接使用。

## 文件说明

- `src/index.js`：与 [relay.py](../relay.py) 协议 `110` 完全兼容的 Durable Object 实现（使用 WebSocket Hibernation API，空闲不消耗持续计费时间）。
- `wrangler.jsonc`：Cloudflare Workers 配置文件，使用免费版支持的 SQLite Durable Object（`new_sqlite_classes`），默认最大房间数 `MAX_ROOMS = 32`。
- `deploy.cmd`：Windows 一键登录并部署脚本（依赖 Node.js 18+）。

## 一键部署步骤

1. 准备一个免费的 [Cloudflare](https://dash.cloudflare.com/) 账号（无需绑卡；如首次使用 Workers，可在控制台确认启用 `*.workers.dev` 子域）。
2. 双击运行本目录下的 **`deploy.cmd`**（或在终端进入本目录执行 `npx --yes wrangler@4 login` 后运行 `npx --yes wrangler@4 deploy`）。
3. 首次运行会自动打开浏览器完成 Cloudflare 授权。
4. 部署完成后终端会打印一个地址，例如：
   ```text
   https://afterlight-joint-relay.<你的子域>.workers.dev
   ```
   浏览器打开该地址应看到如下 JSON：
   ```json
   {"service":"afterlight-joint-relay","version":110,"rooms":0,"maxRooms":32}
   ```

## 在游戏中测试

将地址中的 `https://` 改为 `wss://`（例如 `wss://afterlight-joint-relay.<你的子域>.workers.dev`），填入游戏：

`模式终端 → 联合行动 → 同盟模拟 → 远程同盟 → 六位房间号 → 同盟服务地址`

房主建房后会生成 6 位数字密钥，位于不同 Wi-Fi（或 4G/5G）的队友填入相同地址与 6 位密钥即可联机。

## 后续设为客户端默认地址

拿到你的 `wss://...workers.dev` 地址后，发回给我即可将它设为客户端默认地址（仍保留修改入口），这样玩家只需输入 6 位房间码即可开房/入房。

## 说明与限制

- **免费额度**：SQLite Durable Objects 与 WebSocket Hibernation 在 Cloudflare Workers 免费计划下可用，足以支撑小规模日常联机；若后续玩家增多，可在 Cloudflare 控制台查看 Durable Objects 请求量。
- **延迟**：Cloudflare 免费边缘节点位于海外，国内直连延迟通常在 80–200 ms 左右；如果需要国内/香港极低延迟，建议改用国内/香港轻量服务器运行 `tools/joint/relay.py`。
- **协议兼容**：当前版本仅兼容 **v1.0.10（协议 `110`）**，与 v1.0.9（协议 `109`）不互通。
