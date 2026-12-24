# SprintX AI & MCP Service (`services/ai`)

**Status:** `PLANNED` (Phase 7 — parked template for future use; not running or wired into live app/CI right now).

## Endpoints

- `GET /api/v1/health/live` — liveness check
- `GET /api/v1/health/ready` — readiness check (reports `gemini_mode` and `db_access: disabled_by_architecture`)
- `POST /api/v1/ai/pitch-draft` — investor pitch blurb drafting with PII redaction
- `POST /api/v1/ai/event-summary` — concise event summary with PII redaction
- `POST /api/v1/ai/discover` — startup discovery recommendations
- `GET /api/v1/ai/mcp/tools` — list permission-scoped MCP tools
- `POST /api/v1/ai/mcp/invoke` — validate inputs, enforce scopes, require `confirmed: true` for write-draft tools, and emit metadata-only audit logs

## Non-Negotiable Constraints

- Zero direct PostgreSQL or Redis credentials.
- Core platform capabilities (auth, feed, chat, payments, events) never depend on `services/ai`.

## Local Run & Test

```bash
uv sync --python 3.12 --dev
uv run ruff check .
uv run pytest
uv run uvicorn app.main:app --host 127.0.0.1 --port 8003
```

See [MCP & AI Architecture](../../docs/architecture/MCP_AI_ARCHITECTURE.md).
