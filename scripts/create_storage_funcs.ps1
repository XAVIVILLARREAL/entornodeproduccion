$ErrorActionPreference = "Continue"
$sql = @"
CREATE OR REPLACE FUNCTION storage.filename(name text) RETURNS text
LANGUAGE plpgsql IMMUTABLE AS
`$func`
BEGIN
  RETURN split_part(name, '/', array_upper(string_to_array(name, '/'), 1));
END;
`$func`;

CREATE OR REPLACE FUNCTION storage.foldername(name text) RETURNS text
LANGUAGE plpgsql IMMUTABLE AS
`$func`
DECLARE
  parts text[];
  fname text;
  pos int;
BEGIN
  parts := string_to_array(name, '/');
  fname := parts[array_upper(parts, 1)];
  pos := array_position(parts, fname);
  IF pos > 1 THEN
    RETURN array_to_string(parts[1:pos-1], '/');
  ELSE
    RETURN NULL;
  END IF;
END;
`$func`;

CREATE OR REPLACE FUNCTION storage.extension(name text) RETURNS text
LANGUAGE plpgsql IMMUTABLE AS
`$func`
BEGIN
  RETURN split_part(reverse(split_part(name, '.', 1)), '/', 1);
END;
`$func`;

NOTIFY pgrst, 'reload schema';
"@

$b64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($sql))
$decoded = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($b64))

$uri = "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=" + [System.Web.HttpUtility]::UrlEncode("echo '$decoded' | docker exec supabase-full-db-motor psql -U postgres -d postgres")
$headers = @{"X-API-Key"="xtreme-god-v3-8f2d9a1b4c"}

try {
    $response = Invoke-WebRequest -Uri $uri -Headers $headers -UseBasicParsing
    Write-Host "Response: $($response.StatusCode)"
    Write-Host "Content: $($response.Content)"
} catch {
    Write-Host "Error: $($_.Exception.Message)"
}