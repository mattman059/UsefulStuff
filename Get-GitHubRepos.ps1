$token = "SECRET_PAT_TOKEN"
$headers = @{ Authorization = "token $token" }
$backupPath = "PATH_TO_BACKUP"
$totalKB = 0
$page = 1

# Create the backup directory if it doesn't exist
if (-not (Test-Path $backupPath)) {
    New-Item -ItemType Directory -Path $backupPath | Out-Null
    Write-Host "Created $backupPath"
}

do {
    $repos = Invoke-RestMethod -Uri "https://api.github.com/user/repos?per_page=100&page=$page&type=all" -Headers $headers
    foreach ($repo in $repos) {
        $totalKB += $repo.size
        $destPath = Join-Path $backupPath $repo.name

        # Inject PAT into clone URL
        $cloneUrl = $repo.clone_url -replace "https://", "https://$token@"

        if (Test-Path $destPath) {
            Write-Host "[$($repo.name)] Already exists, skipping..." -ForegroundColor Yellow
        } else {
            Write-Host "[$($repo.name)] Cloning ($($repo.size) KB)..." -ForegroundColor Cyan
            git clone $cloneUrl $destPath
        }
    }
    $page++
} while ($repos.Count -eq 100)

Write-Host "`nDone. Total estimated size: $([math]::Round($totalKB / 1024, 2)) MB" -ForegroundColor Green

Write-Host "Cleaning remote URLs" -ForegroundColor Red
Get-ChildItem -Path $backupPath -Directory | ForEach-Object {
    $gitConfig = Join-Path $_.FullName ".git\config"
    if (Test-Path $gitConfig) {
        (Get-Content $gitConfig) -replace "https://$token@", "https://" | Set-Content $gitConfig
        Write-Host "[$($_.Name)] Sanitized remote URL" -ForegroundColor DarkGray
    }
}
