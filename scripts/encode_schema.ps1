$bytes = [System.IO.File]::ReadAllBytes("C:\Users\javir\vs-code-proyectos\ERP-BEFORE-AI\scripts\001_nexus_okr_schema.sql")
$b64 = [System.Convert]::ToBase64String($bytes)
Set-Content -Path "C:\Users\javir\vs-code-proyectos\ERP-BEFORE-AI\scripts\001_nexus_okr_schema.b64" -Value $b64