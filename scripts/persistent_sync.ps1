# Configurar mutagen daemon y sync persistente
$MUTAGEN = "C:\Users\javir\.local\bin\mutagen.exe"
$ALPHA = "C:\Users\javir\vs-code-proyectos"
$BETA = "root@localhost:2222:/vs-code-proyectos"
$SESSION = "vs-code-proyectos"

Write-Output "=== LIMPIANDO SESIONES ANTERIORES ==="
& $MUTAGEN sync terminate $SESSION 2>$null
& $MUTAGEN daemon stop 2>$null
Start-Sleep 2

Write-Output "=== INICIANDO MUTAGEN DAEMON ==="
& $MUTAGEN daemon start
Start-Sleep 2

Write-Output "`n=== CREANDO SESION DE SINCRONIZACION ==="
& $MUTAGEN sync create "$ALPHA" "$BETA" `
    --name $SESSION `
    --mode two-way-resolved `
    --max-entry-count 100000 `
    --ignore-vcs `
    --ignore node_modules `
    --ignore .git `
    --ignore target `
    --ignore .next `
    --ignore .nuxt `
    --ignore dist `
    --ignore build `
    --ignore __pycache__ `
    --ignore .pytest_cache `
    --ignore .venv `
    --ignore vendor `
    --ignore .terraform `
    --ignore .serverless `
    --ignore .wrangler/artifacts

if ($LASTEXITCODE -eq 0) {
    Write-Output "`n✅ SESION CREADA EXITOSAMENTE"
} else {
    Write-Output "`n⚠️  ERROR DIRECTO, INTENTANDO VIA MUTAGEN.YML"
    & $MUTAGEN project start --project-file C:\Users\javir\vs-code-proyectos\ERP-BEFORE-AI\mutagen.yml
}

Write-Output "`n=== ESTADO DE SINCRONIZACION ==="
Start-Sleep 3
& $MUTAGEN sync list

Write-Output "`n✅ LISTO - La sesion es persistente"
Write-Output "   El daemon se reanuda automaticamente"
Write-Output "   El proxy Cloudflare debe estar activo (localhost:2222)"
