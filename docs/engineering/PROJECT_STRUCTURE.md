# Project Structure

**Status:** `APPROVED` layout adapted to `sprintxapp_flutter` repository

## Purpose and Scope

Documents the monorepo directory structure, ownership boundaries, and naming conventions.

## Current Structure

```text
sprintxapp_flutter/
├── apps/
│   ├── mobile/                  # Flutter & Dart mobile app
│   │   ├── lib/core/            # Config, theme, router, network, storage
│   │   ├── lib/features/        # Feature-first modules
│   │   └── test/                # Unit & widget tests
│   └── web/                     # pnpm Next.js monorepo
│       ├── apps/
│       │   ├── user/            # User-facing Next.js app
│       │   └── admin/           # Admin Next.js app
│       └── packages/
│           ├── ui/              # Shared React UI primitives
│           ├── api-client/      # Typed API client wrapper
│           ├── types/           # Shared TypeScript DTO types
│           └── config/          # Shared tsconfig & ESLint configs
├── services/
│   ├── api/                     # FastAPI modular monolith (/api/v1/)
│   ├── realtime/                # FastAPI WebSocket service bootstrap
│   ├── worker/                  # SQS background worker bootstrap
│   └── ai/                      # Placeholder README for future Gemini + MCP
├── packages/                    # Cross-platform contracts (placeholder)
├── infrastructure/
│   ├── docker/                  # Container notes / overrides
│   └── terraform/               # modules/ & environments/{dev,staging,production}
├── docs/                        # 38 Markdown docs across 9 categories
├── .github/workflows/           # CI workflow (lint & tests only)
├── docker-compose.yml           # Local Postgres (pgvector), Redis, services
├── .editorconfig
├── .env.example
├── .gitignore
├── SPRINTX_CONTEXT.md
├── ARCHITECTURE.md
└── README.md
```

## Naming Conventions

- **Python:** `snake_case` modules/functions, `PascalCase` classes, `UPPER_SNAKE_CASE` constants.
- **TypeScript / React:** `kebab-case` folders, `PascalCase` components, `camelCase` functions/vars.
- **Dart / Flutter:** `snake_case` files, `PascalCase` classes/widgets, `camelCase` members.
- **SQL / Alembic:** `snake_case`, plural tables, timestamped revision names.

## Open Questions

- Whether OpenAPI schema codegen outputs shared Dart/TypeScript clients into `packages/api-contracts/` starting Phase 2.

## Related Documents

- [README.md](../../README.md)
- [Coding Standards](CODING_STANDARDS.md)
- [Development Workflow](DEVELOPMENT_WORKFLOW.md)
