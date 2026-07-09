#!/bin/bash
# Script para enviar SQL al servidor de marketing_db

# Read base64 content
B64_CONTENT=$(cat /c/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/scripts/marketing_db_setup.b64)

# URL encode the content (simplified - we'll send as-is and decode server-side)
ENCODED_CONTENT=$(echo "$B64_CONTENT" | tr -d '\n' | sed 's/+/%2B/g' | sed 's/\//%2F/g' | sed 's/=/%3D/g')

# Send to server
curl -k "https://mcp-server.xtremediagnostics.com/shell/exec?cmd=echo%20%27${ENCODED_CONTENT}%27%20%7C%20base64%20-d%20%3E%20%2Ftmp%2Fmarketing_setup.sql%20%26%26%20docker%20exec%20-i%20marketing_db%20psql%20-U%20postgres%20-d%20postgres%20-f%20%2Ftmp%2Fmarketing_setup.sql" -H "X-API-Key: xtreme-god-v3-8f2d9a1b4c"