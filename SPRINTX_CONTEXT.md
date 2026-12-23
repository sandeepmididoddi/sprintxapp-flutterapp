# SprintX Global Systems — Shared Context

**Brand Motto:** **Inspire. Innovate. Impact. Initiate. Start's Here.**  
**Specification Version:** 1.0  
**Repository:** `sprintxapp_flutter` (`https://github.com/sandeepdataengineer/sprintxapp_flutter.git`)  
**Current Phase:** Phase 1 — Foundation (`IN PROGRESS`)

---

## Purpose and Scope

This document is the single shared context file for human engineers, AI coding agents, and product collaborators working on **SprintX Global Systems**. It records the approved product vision, technology stack, non-negotiable engineering rules, and terminology.

## Product Vision

`APPROVED` — SprintX is a global professional and startup ecosystem positioned as **LinkedIn + Product Hunt for Startups**. It connects:

- Entrepreneurs, founders, and startup teams
- Investors, mentors, and advisors
- Students, developers, and professionals
- Recruiters and talent
- Universities, innovation hubs, and accelerators
- Startup communities, events, and technology ecosystems

The platform enables users to discover people, startups, communities, opportunities, innovation, events, and professional connections.

## Approved Technology Baseline

| Area | Approved Decision | Status |
|---|---|---|
| Mobile | Flutter & Dart, Riverpod, GoRouter, Dio, Freezed/`json_serializable`, secure storage, Firebase Auth, FCM, MapLibre, Razorpay Flutter SDK | `APPROVED` |
| Web & Admin | Shared Next.js + TypeScript monorepo (`apps/user`, `apps/admin`, shared packages) | `APPROVED` |
| Core Backend | Python, FastAPI, Pydantic, SQLAlchemy, Alembic — modular monolith under `/api/v1/` | `APPROVED` |
| Realtime Chat | Dedicated FastAPI WebSocket service + Redis (presence/pub-sub) + PostgreSQL (durable storage) | `APPROVED` |
| Background Jobs | Amazon SQS (+ DLQs), EventBridge for domain events, dedicated worker service | `APPROVED` |
| Primary Database | AWS RDS PostgreSQL (full-text search + `pg_trgm`; `pgvector` for future AI) | `APPROVED` |
| Cloud & Region | AWS `ap-south-1` (Mumbai) — ECS Fargate, ALB, RDS, ElastiCache Redis, S3, CloudFront, WAF, Route 53, SES, Secrets Manager, KMS, ECR, CloudWatch, CloudTrail | `APPROVED` |
| Identity & Push | Firebase Authentication + Firebase Admin SDK + Firebase Cloud Messaging | `APPROVED` |
| Payments | Razorpay (backend-authoritative orders, signature & webhook verification) | `APPROVED` |
| Maps | MapLibre + managed compatible tile provider (provider TBD) | `APPROVED` |
| AI & MCP | Google Gemini isolated under `services/ai/`; MCP strictly scoped through internal APIs | `PLANNED` |
| Delivery | Docker, Terraform, GitHub Actions with OIDC to AWS | `APPROVED` |
| Capacity Target | 100,000 registered users (not 100,000 concurrent users; concurrency to be measured) | `APPROVED` |
| Data Residency | India-first primary AWS hosting (`ap-south-1`); external providers require verification | `APPROVED` |
| Frontend Workflow | Screen-first (approved screenshot or requirement before UI implementation) | `APPROVED` |
| First Coding Milestone | Foundation only (no auth, feed, chat, payments, events, or AI yet) | `APPROVED` |

## Terminology

- **Internal User ID:** SprintX-owned UUID primary key used across all domain tables (never substitute Firebase UID as the universal domain PK).
- **Modular Monolith:** Core FastAPI business modules co-located in `services/api/` with strict internal module boundaries.
- **Outbox Pattern:** Writing a durable event row inside the same PostgreSQL transaction as business data before a worker dispatches notifications.
- **Screen-First:** Implementing UI screens only after documenting purpose, route, role, states, API dependencies, and acceptance criteria from an approved design or requirement.
- **Paise:** Smallest INR currency unit; all INR monetary values are stored as integer paise, never floating point.

## Non-Negotiable Rules

1. Do not silently alter the approved technology stack without recording an ADR and obtaining approval.
2. Do not expose secrets, service-account credentials, or payment keys in client apps, logs, or source control.
3. Never give frontend apps, AI agents, or MCP tools direct/unrestricted database access.
4. Do not trust client-reported payment success; issue tickets only after backend Razorpay verification.
5. Do not treat Redis pub/sub as durable chat storage.
6. Do not claim compliance certifications, end-to-end encryption, or scalability metrics without evidence.
7. Do not build unapproved future-phase modules inside the Foundation milestone.

## Status Labels

All project docs use: `APPROVED`, `PROPOSED`, `PLANNED`, `IMPLEMENTED`, `DEPRECATED`.

## Open Questions

See [ARCHITECTURE_DECISIONS.md](docs/architecture/ARCHITECTURE_DECISIONS.md) and [DATA_PRIVACY.md](docs/security/DATA_PRIVACY.md) for items requiring later confirmation (MapLibre provider, Firebase auth providers, final RBAC matrix, MVP scope, SES domain, refund policies, RTO/RPO, and capacity assumptions).

## Related Documents

- [ARCHITECTURE.md](ARCHITECTURE.md)
- [README.md](README.md)
- [docs/implementation/PHASED_ROADMAP.md](docs/implementation/PHASED_ROADMAP.md)
- [docs/product/PRODUCT_REQUIREMENTS.md](docs/product/PRODUCT_REQUIREMENTS.md)
