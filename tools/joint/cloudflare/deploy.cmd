@echo off
setlocal
chcp 65001 >nul
cd /d "%~dp0"

where node >nul 2>nul
if errorlevel 1 (
  echo [错误] 未检测到 Node.js，请先安装 Node.js 18+ 后重试。
  pause
  exit /b 1
)

echo === 1. 检查 Cloudflare 登录状态（首次会自动打开浏览器授权） ===
call npx --yes wrangler@4 whoami
if errorlevel 1 (
  echo.
  echo 尚未登录 Cloudflare，正在启动登录...
  call npx --yes wrangler@4 login
  if errorlevel 1 (
    echo [错误] Cloudflare 登录失败。
    pause
    exit /b 1
  )
)

echo.
echo === 2. 部署同盟服务到 Cloudflare Workers + Durable Objects ===
call npx --yes wrangler@4 deploy
if errorlevel 1 (
  echo [错误] 部署失败，请查看上方日志。
  pause
  exit /b 1
)

echo.
echo [完成] 请把上方输出的 https://xxx.workers.dev 改成 wss://xxx.workers.dev
echo 填入游戏「远程同盟 -> 六位房间号 -> 同盟服务地址」，或发给我为你设为默认地址并重新打包。
pause
endlocal
