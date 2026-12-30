#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
cd "${REPO_ROOT}"

# Always deploy under the explicit `our-maps` Compose project name to avoid
# duplicate containers / port clashes. Forward optional service names or flags.
docker compose -p our-maps up --build -d "$@"

# 1. Remove old dangling (<none>) images left behind by replacing rebuilt images.
#    Never touches named/tagged images, running containers, or volumes.
docker image prune -f

# 2. Keep BuildKit build cache bounded (preserving the newest 5 GB for fast rebuilds).
#    Docker 29.x uses --reserved-space; fall back cleanly on older Docker versions.
builder_help="$(docker builder prune --help 2>&1 || true)"
case "${builder_help}" in
  *--reserved-space*)
    docker builder prune -f --reserved-space=5GB
    ;;
  *--keep-storage*)
    docker builder prune -f --keep-storage=5GB
    ;;
  *)
    docker builder prune -f --filter "until=168h"
    ;;
esac
