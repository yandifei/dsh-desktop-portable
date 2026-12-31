param(
    [Parameter(Mandatory = $true)]
    [string]$Version
)

# 发布成功后关闭对应版本的失败 issue。
$ErrorActionPreference = 'Stop'
$title = '上游 ' + $Version + ' 便携流水线失败'
$issues = @()
try {
    $raw = gh issue list --state open --label upstream-failure --limit 100 --json number,title 2>$null
    if ($raw) { $issues = @($raw | ConvertFrom-Json) }
} catch { }
foreach ($issue in ($issues | Where-Object { $_.title -eq $title })) {
    gh issue comment $issue.number --body ('已在自动发布流水线中成功构建并发布 v' + $Version + '。')
    gh issue close $issue.number
    Write-Host ('Resolved issue #' + $issue.number)
}
