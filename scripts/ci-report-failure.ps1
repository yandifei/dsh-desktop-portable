param(
    [string]$Version = 'unknown',
    [string]$RunUrl = ''
)

# 流水线失败时创建或复用 issue，提醒维护者更新补丁锚点。
$ErrorActionPreference = 'Stop'
$title = '上游 ' + $Version + ' 便携流水线失败'
$label = 'upstream-failure'

try { gh label create $label --color d93f0b --description 'Upstream release failed the portable pipeline' --force 2>$null | Out-Null } catch { }

$issues = @()
try {
    $raw = gh issue list --state open --label $label --limit 100 --json number,title 2>$null
    if ($raw) { $issues = @($raw | ConvertFrom-Json) }
} catch { }
$existing = $issues | Where-Object { $_.title -eq $title } | Select-Object -First 1
if ($existing) {
    Write-Host ('Issue already open: #' + $existing.number)
    exit 0
}

$body = @"
自动发布流水线在构建或发布上游 $Version 的便携包时失败。

- 运行记录：$RunUrl
- 上游版本：$Version
- 可能原因：补丁锚点不匹配、校验失败或启动自检失败

请检查 scripts/patch-asar.js 的补丁锚点是否仍然匹配新的 payload；修复并推送到 main 后，下一次定时流水线会自动重试并发布。
"@
gh issue create --title $title --body $body --label $label
