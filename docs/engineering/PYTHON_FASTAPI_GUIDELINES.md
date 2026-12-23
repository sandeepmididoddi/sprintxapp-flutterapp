# Python & FastAPI Engineering Guidelines

**Status:** `APPROVED` | Applied in `services/api/`, `services/realtime/`, `services/worker/`

## Purpose and Scope

Standards for all Python backend services in SprintX.

## Toolchain & Conventions

- Python 3.12+ target (managed cleanly with `uv`).
- FastAPI + Pydantic v2 + `pydantic-settings`.
- SQLAlchemy 2.x + Alembic for `services/api`.
- `ruff` for linting & formatting; `pytest` (+ `httpx`) for unit and API tests.
- Full type annotations on all functions, handlers, schemas, and service methods.

## Layered Architecture (`services/api/app/`)

- `api/v1/` — routers & HTTP wiring only (no raw SQL or business logic).
- `auth/` — Firebase token verification & RBAC dependencies (Phase 2).
- `core/` — config, structured JSON logging, exceptions, security helpers.
- `db/` — engine/session factories & declarative base.
- `models/` — SQLAlchemy ORM models.
- `schemas/` — Pydantic request/response models.
- `repositories/` — database query layer.
- `services/` — domain/business logic & transaction orchestration.
- `middleware/` — request ID, logging, cross-cutting concerns.
- `utils/` — small pure helpers.

## Rules

- Keep configuration env-driven via `pydantic-settings` with safe local defaults and required prod values.
- Use structured logs with `request_id`; never log tokens, passwords, or full PII payloads.
- Always wrap multi-step writes in a single DB transaction.
- Add tests alongside every new endpoint, service method, and bug fix.

## Open Questions

- Confirm async (`asyncpg`) vs sync (`psycopg`) session default per service once Phase 2 models land (foundation wires async URL + sync Alembic URL).

## Related Documents

- [Backend Architecture](../architecture/BACKEND_ARCHITECTURE.md)
- [API Standards](../api/API_STANDARDS.md)
- [Coding Standards](CODING_STANDARDS.md)
