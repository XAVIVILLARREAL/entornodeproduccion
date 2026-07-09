Write-Host "=== TEST SIMPLE ==="
try {
    $result = Invoke-WebRequest -Uri "https://full-supabase.xtremediagnostics.com" -TimeoutSec 15 -UseBasicParsing
    Write-Host "Status: $($result.StatusCode)"
    Write-Host "Content: $($result.Content.Substring(0, [Math]::Min(200, $result.Content.Length)))"
} catch {
    Write-Host "Error: $($_.Exception.Message)"
}