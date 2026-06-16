#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$(dirname "${BASH_SOURCE[0]}")")"

echo "[*] Stopping Onyx services..."
docker compose down

echo "[✓] Services stopped."
echo ""
echo "Data is preserved in Docker volumes."
echo "To remove everything:  docker compose down -v"
