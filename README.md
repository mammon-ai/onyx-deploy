# onyx-deploy

Self-hosted [Onyx](https://github.com/onyx-dot-app/onyx) (formerly Danswer) deployment, pre-wired to use an external [Ollama](https://ollama.com) endpoint as the LLM backend.

Designed to pair with [`mammon-ai/llm-deploy`](https://github.com/mammon-ai/llm-deploy) — Ollama runs on a GPU machine, Onyx connects to it over the network.

## Architecture

```
┌──────────────────────────────────────────────────────┐
│                   This repo (onyx-deploy)             │
│                                                       │
│  nginx :3000                                          │
│    ├── /api  → api_server (Onyx backend)              │
│    └── /*    → web_server (Onyx frontend)             │
│                                                       │
│  api_server ──► Postgres, OpenSearch, Redis, MinIO    │
│  background ──► inference_model_server (embeddings)   │
│             ──► indexing_model_server  (indexing)      │
└──────────────────┬───────────────────────────────────┘
                   │ HTTP (OpenAI-compatible /v1)
                   ▼
          ┌─────────────────┐
          │   llm-deploy    │
          │  (Ollama + GW)  │
          │  :8080          │
          └─────────────────┘
```

## Prerequisites

- Docker + Docker Compose v2
- A running Ollama endpoint (e.g., via [`mammon-ai/llm-deploy`](https://github.com/mammon-ai/llm-deploy))
- 8GB+ RAM (OpenSearch and the ML model servers are memory-hungry)

## Quick start

```bash
# 1. Clone
git clone https://github.com/mammon-ai/onyx-deploy.git
cd onyx-deploy

# 2. Configure
cp .env.example .env
# Edit .env — set OLLAMA_HOST to your llm-deploy gateway URL

# 3. Launch
chmod +x scripts/*.sh
./scripts/setup.sh
```

## Connecting Ollama

Onyx configures LLM providers through its admin UI (not env vars). After first boot:

1. Open `http://localhost:3000` and create your admin account
2. Navigate to **Admin → LLM Providers**
3. Click **Add Provider** and select **Ollama**
4. Set the API URL to your Ollama endpoint (e.g., `http://host.docker.internal:8080`)
5. Choose your model (e.g., `llama3.2:3b`)
6. Mark it as the default provider

> **Tip:** If Onyx and Ollama run on the same Docker host, use `http://host.docker.internal:8080`.
> If on separate machines, use the remote host's IP/hostname.

## Configuration

| Variable | Default | Description |
|---|---|---|
| `ONYX_PORT` | `3000` | Port for the Onyx web UI |
| `OLLAMA_HOST` | `http://host.docker.internal:8080` | Ollama gateway URL (for setup script reference) |
| `OLLAMA_MODEL` | `llama3.2:3b` | Default model to configure |
| `AUTH_TYPE` | `basic` | Auth method (`basic`, `google_oauth`, `oidc`, `saml`) |
| `POSTGRES_PASSWORD` | `password` | **Change in production** |
| `IMAGE_TAG` | `latest` | Onyx Docker image tag |

See `.env.example` for all options.

## What Onyx gives you

- **Document connectors** — Google Drive, Slack, Confluence, GitHub, Notion, web scraping, file upload, and [40+ more](https://docs.onyx.app/connectors/overview)
- **Semantic search** — Embeddings + hybrid search powered by OpenSearch
- **AI chat** — RAG-powered Q&A over all your connected documents
- **Admin controls** — User management, access control, connector scheduling

All LLM inference routes through your self-hosted Ollama — nothing goes to external APIs.

## Teardown

```bash
./scripts/teardown.sh          # stop services (data preserved)
docker compose down -v          # stop + delete all data
```

## License

MIT
