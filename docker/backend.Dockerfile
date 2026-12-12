# syntax=docker/dockerfile:1.7
# Backend image: Node.js API from backend/, listening on $PORT (3000).
# Build context is backend/:
#   docker buildx build -f docker/backend.Dockerfile backend
# If backend/ ships its own Dockerfile, CI uses that one instead.

ARG NODE_VERSION=22

FROM node:${NODE_VERSION}-alpine AS deps
WORKDIR /app
COPY package*.json ./
RUN npm ci --no-audit --no-fund

FROM deps AS build
COPY . .
# Runs only if package.json has a "build" script (TypeScript, bundlers).
RUN npm run build --if-present && npm prune --omit=dev

FROM node:${NODE_VERSION}-alpine AS runtime
RUN apk add --no-cache tini
WORKDIR /app

# CA bundle DocumentDB's TLS certificates chain to. MONGODB_URI points tlsCAFile here.
ADD --chmod=444 https://truststore.pki.rds.amazonaws.com/global/global-bundle.pem /etc/ssl/docdb/global-bundle.pem

ENV NODE_ENV=production \
    PORT=3000

COPY --from=build --chown=node:node /app /app

USER node
EXPOSE 3000
ENTRYPOINT ["/sbin/tini", "--"]
CMD ["npm", "start"]
