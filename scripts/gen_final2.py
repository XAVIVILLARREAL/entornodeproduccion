import json
json.dump({
    "command": "python3 -c \"import base64; open('/tmp/sc_new.js','wb').write(base64.b64decode(open('/tmp/sc_b64.txt').read()))\" && CHATWOOT=$(docker ps --filter name=chatwoot-web --format '{{.Names}}' | head -1) && docker cp /tmp/sc_new.js $CHATWOOT:/app/public/erp-bridge/sidecar-bundle.js && wc -c /tmp/sc_new.js && echo DEPLOYED"
}, open('/tmp/final_deploy3.json', 'w'))
