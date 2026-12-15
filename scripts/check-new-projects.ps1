# check-new-projects.ps1
# Stop hook: detects project directories in E:\projects not yet listed in CLAUDE.md
# Outputs a JSON systemMessage if new projects are found, exits 0 silently otherwise.

$projectsRoot = "E:\projects"
$claudeMd = Join-Path $projectsRoot "CLAUDE.md"

# Skip directories that are not real projects
$excludeDirs = @("scripts", ".git", ".claude", "node_modules")

if (-not (Test-Path $claudeMd)) { exit 0 }

$content = Get-Content $claudeMd -Raw -ErrorAction SilentlyContinue
if (-not $content) { exit 0 }

$dirs = Get-ChildItem $projectsRoot -Directory -ErrorAction SilentlyContinue |
        Where-Object { $excludeDirs -notcontains $_.Name } |
        Select-Object -ExpandProperty Name

$newDirs = $dirs | Where-Object { $content -notmatch [regex]::Escape($_) }

if ($newDirs) {
    $list = $newDirs -join ", "
    @{ systemMessage = "[projects/CLAUDE.md] 检测到新项目目录：$list — 请在本会话中更新 E:\projects\CLAUDE.md 的项目列表" } |
        ConvertTo-Json -Compress
}
