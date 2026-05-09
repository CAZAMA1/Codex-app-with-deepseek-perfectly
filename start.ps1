# 一键启动 Codex + DeepSeek 全部服务
# 双击此文件或在 PowerShell 中运行

$apiKey = [Environment]::GetEnvironmentVariable("DEEPSEEK_API_KEY", "User")
if (-not $apiKey) {
    Write-Host "[错误] 未找到 DEEPSEEK_API_KEY 用户环境变量" -ForegroundColor Red
    Write-Host "请先运行: [Environment]::SetEnvironmentVariable('DEEPSEEK_API_KEY', '你的Key', 'User')"
    pause
    exit 1
}

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Codex + DeepSeek V4 服务启动中..." -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# 启动 codex-relay (协议翻译)
Write-Host "[1/2] 启动 codex-relay (端口 4446)..." -ForegroundColor Green
$env:CODEX_RELAY_UPSTREAM = "https://api.deepseek.com/v1"
$env:CODEX_RELAY_API_KEY = $apiKey
$env:CODEX_RELAY_PORT = "4446"

$relayJob = Start-Job -Name "codex-relay" -ScriptBlock {
    $env:CODEX_RELAY_UPSTREAM = $using:env:CODEX_RELAY_UPSTREAM
    $env:CODEX_RELAY_API_KEY = $using:env:CODEX_RELAY_API_KEY
    $env:CODEX_RELAY_PORT = "4446"
    codex-relay 2>&1 | Out-File "$env:TEMP\codex-relay.log"
}

Start-Sleep -Seconds 2
Write-Host "  -> relay 已启动" -ForegroundColor Gray

# 启动模型代理
Write-Host "[2/2] 启动模型代理 (端口 4445)..." -ForegroundColor Green
$proxyJob = Start-Job -Name "model-proxy" -ScriptBlock {
    param($scriptDir)
    python "$scriptDir\model-proxy.py" 2>&1 | Out-File "$env:TEMP\codex-proxy.log"
} -ArgumentList $scriptDir

Start-Sleep -Seconds 1
Write-Host "  -> 代理已启动" -ForegroundColor Gray

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  全部就绪！可以打开 Codex 桌面端了" -ForegroundColor Cyan
Write-Host "  按任意键停止所有服务..." -ForegroundColor Yellow
Write-Host "========================================" -ForegroundColor Cyan

$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")

Write-Host ""
Write-Host "正在停止服务..." -ForegroundColor Yellow

Stop-Job -Name "codex-relay" -ErrorAction SilentlyContinue
Remove-Job -Name "codex-relay" -ErrorAction SilentlyContinue
Stop-Job -Name "model-proxy" -ErrorAction SilentlyContinue
Remove-Job -Name "model-proxy" -ErrorAction SilentlyContinue

Write-Host "已停止，可以关闭此窗口。" -ForegroundColor Green