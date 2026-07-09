#!/usr/bin/env python3
"""Add explicit DNS to services in docker-compose.yml to bypass broken Tailscale MagicDNS."""
import re
import sys

path = r"C:\Users\javir\vs-code-proyectos\ERP-CHATWOOT-OFFICIAL\docker-compose.yml"

with open(path, "r", encoding="utf-8") as f:
    text = f.read()

# Services that have image: (and need DNS for ghcr.io pulls)
# Skip those with build: (no image pull)
lines = text.split("\n")
out = []
i = 0
n = len(lines)

# Find service blocks: top-level key at indent 2 with colon, then content at indent >= 4
service_starts = []
for idx, line in enumerate(lines):
    m = re.match(r"^  ([a-z][a-z0-9-]*):\s*$", line)
    if m and not m.group(1).endswith(":"):
        # Check if next non-empty line is indented
        for j in range(idx + 1, min(idx + 5, n)):
            if lines[j].strip() == "":
                continue
            if lines[j].startswith("    "):
                service_starts.append((idx, m.group(1)))
            break

# Process each service: if it has `image:` and no `dns:`, insert dns block
processed = text
offset_adjust = 0
# We do it on the full text using regex to be safe
# Pattern: a service block "  name:\n" followed by content. Within the block, find `image:` line
# Add `dns:` after the `image:` line, aligned with it

def add_dns_to_service(match):
    block = match.group(0)
    # Check if block already has `dns:`
    if re.search(r"^\s+dns:\s*$", block, re.MULTILINE):
        return block
    # Find `image:` line
    lines_b = block.split("\n")
    for i2, ln in enumerate(lines_b):
        m2 = re.match(r"^(\s+)image:\s", ln)
        if m2:
            indent = m2.group(1)
            # Insert dns: right after image line
            lines_b.insert(i2 + 1, f"{indent}dns:")
            lines_b.insert(i2 + 2, f"{indent}  - 8.8.8.8")
            lines_b.insert(i2 + 3, f"{indent}  - 1.1.1.1")
            lines_b.insert(i2 + 4, f"{indent}  - 8.8.4.4")
            return "\n".join(lines_b)
    return block

# Match each service block
# A service block starts at "  name:" at column 2 and ends at the next "  " (column 2) or end of file
pattern = re.compile(
    r"^  [a-z][a-z0-9-]*:\s*\n(?:(?:    .*\n)|(?:\s*\n))*",
    re.MULTILINE,
)
new_text = pattern.sub(add_dns_to_service, text)

with open(path, "w", encoding="utf-8", newline="\n") as f:
    f.write(new_text)

# Count services modified
n_modified = len(re.findall(r"^\s+dns:\s*\n", new_text, re.MULTILINE))
print(f"OK: {n_modified} services now have dns: block")
