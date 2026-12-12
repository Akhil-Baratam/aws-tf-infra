#!/usr/bin/env bash
# Prints GitHub Actions outputs for one service:
#   present=true|false   whether <service>/package.json exists yet
#   dockerfile=<path>    <service>/Dockerfile if the app ships one, else docker/<service>.Dockerfile
set -euo pipefail

service="${1:?usage: resolve-dockerfile.sh <frontend|backend>}"

if [ ! -f "$service/package.json" ]; then
  echo "present=false"
  echo "::notice::$service/package.json not found, skipping image build" >&2
  exit 0
fi

echo "present=true"
if [ -f "$service/Dockerfile" ]; then
  echo "dockerfile=$service/Dockerfile"
else
  echo "dockerfile=docker/$service.Dockerfile"
fi
