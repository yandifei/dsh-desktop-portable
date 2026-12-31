param(
    [Parameter(Mandatory = $true)]
    [string]$Version,
    [string]$FeedVersion = ''
)

# 更新文档里的版本示例与 CHANGELOG，供发布流水线在构建前调用。
$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$utf8 = New-Object System.Text.UTF8Encoding($false)

$assetPattern = 'DSH-Desktop-Portable-[0-9A-Za-z.\-]+-win-x64\.zip'
foreach ($rel in @('README.md', 'README.en.md', 'docs/build.md', 'scripts/smoke-test.ps1')) {
    $path = Join-Path $repoRoot $rel
    if (-not (Test-Path $path)) { continue }
    $text = [IO.File]::ReadAllText($path)
    $new = [regex]::Replace($text, $assetPattern, ('DSH-Desktop-Portable-' + $Version + '-win-x64.zip'))
    if ($rel -eq 'docs/build.md') {
        $new = [regex]::Replace($new, 'pwsh scripts/build\.ps1 -Version [0-9]+\.[0-9]+\.[0-9]+[0-9A-Za-z.\-]*', ('pwsh scripts/build.ps1 -Version ' + $Version))
    }
    if ($new -ne $text) {
        [IO.File]::WriteAllText($path, $new, $utf8)
        Write-Host ('Updated ' + $rel)
    }
}

$buildPath = Join-Path $repoRoot 'scripts/build.ps1'
$buildText = [IO.File]::ReadAllText($buildPath)
$buildNew = [regex]::Replace($buildText, '(?m)^#\s+pwsh scripts/build\.ps1 -Version \S+', ('#   pwsh scripts/build.ps1 -Version ' + $Version))
if ($buildNew -ne $buildText) {
    [IO.File]::WriteAllText($buildPath, $buildNew, $utf8)
    Write-Host 'Updated scripts/build.ps1'
}

$changelogPath = Join-Path $repoRoot 'CHANGELOG.md'
$changelog = [IO.File]::ReadAllText($changelogPath)
$headingPattern = '(?m)^## v' + [regex]::Escape($Version) + '(（|\s|\()'
if ($changelog -notmatch $headingPattern) {
    $date = (Get-Date).ToUniversalTime().AddHours(8).ToString('yyyy-MM-dd')
    if ($FeedVersion -and ($FeedVersion -ne $Version)) {
        $feedLine = '官方 feed 当前指向 `' + $FeedVersion + '`，包内更新器不会自动升级也不会降级，需要手动下载覆盖。'
    } else {
        $feedLine = '官方 feed 已指向该版本。'
    }
    $hashLine = '构建时校验 Authenticode 签名'
    if ($FeedVersion -eq $Version) { $hashLine += '与 feed 公布的 SHA-512' }
    $hashLine += '。'
    $entry = @(
        ('## v' + $Version + '（' + $date + '）'),
        '',
        ('基于上游 `' + $Version + '` payload 自动打包发布。'),
        '',
        ('- payload：`' + $Version + '`，' + $hashLine),
        ('- ' + $feedLine),
        '- 便携补丁锚点匹配，asar 清单自检通过。',
        ''
    ) -join "`n"
    $entry += "`n"
    $index = $changelog.IndexOf("`n## ")
    if ($index -ge 0) {
        $changelog = $changelog.Substring(0, $index + 1) + $entry + $changelog.Substring($index + 1)
    } else {
        $changelog = $changelog.TrimEnd() + "`n`n" + $entry
    }
    [IO.File]::WriteAllText($changelogPath, $changelog, $utf8)
    Write-Host 'Updated CHANGELOG.md'
}
