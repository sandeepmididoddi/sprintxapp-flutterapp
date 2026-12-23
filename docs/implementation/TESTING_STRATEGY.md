# Testing Strategy

**Status:** `APPROVED` strategy | Foundation tests `IMPLEMENTED`

## Purpose and Scope

Defines SprintX's test pyramid, tooling per stack, quality gates, and verification rules.

## Test Layers

| Layer | Scope | Tooling | Phase |
|---|---|---|---|
| Unit Tests | Pure business logic, validators, formatters, Riverpod controllers, TS helpers | `pytest`, `flutter test`, Node/`vitest` | Phase 1+ |
| Widget / Component Tests | Flutter screens/widgets, Next.js accessible components | `flutter test`, Testing Library (planned) | Phase 1+ |
| API / Integration Tests | FastAPI routes + DB transactions + migrations + idempotency | `pytest` + `httpx` TestClient + Postgres test DB | Phase 1+ |
| Contract & Security Tests | Auth/RBAC denial, validation errors, webhook HMAC, QR reuse prevention | `pytest`, security scanners | Phase 2+ |
| End-to-End (E2E) | Critical journeys (auth, post, chat, event payment & check-in) | Playwright / Flutter integration_test | Phase 3+ |
| Performance / Load Tests | Concurrency, latency, WS fan-out, event-drop bursts | k6 / Locust in `staging` | Phase 8 |
| Regression | Automated CI suite on every PR | GitHub Actions | Phase 1+ |

## Rules

- Never claim a test passed unless it was actually executed and exited cleanly.
- Every bug fix should include a regression test reproducing the issue.
- Security-critical flows (authorization denials, duplicate webhooks, atomic ticket check-ins) require explicit negative test cases.
- Use fake/sandbox credentials in tests; never hit live Firebase/Razorpay/SES/AWS endpoints in unit tests.

## Open Questions

- Code coverage thresholds per service (starting Phase 2).
- Selection of `k6` vs `Locust` for Phase 8 staging load tests.

## Related Documents

- [CI/CD Pipeline](../deployment/CI_CD_PIPELINE.md)
- [MVP Acceptance Criteria](MVP_ACCEPTANCE_CRITERIA.md)
- [Release Checklist](RELEASE_CHECKLIST.md)
