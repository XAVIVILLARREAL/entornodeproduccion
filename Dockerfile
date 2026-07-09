FROM node:20-slim

WORKDIR /app

# System dependencies
RUN apt-get update && apt-get install -y \
    python3 make g++ ca-certificates curl gnupg \
    && install -m 0755 -d /etc/apt/keyrings \
    && curl -fsSL https://download.docker.com/linux/debian/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg \
    && chmod a+r /etc/apt/keyrings/docker.gpg \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/debian bookworm stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null \
    && apt-get update && apt-get install -y docker-ce-cli \
    && rm -rf /var/lib/apt/lists/*

# Dependencies (layer cacheable por package.json)
COPY package*.json ./
RUN npm install

# Source code
COPY . .

# Vite build
ARG VITE_CHATWOOT_SSO_SECRET
ARG VITE_CHATWOOT_SSO_EMAIL
ARG VITE_CRM_PATH
ENV VITE_CRM_PATH=$VITE_CRM_PATH
ENV VITE_CHATWOOT_SSO_SECRET=$VITE_CHATWOOT_SSO_SECRET
ENV VITE_CHATWOOT_SSO_EMAIL=$VITE_CHATWOOT_SSO_EMAIL
RUN NODE_OPTIONS="--max-old-space-size=4096" npx vite build
RUN node scripts/generate-build-info.cjs

RUN npm install -g tsx

ENV NODE_ENV=production
ENV PORT=5010
EXPOSE 5010

CMD ["tsx", "server.ts"]
