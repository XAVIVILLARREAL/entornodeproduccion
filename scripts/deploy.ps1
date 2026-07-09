Set-Location "c:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI"
git add -A
git commit -m "fix: Eliminar cotizaciones 401 - RLS policies + fetchDB x-app-secret removido"
git push
wrangler pages deploy dist --project-name=erp-before-ai