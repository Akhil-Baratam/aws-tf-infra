# syntax=docker/dockerfile:1.7
# Frontend image: builds the SPA in frontend/ and serves it with unprivileged nginx on 8080.
# Build context is frontend/. nginx.conf comes from the "platform" named context (docker/):
#   docker buildx build -f docker/frontend.Dockerfile --build-context platform=docker frontend
# If frontend/ ships its own Dockerfile, CI uses that one instead.

ARG NODE_VERSION=22

FROM node:${NODE_VERSION}-alpine AS build
WORKDIR /app

COPY package*.json ./
RUN npm ci --no-audit --no-fund

COPY . .
# Build-time variables for the SPA (Vite reads VITE_*, CRA reads REACT_APP_*).
ARG VITE_API_BASE_URL=/api
ARG REACT_APP_API_BASE_URL=/api
ENV VITE_API_BASE_URL=${VITE_API_BASE_URL} \
    REACT_APP_API_BASE_URL=${REACT_APP_API_BASE_URL}
RUN npm run build

# Vite writes dist/, Create React App writes build/. Normalise to /app/out.
ARG BUILD_DIR=""
RUN set -e; \
    if [ -n "$BUILD_DIR" ]; then src="$BUILD_DIR"; \
    elif [ -d dist ]; then src=dist; \
    elif [ -d build ]; then src=build; \
    else echo "No build output found (expected dist/ or build/)"; exit 1; fi; \
    mv "$src" /app/out

FROM nginxinc/nginx-unprivileged:1.31-alpine AS runtime
COPY --from=platform nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/out /usr/share/nginx/html
EXPOSE 8080
USER 101
