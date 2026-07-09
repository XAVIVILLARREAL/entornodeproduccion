$headers = @{
    "X-API-Key" = "xtreme-god-v3-8f2d9a1b4c"
}

# Simple command - just docker ps
$cmd = [System.Web.HttpUtility]::UrlEncode("docker ps")
$url = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=$cmd"
$response = Invoke-RestMethod -Uri $url -Headers $headers
Write-Output $response