# Codex 模型提供商三路切换脚本
$configPath = "$env:USERPROFILE\.codex\config.toml"

if (-not (Test-Path $configPath)) {
    Write-Host "[错误] 找不到配置文件: $configPath" -ForegroundColor Red
    pause; exit 1
}

$config = Get-Content $configPath -Raw -Encoding UTF8

# 解析当前 provider（取第一个匹配）
$currentProvider = ($config -split "`n" | Where-Object { $_ -match '^model_provider\s*=' } | Select-Object -First 1) -replace '.*=\s*"([^"]+)".*', '$1'
$currentModel = ($config -split "`n" | Where-Object { $_ -match '^model\s*=' } | Select-Object -First 1) -replace '.*=\s*"([^"]+)".*', '$1'

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Codex 模型提供商切换" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "当前: $currentProvider ($currentModel)" -ForegroundColor Yellow
Write-Host ""

Write-Host "[1] OpenAI 账号登录  (gpt-5.5)    - 内置，无需额外操作" -ForegroundColor Green
Write-Host "[2] DeepSeek 本地代理 (deepseek-v4-pro) - 需先运行 start.ps1" -ForegroundColor Blue
Write-Host "[3] ChatGPT 中转站   (gpt-5.5)    - 需设置 OPENAI_API_KEY" -ForegroundColor Magenta
Write-Host ""
$choice = Read-Host "请选择 (1/2/3)"

switch ($choice) {
    "1" {
        $newProvider = "openai"
        $newModel    = "gpt-5.5"
        $newReview   = "gpt-5.4"
        $newEffort   = "medium"
        $newContext  = "# model_context_window = 1000000"
        $newCompact  = "# model_auto_compact_token_limit = 900000"
        $label       = "OpenAI 账号登录"
    }
    "2" {
        $newProvider = "deepseek-relay"
        $newModel    = "deepseek-v4-pro"
        $newReview   = "deepseek-v4-flash"
        $newEffort   = "xhigh"
        $newContext  = "model_context_window = 1000000"
        $newCompact  = "model_auto_compact_token_limit = 900000"
        $label       = "DeepSeek 本地代理"
    }
    "3" {
        $newProvider = "chatgpt-proxy"
        $newModel    = "gpt-5.5"
        $newReview   = "gpt-5.4"
        $newEffort   = "medium"
        $newContext  = "# model_context_window = 1000000"
        $newCompact  = "# model_auto_compact_token_limit = 900000"
        $label       = "ChatGPT 中转站"
    }
    default {
        Write-Host "无效选择，退出。" -ForegroundColor Red
        pause; exit 1
    }
}

# 逐行处理：替换首次出现，删除重复行
$lines = $config -split "`n"
$newLines = @()
$providerReplaced = $false
$modelReplaced = $false
$reviewReplaced = $false
$effortReplaced = $false
$contextReplaced = $false
$compactReplaced = $false

foreach ($line in $lines) {
    $trimmed = $line.TrimStart()
    if ($trimmed -match '^model_provider\s*=') {
        if (-not $providerReplaced) {
            $newLines += "model_provider = `"$newProvider`""
            $providerReplaced = $true
        }
    }
    elseif ($trimmed -match '^model\s*=' -and $trimmed -notmatch 'model_provider|model_reasoning|model_context|model_auto') {
        if (-not $modelReplaced) {
            $newLines += "model = `"$newModel`""
            $modelReplaced = $true
        }
    }
    elseif ($trimmed -match '^review_model\s*=') {
        if (-not $reviewReplaced) {
            $newLines += "review_model = `"$newReview`""
            $reviewReplaced = $true
        }
    }
    elseif ($trimmed -match '^model_reasoning_effort\s*=') {
        if (-not $effortReplaced) {
            $newLines += "model_reasoning_effort = `"$newEffort`""
            $effortReplaced = $true
        }
    }
    elseif ($trimmed -match '^#?\s*model_context_window\s*=') {
        if (-not $contextReplaced) {
            $newLines += $newContext
            $contextReplaced = $true
        }
    }
    elseif ($trimmed -match '^#?\s*model_auto_compact_token_limit\s*=') {
        if (-not $compactReplaced) {
            $newLines += $newCompact
            $compactReplaced = $true
        }
    }
    else {
        $newLines += $line
    }
}

$newConfig = $newLines -join "`n"
[System.IO.File]::WriteAllText($configPath, $newConfig, [System.Text.UTF8Encoding]::new($false))

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  已切换至: $label ($newModel)" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan

if ($choice -eq "2") {
    Write-Host "  提醒: 请确保已运行 start.ps1 启动本地代理" -ForegroundColor Yellow
}
if ($choice -eq "3") {
    Write-Host "  提醒: 请确保已设置 OPENAI_API_KEY 环境变量" -ForegroundColor Yellow
}
Write-Host "  请重启 Codex 桌面端使其生效。" -ForegroundColor Yellow
pause
