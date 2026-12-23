# MVP Acceptance Criteria

**Status:** `PROPOSED` criteria — final MVP module scope requires confirmation (Section 35).

## Purpose and Scope

Provides measurable completion criteria for Phase 1 Foundation (current milestone) and draft MVP launch criteria for subsequent phases.

## Phase 1 — Foundation (`CURRENT MILESTONE`)

- [ ] Repository matches approved monorepo layout adapted to `sprintxapp_flutter`.
- [ ] Complete Markdown documentation set committed with valid internal links and Mermaid diagrams.
- [ ] `services/api` boots, exposes `/api/v1/health` and `/api/v1/health/ready`, has structured logging, DB/Alembic wiring, `ruff` clean, and passing `pytest`.
- [ ] `services/realtime` and `services/worker` bootstrap cleanly with config, tests, and `ruff` clean.
- [ ] `services/ai` exists strictly as a documented placeholder.
- [ ] `apps/mobile` builds its foundation shell with Riverpod, GoRouter, Dio, secure storage dependency, design tokens, `flutter analyze` clean, and passing widget tests.
- [ ] `apps/web` pnpm monorepo hosts separate `apps/user` and `apps/admin` Next.js shells + shared packages with strict TypeScript passing `typecheck`, `lint`, `test`, and `build`.
- [ ] `docker-compose.yml` defines local PostgreSQL (`pgvector`), Redis, and services without committing secrets.
- [ ] `.github/workflows/ci.yml` runs lint/test checks without deploying cloud resources.
- [ ] No unapproved auth, feed, chat, payment, event, AI, or AWS provisioning code added.

## Future MVP Launch Criteria (Draft — Phases 2–6)

- **Identity:** Verified Firebase Auth → internal UUID mapping, RBAC enforced server-side, account deletion/suspension working.
- **Core Workflows:** Approved MVP screens implemented matching `SCREEN_INVENTORY.md` across all required states (loading/empty/error/offline/permission-denied).
- **Payments (if in MVP):** Zero client-trusted ticket issuance; idempotent Razorpay webhook verification; atomic one-time QR check-in.
- **Quality & Ops:** Automated tests green, no critical security findings, monitoring/alerts configured, verified staging load test & DB restore drill.

## Open Questions

- Confirm exact MVP feature cut line before locking Phase 2–6 launch criteria.

## Related Documents

- [Phased Roadmap](PHASED_ROADMAP.md)
- [Testing Strategy](TESTING_STRATEGY.md)
- [Release Checklist](RELEASE_CHECKLIST.md)
