# SprintX Global Systems — Architecture Overview

**Status:** `APPROVED` baseline architecture; `Foundation` milestone in progress.

---

## Purpose and Scope

This document provides the high-level technical architecture of SprintX Global Systems and links to each detailed architecture specification.

## High-Level Architecture

SprintX uses a **modular monolith** for core business APIs paired with separately deployable services for realtime WebSockets, background workers, and future AI capabilities:

- **Clients:**
  - `apps/mobile/` — Flutter & Dart mobile app (iOS & Android)
  - `apps/web/apps/user/` — Next.js user-facing web app
  - `apps/web/apps/admin/` — Next.js administration portal
  - `apps/web/packages/` — shared UI, typed API client, types, and config packages
- **Services:**
  - `services/api/` — Core FastAPI REST API (`/api/v1/`), modular monolith
  - `services/realtime/` — Dedicated FastAPI WebSocket service for chat & presence
  - `services/worker/` — Asynchronous background worker consuming Amazon SQS
  - `services/ai/` — Isolated placeholder for future Google Gemini & MCP capabilities
- **Data & Messaging:**
  - AWS RDS PostgreSQL (`ap-south-1`) — primary durable store (`pg_trgm`, FTS, future `pgvector`)
  - ElastiCache Redis — WebSocket coordination, presence, pub/sub (not durable storage)
  - Amazon S3 + CloudFront — private media storage & CDN delivery
  - Amazon SQS (+ DLQs) & EventBridge — asynchronous jobs and domain events
- **External Integrations (Phased):**
  - Firebase Authentication & Firebase Cloud Messaging
  - Amazon SES (transactional email)
  - Razorpay (payments & webhooks)
  - MapLibre-compatible managed tile provider (TBD)
  - Google Gemini (future AI phase)

```mermaid
flowchart LR
    Mobile["Flutter Mobile App"] --> Edge["Route 53 / WAF / ALB"]
    WebUser["Next.js User App"] --> Edge
    WebAdmin["Next.js Admin App"] --> Edge
    Edge --> API["services/api (FastAPI REST)"]
    Edge --> RT["services/realtime (WebSocket)"]
    API --> DB["RDS PostgreSQL"]
    API --> S3["Amazon S3 (Private)"]
    API --> SQS["Amazon SQS + DLQ"]
    RT --> Redis["ElastiCache Redis"]
    RT --> DB
    SQS --> Worker["services/worker"]
    Worker --> DB
    Worker --> Ext["FCM / SES"]
    API --> Firebase["Firebase Auth"]
    API --> Razorpay["Razorpay"]
    AI["services/ai (PLANNED)"] -.-> API
```

## Key Architectural Principles

1. Modular monolith first; avoid unnecessary microservices.
2. Business logic lives in service/domain layers, never in route handlers or UI widgets.
3. Strict separation between routes, schemas, services, repositories, and models.
4. Idempotent critical operations (payments, bookings, tickets, webhooks).
5. Server-side authorization for every protected resource; hiding UI controls is not security.
6. Explicit phase gates before implementing new capabilities or provisioning cloud resources.

## Implementation Status

| Component | Status | Notes |
|---|---|---|
| Core API (`services/api`) | `IMPLEMENTED` (Foundation) | Bootstrap, config, logging, `/api/v1/health`, DB/Alembic wiring, tests |
| Realtime (`services/realtime`) | `IMPLEMENTED` (Foundation) | Minimal bootstrap, config, health endpoint |
| Worker (`services/worker`) | `IMPLEMENTED` (Foundation) | Minimal worker bootstrap & configuration |
| AI Service (`services/ai`) | `PLANNED` | Documented placeholder only |
| Mobile (`apps/mobile`) | `IMPLEMENTED` (Foundation) | Flutter shell, Riverpod, GoRouter, Dio, theme, placeholder route, tests |
| Web Monorepo (`apps/web`) | `IMPLEMENTED` (Foundation) | Next.js `user` & `admin` shells + shared TS packages |
| Infrastructure (`infrastructure/`) | `PLANNED` | Docker dev setup + Terraform folder placeholders (no AWS provisioning) |

## Open Questions

- Managed MapLibre-compatible tile provider selection.
- Exact ECS task sizing and autoscaling targets pending load testing.
- Production RDS Multi-AZ and backup/RTO/RPO confirmation.

## Related Documents

- [System Design](docs/architecture/SYSTEM_DESIGN.md)
- [Architecture Decisions](docs/architecture/ARCHITECTURE_DECISIONS.md)
- [Frontend Architecture](docs/architecture/FRONTEND_ARCHITECTURE.md)
- [Backend Architecture](docs/architecture/BACKEND_ARCHITECTURE.md)
- [Realtime Architecture](docs/architecture/REALTIME_ARCHITECTURE.md)
- [MCP & AI Architecture](docs/architecture/MCP_AI_ARCHITECTURE.md)
- [AWS Deployment](docs/deployment/AWS_DEPLOYMENT.md)
