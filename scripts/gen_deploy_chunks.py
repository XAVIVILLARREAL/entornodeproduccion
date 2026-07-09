import json, os, base64
chunks = sorted([f for f in os.listdir('/tmp') if f.startswith('sc_b64_')])
print(f'Found {len(chunks)} chunks')
for i, chunk in enumerate(chunks):
    b64 = open(f'/tmp/{chunk}').read().strip()
    cmd = 'echo ' + repr(b64)
    if i == 0:
        cmd += ' > /tmp/sc_new.b64'
    else:
        cmd += ' >> /tmp/sc_new.b64'
    json.dump({'command': cmd}, open(f'/tmp/sc_req_{i}.json', 'w'))
print('Done generating chunk requests')
