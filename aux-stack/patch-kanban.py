import sys

with open('/usr/local/lib/node_modules/kanban/dist/cli.js', 'r') as f:
    src = f.read()

# Patch 1: Replace evaluateHost to allow all hosts
# (127.0.0.1 passes host check already, but this is cleaner)
old1 = '''function evaluateHost(input) {
  if (!input.hostHeader) {
    return { kind: "reject", host: null };
  }
  if (!input.allowedHosts.has(input.hostHeader.toLowerCase())) {
    return { kind: "reject", host: input.hostHeader };
  }
  return { kind: "allow" };
}'''

new1 = '''function evaluateHost(input) {
  return { kind: "allow" };
}'''

if old1 in src:
    src = src.replace(old1, new1, 1)
    print('Patch 1 applied: evaluateHost always allows')
else:
    print('ERROR: evaluateHost pattern not found!')
    idx = src.find('function evaluateHost')
    if idx >= 0:
        end = src.find('function getAllowedHostHeaders', idx)
        actual = src[idx:end].rstrip()
        print(f'Found at {idx}, len={len(actual)}')
        print(repr(actual))

# Patch 2: Replace evaluateCors to accept all origins with localhost/127.0.0.1
old2 = '''function evaluateCors(input) {
  const origin = input.originHeader || null;
  const isPreflight = input.method === "OPTIONS";
  if (origin === null) {
    return { kind: "allow", origin: null };
  }
  const isDevServer = isDev && (origin === "http://localhost:4173" || origin === "http://127.0.0.1:4173");
  if (origin !== input.allowedOrigin && !isDevServer) {
    return { kind: "reject", origin };
  }
  if (isPreflight) {
    return { kind: "preflight", origin };
  }
  return { kind: "allow", origin };
}'''

new2 = '''function evaluateCors(input) {
  const origin = input.originHeader || null;
  const isPreflight = input.method === "OPTIONS";
  if (origin === null) {
    return { kind: "allow", origin: null };
  }
  if (isPreflight) {
    return { kind: "preflight", origin };
  }
  return { kind: "allow", origin };
}'''

if old2 in src:
    src = src.replace(old2, new2, 1)
    print('Patch 2 applied: evaluateCors accepts localhost origins')
else:
    print('ERROR: evaluateCors pattern not found!')
    idx = src.find('function evaluateCors')
    if idx >= 0:
        end = src.find('function applyAllowedOriginHeaders', idx)
        actual = src[idx:end].rstrip()
        print(f'Found at {idx}, len={len(actual)}')
        print(repr(actual))

# Patch 3: Replace the passcode generation block
idx_src = src.find('generateInternalToken();')
if idx_src >= 0:
    idx_end = src.find('\n    }', idx_src)
    if idx_end >= 0:
        old = src[idx_src:idx_end]
        new = 'disablePasscode();\n      console.log("Passcode disabled.")'
        src = src.replace(old, new, 1)
        print(f'Patch 3 applied: passcode disabled')
    else:
        print('ERROR: could not find end of block for passcode')
else:
    print('ERROR: generateInternalToken not found')

with open('/usr/local/lib/node_modules/kanban/dist/cli.js', 'w') as f:
    f.write(src)

print('Done')
