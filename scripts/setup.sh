#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

cd "$PROJECT_DIR"

# Load environment
if [ -f .env ]; then
    set -a; source .env; set +a
else
    echo "[!] No .env found — copying from .env.example"
    cp .env.example .env
    set -a; source .env; set +a
    echo "[!] Edit .env before running in production (set USER_AUTH_SECRET, passwords, etc.)"
fi

OLLAMA_HOST="${OLLAMA_HOST:-http://host.docker.internal:8080}"
OLLAMA_MODEL="${OLLAMA_MODEL:-llama3.2:3b}"
ONYX_PORT="${ONYX_PORT:-3000}"

echo "============================================"
echo " Onyx + Ollama Deployment"
echo "============================================"
echo " Ollama endpoint: $OLLAMA_HOST"
echo " Ollama model:    $OLLAMA_MODEL"
echo " Onyx port:       $ONYX_PORT"
echo "============================================"
echo ""

# Check Ollama reachability
echo "[*] Checking Ollama endpoint..."
if curl -sf "${OLLAMA_HOST}/health" >/dev/null 2>&1 || \
   curl -sf "${OLLAMA_HOST}/api/tags" >/dev/null 2>&1; then
    echo "[✓] Ollama is reachable at $OLLAMA_HOST"
else
    echo "[!] WARNING: Cannot reach Ollama at $OLLAMA_HOST"
    echo "    Make sure your llm-deploy instance is running."
    echo "    Onyx will start, but LLM features won't work until Ollama is available."
    echo ""
    read -p "    Continue anyway? [y/N] " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

# Start services
echo ""
echo "[*] Starting Onyx services (this takes a few minutes on first run)..."
docker compose up -d

# Wait for Onyx to be healthy
echo "[*] Waiting for Onyx to be ready..."
echo "    (First boot downloads ML models — this can take 5-10 minutes)"
TRIES=0
MAX_TRIES=60
until curl -sf "http://localhost:${ONYX_PORT}/nginx-health" >/dev/null 2>&1; do
    TRIES=$((TRIES + 1))
    if [ $TRIES -ge $MAX_TRIES ]; then
        echo "[!] Onyx did not become healthy after ${MAX_TRIES} attempts."
        echo "    Check logs with: docker compose logs -f"
        exit 1
    fi
    printf "."
    sleep 10
done
echo ""
echo "[✓] Onyx is ready!"

echo ""
echo "============================================"
echo " SETUP COMPLETE"
echo "============================================"
echo ""
echo " Onyx UI:  http://localhost:${ONYX_PORT}"
echo ""
echo " NEXT STEP — Connect Ollama as the LLM provider:"
echo ""
echo "   1. Open http://localhost:${ONYX_PORT} and create your admin account"
echo "   2. Go to Admin → LLM Providers (or the setup wizard)"
echo "   3. Add a new provider:"
echo "      • Provider:   Ollama"
echo "      • API URL:    ${OLLAMA_HOST}"
echo "      • Model:      ${OLLAMA_MODEL}"
echo "   4. Set it as the default provider"
echo ""
echo " That's it! Onyx will use your Ollama endpoint for all LLM tasks."
echo "============================================"
