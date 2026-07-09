# Install everything automatically from this session
$cf = "C:\Users\javir\.local\bin\cloudflared.exe"
$mutagen = "C:\Users\javir\.local\bin\mutagen.exe"

# 1. Kill old processes
Write-Output "=== Limpiando ==="
taskkill /F /IM cloudflared.exe 2>$null
& $mutagen sync terminate vs-code-proyectos 2>$null
& $mutagen daemon stop 2>$null

# 2. Create config dir
mkdir C:\Users\javir\.config\mutagen-start -Force 2>$null

# 3. Create startup script for proxy (VBS)
$vbsPath = "C:\Users\javir\.config\mutagen-start\start-proxy.vbs"
@"
Set WshShell = CreateObject("WScript.Shell")
WshShell.Run chr(34) & "$cf" & chr(34) & " access tcp --hostname mutagen.xtremediagnostics.com --url localhost:2222 --service-token-id 5ca7d1c8-37f0-4630-9111-a3789e709ee2 --service-token-secret 738f098d7316957bdf818a18f60bb16b430c688a4fb4264813bec9e50baac1b5", 0, False
"@ | Set-Content $vbsPath -Force
Write-Output "VBS creado: $vbsPath"

# 4. Create post-login batch
$batPath = "C:\Users\javir\.config\mutagen-start\post-login.bat"
@"
@echo off
"$mutagen" daemon start 2>nul
"$mutagen" sync create "C:\Users\javir\vs-code-proyectos" "root@localhost:2222:/vs-code-proyectos" --name vs-code-proyectos --mode two-way-resolved --max-entry-count 100000 --ignore-vcs --ignore node_modules --ignore .git --ignore target --ignore .next --ignore .nuxt --ignore dist --ignore build --ignore __pycache__ --ignore .pytest_cache --ignore .venv --ignore vendor --ignore .terraform --ignore .serverless --ignore .wrangler/artifacts --paused 2>nul
"$mutagen" sync resume vs-code-proyectos 2>nul
"@ | Set-Content $batPath -Force
Write-Output "Batch creado: $batPath"

# 5. Create scheduled tasks
Write-Output "`n=== Creando tareas programadas ==="
schtasks /create /tn "Mutagen-Cloudflare-Proxy" /tr "wscript.exe //B $vbsPath" /sc ONSTART /delay 0000:15 /f /ru SYSTEM /rl HIGHEST 2>&1
schtasks /create /tn "Mutagen-Sync-Daemon" /tr "$batPath" /sc ONLOGON /delay 0000:30 /f /rl HIGHEST 2>&1

# 6. Start proxy now (via scheduled task)
Write-Output "`n=== Iniciando proxy Cloudflare ==="
schtasks /run /tn "Mutagen-Cloudflare-Proxy" 2>&1
Start-Sleep 5
$portCheck = netstat -ano | findstr :2222
if ($portCheck) {
    Write-Output "Proxy en linea!"
} else {
    Write-Output "Proxy no responde en :2222 - iniciando manual..."
    Start-Process -NoNewWindow -FilePath $cf -ArgumentList "access tcp --hostname mutagen.xtremediagnostics.com --url localhost:2222 --service-token-id 5ca7d1c8-37f0-4630-9111-a3789e709ee2 --service-token-secret 738f098d7316957bdf818a18f60bb16b430c688a4fb4264813bec9e50baac1b5"
    Start-Sleep 3
    netstat -ano | findstr :2222
}

# 7. Start Mutagen daemon
Write-Output "`n=== Iniciando Mutagen daemon ==="
& $mutagen daemon start 2>$null
Start-Sleep 2

# 8. Create sync session
Write-Output "`n=== Creando sesion de sincronizacion ==="
$result = & $mutagen sync create "C:\Users\javir\vs-code-proyectos" "root@localhost:2222:/vs-code-proyectos" --name vs-code-proyectos --mode two-way-resolved --max-entry-count 100000 --ignore-vcs --ignore node_modules --ignore .git --ignore target --ignore .next --ignore .nuxt --ignore dist --ignore build --ignore __pycache__ --ignore .pytest_cache --ignore .venv --ignore vendor --ignore .terraform --ignore .serverless --ignore .wrangler/artifacts 2>&1
Write-Output $result

# 9. Verify
Write-Output "`n=== Verificando estado ==="
Start-Sleep 5
& $mutagen sync list

Write-Output "`n=== INSTALACION COMPLETA ==="
Write-Output "La sincronizacion es automatica:"
Write-Output "- Proxy Cloudflare inicia al encender la laptop"
Write-Output "- Mutagen daemon inicia al iniciar sesion"
Write-Output "- Los cambios se sincronizan bidireccionalmente"
Write-Output "- Se reanuda solo cuando la laptop vuelve"
