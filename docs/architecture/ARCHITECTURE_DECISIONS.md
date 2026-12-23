# Architecture Decision Records (ADR)

**Status:** `APPROVED` baseline decisions from Master Specification v1.0

## Purpose and Scope

Tracks approved technical decisions, alternatives considered, trade-offs, and open items awaiting future ADRs.

## Approved Decision Register

| ADR | Area | Approved Decision | Key Trade-off / Rationale | Status |
|---|---|---|---|---|
| ADR-001 | Auth | Firebase Authentication + Firebase Admin SDK | Fast multi-provider auth & FCM alignment; requires internal SprintX UUID mapping and external data-flow review | `APPROVED` |
| ADR-002 | Realtime Chat | Dedicated FastAPI WebSocket service + Redis + PostgreSQL | Decouples long-lived sockets from REST API; Redis handles fan-out/presence, PostgreSQL ensures durability | `APPROVED` |
| ADR-003 | Core Backend | FastAPI modular monolith under `/api/v1/` | Simpler transactions, ops, and refactoring than premature microservices | `APPROVED` |
| ADR-004 | Primary DB | AWS RDS PostgreSQL (`pg_trgm`, FTS, future `pgvector`) | Single durable RDBMS minimizes operational overhead and supports search + future vectors | `APPROVED` |
| ADR-005 | Cloud & Region | AWS ECS Fargate in `ap-south-1` (Mumbai) | India-first latency & hosting; serverless containers reduce EC2 maintenance | `APPROVED` |
| ADR-006 | Messaging/Jobs | Amazon SQS (+ DLQs), EventBridge, worker service | Reliable async retries and decoupled notification/media workflows | `APPROVED` |
| ADR-007 | Email & Push | Amazon SES + Firebase Cloud Messaging | Native AWS email integration + cross-platform mobile/web push | `APPROVED` |
| ADR-008 | Storage & CDN | Private Amazon S3 + CloudFront | Presigned uploads keep large media off FastAPI | `APPROVED` |
| ADR-009 | Payments | Razorpay (backend-authoritative) | Strong INR ecosystem fit; requires strict signature & webhook idempotency | `APPROVED` |
| ADR-010 | Maps | MapLibre + managed compatible tile provider | Avoids reliance on public OSM community servers | `APPROVED` |
| ADR-011 | Web & Admin | Shared `pnpm` Next.js monorepo (`user`, `admin`, shared pkgs) | Strict TS & code reuse with clean route/app separation | `APPROVED` |
| ADR-012 | Mobile | Flutter & Dart (Riverpod, GoRouter, Dio, Freezed) | Single iOS/Android codebase with testable layered architecture | `APPROVED` |
| ADR-013 | AI & MCP | Google Gemini isolated in `services/ai/`; scoped MCP | AI stays optional and cannot bypass API permissions or touch raw DB | `APPROVED` |
| ADR-014 | IaC & CI/CD | Docker, Terraform, GitHub Actions with OIDC | Reproducible infra and short-lived AWS creds (no static keys) | `APPROVED` |
| ADR-015 | Capacity Target | Plan for 100,000 registered users (measure concurrency) | Prevents over-provisioning while preparing horizontal scale paths | `APPROVED` |
| ADR-016 | Frontend Flow | Screen-first workflow | Prevents inventing unsupported UI or premature APIs | `APPROVED` |

## Pending ADRs (Open Decisions)

- `PROPOSED` — Managed MapLibre tile provider selection.
- `PROPOSED` — Python dependency & lockfile manager standardization (`uv` adopted for Phase 1 local foundation; confirm for CI/Docker).
- `PROPOSED` — Web monorepo package manager (`pnpm` adopted for Phase 1 local foundation).
- `PROPOSED` — Exact RTO/RPO targets and Multi-AZ configuration.

## Related Documents

- [SPRINTX_CONTEXT.md](../../SPRINTX_CONTEXT.md)
- [System Design](SYSTEM_DESIGN.md)
- [Data Privacy](../security/DATA_PRIVACY.md)
