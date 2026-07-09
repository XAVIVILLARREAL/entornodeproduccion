# ERP DOCKER STACK - Skill Deploy Script
# Deploy automático a Cloudflare Pages y Github (Docker version)
# Autor: Sistema Multi-Agente Juan
# Ultima actualizacion: 27/05/2026
# Nota: Para verificación post-deploy, se recomienda usar Chrome DevTools (CDP) en lugar de Playwright.

Set-Location "C:/Users/javir/vs-code-proyectos/ERP-CRM-docker"

Write-Host "=== ERP DOCKER STACK - SKILL DEPLOY ===" -ForegroundColor Cyan
Write-Host "Timestamp Mexico (UTC-6): $(Get-Date -Format 'dd/MM/yyyy HH:mm:ss')" -ForegroundColor Gray

# Paso 1: npm run build (actualiza timestamp Mexico)
Write-Host "`n[1/4] Ejecutando npm run build..." -ForegroundColor Yellow
npm run build
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: npm run build falló" -ForegroundColor Red
    exit 1
}
Write-Host "Build PASS" -ForegroundColor Green

# Paso 2: Git add + commit
Write-Host "`n[2/4] Leyendo commit_message.txt..." -ForegroundColor Yellow
$commitMsg = Get-Content "commit_message.txt" -Raw
if ([string]::IsNullOrWhiteSpace($commitMsg)) {
    Write-Host "ERROR: commit_message.txt esta vacio" -ForegroundColor Red
    exit 1
}

Write-Host "`n[3/4] Git add, commit y push a ERP-DOCKER-DEPLOY..." -ForegroundColor Yellow
git add -A
git commit -m $commitMsg
git push

if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Git push falló" -ForegroundColor Red
    exit 1
}
Write-Host "Git push PASS" -ForegroundColor Green

# Paso 4: Wrangler deploy
Write-Host "`n[4/4] Deploying a Cloudflare Pages..." -ForegroundColor Yellow
npx wrangler pages deploy dist --project-name=erp-docker-stack --branch=main

if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Wrangler deploy falló" -ForegroundColor Red
    exit 1
}

Write-Host "`n=== DEPLOY COMPLETADO ===" -ForegroundColor Green
Write-Host "URL Tunnel: https://erp-local.xtremediagnostics.com" -ForegroundColor Cyan
Write-Host "URL Pages: https://production.erp-docker-stack.pages.dev" -ForegroundColor Gray
