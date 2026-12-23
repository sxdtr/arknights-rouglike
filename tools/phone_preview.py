"""Serve just the exported game. No third-party packages or elevated access."""
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from ipaddress import ip_address, ip_network
from pathlib import Path
import argparse
import os
import shutil
import socket
import sys

LOCAL = tuple(ip_network(cidr) for cidr in (
    "127.0.0.0/8", "10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16"
))
TYPES = {
    ".html": "text/html; charset=utf-8", ".js": "text/javascript; charset=utf-8",
    ".json": "application/manifest+json", ".png": "image/png",
    ".wasm": "application/wasm", ".pck": "application/octet-stream",
}
HERE = Path(__file__).resolve().parent
WEB = HERE / "web" if (HERE / "web").is_dir() else HERE.parent / "build" / "web"


def private(address):
    return any(ip_address(address) in subnet for subnet in LOCAL)


class GameServer(ThreadingHTTPServer):
    def verify_request(self, request, client_address):
        return private(client_address[0])


class GameFiles(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_HEAD(self):
        self.serve(False)

    def do_GET(self):
        self.serve(True)

    def serve(self, send_body):
        url = self.path.partition("?")[0]
        file = self.server.assets.get("/index.html" if url == "/" else url)
        if not file:
            self.send_error(404)
            return
        with file.open("rb") as asset:
            self.send_response(200)
            self.send_header("Content-Type", TYPES[file.suffix])
            self.send_header("Content-Length", str(os.fstat(asset.fileno()).st_size))
            self.send_header("X-Content-Type-Options", "nosniff")
            self.send_header("Cache-Control", "no-cache")
            self.end_headers()
            if send_body:
                try:
                    shutil.copyfileobj(asset, self.wfile)
                except (BrokenPipeError, ConnectionResetError):
                    pass


def main():
    parser = argparse.ArgumentParser(description="陷阵协议 · 网页版")
    parser.add_argument("--lan", action="store_true", help="在自己的可信局域网内供手机打开")
    parser.add_argument("--open", action="store_true", help="启动后在本机默认浏览器打开游戏")
    parser.add_argument("--port", type=int, default=8765)
    args = parser.parse_args()
    if not all((WEB / ("index." + ext)).is_file() for ext in ("html", "pck", "js", "wasm")):
        sys.exit("未找到完整的网页文件。请先解压整个压缩包，保留 web 目录。")
    addresses = ["127.0.0.1"]
    if args.lan:
        addresses = sorted({info[4][0] for info in socket.getaddrinfo(
            socket.gethostname(), None, socket.AF_INET, socket.SOCK_STREAM)
            if private(info[4][0]) and not ip_address(info[4][0]).is_loopback})
        if not addresses:
            sys.exit("未找到局域网地址。请让电脑与手机连入同一个家庭网络后重试。")
    with GameServer(("0.0.0.0" if args.lan else "127.0.0.1", args.port), GameFiles) as server:
        server.assets = {"/" + f.name: f for f in WEB.glob("index.*")
                         if f.suffix in TYPES and f.is_file() and not f.is_symlink()}
        print("明日方舟 · 陷阵协议   /   网页版", flush=True)
        if args.lan:
            print("请在同一可信 Wi-Fi 下用手机浏览器打开下方地址，横屏游玩。")
        for address in addresses:
            print(f"    http://{address}:{server.server_port}/", flush=True)
        if args.open:
            import webbrowser
            try:
                webbrowser.open(f"http://127.0.0.1:{server.server_port}/")
            except (OSError, webbrowser.Error):
                print("请用浏览器打开上方地址。", flush=True)
        print("游玩时保持此窗口打开。按 Ctrl+C 或关闭窗口即可停止分享。", flush=True)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass


if __name__ == "__main__":
    try:
        main()
    except OSError as error:
        sys.exit(f"启动失败，请检查网络和端口是否可用。{error}")
