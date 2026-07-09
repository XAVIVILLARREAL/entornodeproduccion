#!/bin/bash
# Deploy sidecar-bundle.js to production via HTTP bridge (chunked)
set -e
API="https://mcp-server.xtremediagnostics.com/shell/exec"
KEY="xtreme-god-v3-8f2d9a1b4c"

# Split into 400KB chunks
split -b 400000 dist-sidecar/sidecar-bundle.js /tmp/sc_deploy_part_

# Initialize file on server
python3 -c "
import json, base64
with open('/tmp/sc_deploy_part_aa','rb') as f:
    b64 = base64.b64encode(f.read()).decode()
json.dump({'command': 'echo ' + repr(b64) + ' > /tmp/sc_new.b64'}, open('/tmp/sc_req_0.json','w'))
"

# Send first chunk
curl -s -X POST "$API" -H "X-API-Key: $KEY" -H "Content-Type: application/json" -d @/tmp/sc_req_0.json > /dev/null

# Send remaining chunks
idx=1
for f in /tmp/sc_deploy_part_ab /tmp/sc_deploy_part_ac /tmp/sc_deploy_part_ad /tmp/sc_deploy_part_ae /tmp/sc_deploy_part_af /tmp/sc_deploy_part_ag /tmp/sc_deploy_part_ah /tmp/sc_deploy_part_ai /tmp/sc_deploy_part_aj /tmp/sc_deploy_part_ak /tmp/sc_deploy_part_al; do
    [ -f "$f" ] || continue
    python3 -c "
import json, base64
with open('$f','rb') as f:
    b64 = base64.b64encode(f.read()).decode()
json.dump({'command': 'echo ' + repr(b64) + ' >> /tmp/sc_new.b64'}, open('/tmp/sc_req_$idx.json','w'))
"
    curl -s -X POST "$API" -H "X-API-Key: $KEY" -H "Content-Type: application/json" -d @/tmp/sc_req_$idx.json > /dev/null
    echo "Chunk $idx sent"
    idx=$((idx+1))
done

# Decode and copy to container
python3 -c "
import json
json.dump({'command': 'base64 -d < /tmp/sc_new.b64 > /tmp/sc_new.js && CHATWOOT=\$(docker ps --filter name=chatwoot-web --format \\\"{{.Names}}\\\" | head -1) && docker cp /tmp/sc_new.js \$CHATWOOT:/app/public/erp-bridge/sidecar-bundle.js && echo SIDECAR_DEPLOYED'}, open('/tmp/sc_final.json','w'))
"
curl -s -X POST "$API" -H "X-API-Key: $KEY" -H "Content-Type: application/json" -d @/tmp/sc_final.json

echo "Sidecar deploy complete"
