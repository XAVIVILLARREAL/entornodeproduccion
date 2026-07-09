#!/bin/sh
set -e

echo "=========================================="
echo "  NEXUS GRID — Deploy Production"
echo "=========================================="
echo ""

INSTALL_DIR="${INSTALL_DIR:-/opt/erp-main}"
cd "$INSTALL_DIR"

# Fix Dockerfile — remove docker-cli installation that fails on Proxmox
echo "📝 Fixing Dockerfile..."
cat > Dockerfile << 'EOF'
FROM node:20-slim
ARG CACHE_BUST=1
RUN apt-get update && apt-get install -y git python3 make g++ ca-certificates curl gnupg && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY package*.json ./
RUN npm install
COPY . .
EXPOSE 5010
CMD ["node", "server.ts"]
EOF

# Install npm deps on host (faster than in Docker)
echo "📦 Installing npm dependencies..."
npm install 2>&1 | tail -3

# Build frontend
echo "🏗️  Building frontend..."
npm run build 2>&1 | tail -5

# Build Docker image
echo "🐳 Building Docker image..."
docker build -t erp-app:latest . 2>&1 | tail -3

# Create cloudflared config directory
mkdir -p .cloudflared

# Write Cloudflare tunnel config
cat > .cloudflared/config.yml << 'CONF'
tunnel: 8d928db8-1a2b-3c4d-5e6f-7a8b9c0d1e2f
credentials-file: /etc/cloudflared/credentials.json
ingress:
  - hostname: erp.xtremediagnostics.com
    service: http://nginx:80
  - hostname: erp-local.xtremediagnostics.com
    service: http://nginx:80
  - hostname: mcp-server.xtremediagnostics.com
    service: http://xtreme-bridge:8002
  - service: http_status:404
CONF

# Start all services
echo "🚀 Starting stack..."
docker compose up -d 2>&1 | tail -10

# Wait and verify
sleep 15
echo ""
echo "=========================================="
echo "  Services:"
echo "=========================================="
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" | head -20
echo ""
echo "=========================================="
echo "  ✅ DEPLOY COMPLETE"
echo "=========================================="
