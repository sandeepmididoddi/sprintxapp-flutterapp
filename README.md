# SprintX Global Systems

**Inspire. Innovate. Impact. Initiate. Start's Here.**

SprintX is a global professional and startup ecosystem platform (*LinkedIn + Product Hunt for Startups*) built as a monorepo with Flutter mobile, Next.js web/admin apps, FastAPI backend services, realtime WebSockets, background workers, and AWS (`ap-south-1`) infrastructure-as-code foundations.

**Current Milestone:** `Phase 1 — Foundation` (bootstrap, configuration, health checks, database migration wiring, mobile & web shells, documentation, and CI checks). Business features (auth, feed, chat, payments, events, AI) are **not** implemented yet.

---

## Repository Layout

```text
sprintxapp_flutter/
├── apps/
│   ├── mobile/          # Flutter & Dart mobile app (Riverpod, GoRouter, Dio)
│   └── web/             # pnpm Next.js monorepo (apps/user, apps/admin, packages/*)
├── services/
│   ├── api/             # FastAPI modular monolith (/api/v1/)
│   ├── realtime/        # FastAPI WebSocket service bootstrap
│   ├── worker/          # Background worker bootstrap
│   └── ai/              # Documented placeholder for future Gemini + MCP service
├── packages/            # Shared cross-platform contracts & config placeholders
├── infrastructure/
│   ├── docker/          # Docker assets and notes
│   └── terraform/       # Terraform directory placeholders (no provisioning yet)
├── docs/                # Complete product, architecture, API, DB, security, ops docs
├── .github/workflows/   # CI checks (lint & tests, no cloud deployment)
├── docker-compose.yml   # Local PostgreSQL (pgvector) + Redis + API/realtime/worker
├── SPRINTX_CONTEXT.md   # Shared context & approved decisions
└── ARCHITECTURE.md      # High-level architecture overview
```

## Prerequisites

| Tool | Purpose | Notes |
|---|---|---|
| Git | Source control | Installed |
| Flutter & Dart | Mobile app (`apps/mobile`) | Flutter 3.44+ / Dart 3.12+ |
| Python 3.12+ & `uv` | Backend services (`services/*`) | `uv` manages venvs & dependencies cleanly |
| Node.js 20+ & `pnpm` | Web monorepo (`apps/web`) | Strict TypeScript + Next.js |
| Docker Desktop | Local Postgres/Redis & container builds | Optional for unit tests; needed for `docker-compose.yml` |
| Terraform & AWS CLI | Infrastructure phases (later) | Not needed for Phase 1 Foundation |

## Environment Configuration

Copy `.env.example` to `.env` for local development (never commit `.env` or real secrets):

```bash
cp .env.example .env
```

## Local Development Commands

### Core API (`services/api`)

```bash
cd services/api
uv sync --dev
uv run uvicorn app.main:app --reload --port 8000
uv run pytest
uv run ruff check .
```

### Realtime Service (`services/realtime`)

```bash
cd services/realtime
uv sync --dev
uv run uvicorn app.main:app --reload --port 8001
uv run pytest
uv run ruff check .
```

### Worker Service (`services/worker`)

```bash
cd services/worker
uv sync --dev
uv run python -m app.main
uv run pytest
uv run ruff check .
```

### Flutter Mobile App (`apps/mobile`)

```bash
cd apps/mobile
flutter pub get
flutter analyze
flutter test
flutter run
```

### Web & Admin Monorepo (`apps/web`)

```bash
cd apps/web
pnpm install
pnpm typecheck
pnpm lint
pnpm test
pnpm --filter @sprintx/user dev     # User app (http://localhost:3000)
pnpm --filter @sprintx/admin dev    # Admin app (http://localhost:3001)
```

### Local Infrastructure (requires Docker)

```bash
docker compose up -d postgres redis
```

## Documentation Index

- **Context & Vision:** [SPRINTX_CONTEXT.md](SPRINTX_CONTEXT.md), [ARCHITECTURE.md](ARCHITECTURE.md)
- **Product:** [PRD](docs/product/PRODUCT_REQUIREMENTS.md), [Modules](docs/product/FEATURE_MODULES.md), [Roles](docs/product/USER_ROLES_AND_PERMISSIONS.md), [Journeys](docs/product/USER_JOURNEYS.md), [Screens](docs/product/SCREEN_INVENTORY.md)
- **Architecture:** [System Design](docs/architecture/SYSTEM_DESIGN.md), [ADRs](docs/architecture/ARCHITECTURE_DECISIONS.md), [Frontend](docs/architecture/FRONTEND_ARCHITECTURE.md), [Backend](docs/architecture/BACKEND_ARCHITECTURE.md), [Realtime](docs/architecture/REALTIME_ARCHITECTURE.md), [MCP/AI](docs/architecture/MCP_AI_ARCHITECTURE.md)
- **Database:** [Design](docs/database/DATABASE_DESIGN.md), [ER Diagram](docs/database/ER_DIAGRAM.md), [Data Dictionary](docs/database/DATA_DICTIONARY.md)
- **API:** [Standards](docs/api/API_STANDARDS.md), [Endpoints](docs/api/API_ENDPOINTS.md), [Security](docs/api/API_SECURITY.md)
- **Engineering:** [Structure](docs/engineering/PROJECT_STRUCTURE.md), [Flutter](docs/engineering/FLUTTER_GUIDELINES.md), [Next.js](docs/engineering/NEXTJS_GUIDELINES.md), [FastAPI](docs/engineering/PYTHON_FASTAPI_GUIDELINES.md), [Coding Standards](docs/engineering/CODING_STANDARDS.md), [Workflow](docs/engineering/DEVELOPMENT_WORKFLOW.md)
- **Security:** [Security](docs/security/SECURITY_ARCHITECTURE.md), [Auth](docs/security/AUTHENTICATION_AUTHORIZATION.md), [Privacy](docs/security/DATA_PRIVACY.md)
- **Deployment:** [AWS](docs/deployment/AWS_DEPLOYMENT.md), [Terraform](docs/deployment/INFRASTRUCTURE_TERRAFORM.md), [CI/CD](docs/deployment/CI_CD_PIPELINE.md), [Environments](docs/deployment/ENVIRONMENT_STRATEGY.md), [DR](docs/deployment/BACKUP_AND_DISASTER_RECOVERY.md)
- **Operations:** [Monitoring](docs/operations/MONITORING_AND_ALERTING.md), [Incident Response](docs/operations/INCIDENT_RESPONSE.md), [Capacity](docs/operations/SCALING_AND_CAPACITY_PLAN.md)
- **Implementation:** [Roadmap](docs/implementation/PHASED_ROADMAP.md), [MVP Criteria](docs/implementation/MVP_ACCEPTANCE_CRITERIA.md), [Testing](docs/implementation/TESTING_STRATEGY.md), [Release Checklist](docs/implementation/RELEASE_CHECKLIST.md)

## Security & Contributions

- Do not commit secrets, `.env` files, service account JSONs, or API keys.
- Follow the phased roadmap and screen-first development workflow described in [DEVELOPMENT_WORKFLOW.md](docs/engineering/DEVELOPMENT_WORKFLOW.md).
- Keep commits small and scoped to the approved milestone.
