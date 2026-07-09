# Fix DELETE to PATCH in CotizacionesApp.tsx for soft delete
$filePath = "c:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/src/apps/Cotizaciones/CotizacionesApp.tsx"
$content = Get-Content $filePath -Raw

# Pattern 1: handleDeleteQuote (line ~1098)
$pattern1 = "method: 'DELETE'\s*\}\);\s*if \(!res\.ok\)"
$replacement1 = "method: 'PATCH',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ deleted_at: new Date().toISOString() })
          });
          if (!res.ok)"

# Pattern 2: Inline delete in history cards (line ~1930)
$pattern2 = "\{ method: 'DELETE' \}"
$replacement2 = "{ method: 'PATCH', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ deleted_at: new Date().toISOString() }) }"

$content = $content -replace $pattern1, $replacement1
$content = $content -replace $pattern2, $replacement2

Set-Content -Path $filePath -Value $content -NoNewline
Write-Host "Soft delete applied successfully"