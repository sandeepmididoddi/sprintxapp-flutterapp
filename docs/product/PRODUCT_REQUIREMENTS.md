# SprintX Product Requirements Document (PRD)

**Status:** `APPROVED` (vision & scope baseline) | Implementation: Phase 1 Foundation

## Purpose and Scope

Defines SprintX product goals, target users, functional and non-functional requirements, scope boundaries, and explicit exclusions.

## Product Goals

1. Connect founders, startups, investors, mentors, students, developers, recruiters, universities, and innovation hubs in one global ecosystem.
2. Combine professional networking (LinkedIn-style) with startup/product discovery (Product Hunt-style).
3. Support real-time communication, communities, opportunities, events, and backend-verified ticketing.
4. Preserve a clean, modular, secure foundation ready for phased delivery and future Gemini AI integration.

## Target Users

- **Entrepreneurs / Founders / Startup Teams:** Showcase startups, publish updates, recruit, raise awareness, host events.
- **Investors / Mentors / Advisors:** Discover vetted startups, connect with founders, offer mentorship.
- **Students / Developers / Professionals:** Build profiles, learn, follow ecosystems, apply to opportunities, attend events.
- **Recruiters / Talent:** Post roles and discover qualified ecosystem talent.
- **Universities / Innovation Hubs / Accelerators:** Manage cohorts, communities, showcases, and events.
- **Organizers / Moderators / Admins:** Run events with QR check-in, moderate content, enforce safety and platform integrity.

## Functional Requirements (Phased)

| Area | Requirement Summary | Target Phase | Status |
|---|---|---|---|
| Foundation | Repo layout, health checks, DB migration wiring, mobile/web shells, CI | Phase 1 | `IMPLEMENTED` |
| Identity & Onboarding | Firebase sign-in, backend token verification, internal user ID mapping, onboarding | Phase 2 | `PLANNED` |
| Social Core | Profiles, startups, feed, posts/media, likes/comments/shares, follows, connections, search | Phase 3 | `PLANNED` |
| Communication | WebSocket chat, presence, durable history, outbox notifications (in-app, FCM, SES) | Phase 4 | `PLANNED` |
| Ecosystem | Communities, projects/innovation, learning, jobs, mentorship, investors, hubs | Phase 5 | `PLANNED` |
| Events & Payments | Discovery, booking, Razorpay checkout, webhook verification, QR issuance & atomic check-in | Phase 6 | `PLANNED` |
| AI & MCP | Gemini discovery/recommendations and permission-scoped MCP tools | Phase 7 | `PLANNED` |
| Production Readiness | Security audit, load testing, DR drills, production gates | Phase 8 | `PLANNED` |

## Non-Functional Requirements

- **Security:** TLS in transit, encryption at rest, Firebase token verification, server-side RBAC, private S3 uploads, webhook signature validation.
- **Reliability:** Idempotent payments/bookings/webhooks, durable chat persistence, outbox notification delivery, DLQs for failed background jobs.
- **Data Integrity:** UUID primary keys where appropriate, UTC timestamps, integer paise for INR, FK constraints and Alembic migrations.
- **Scalability Target:** Designed initially for **100,000 registered users** (not 100,000 concurrent users). Actual sizing requires workload assumptions and load testing.
- **Accessibility & UX:** Responsive, accessible web and mobile interfaces; screen-first workflow from approved designs/requirements.
- **Residency:** Primary AWS hosting in `ap-south-1` (Mumbai); external processor data flows documented and verified before production.

## Out of Scope for Phase 1 Foundation

- Full Firebase authentication or user registration.
- Social feed, posts, chat, communities, jobs, or marketplace features.
- Razorpay payment integration or ticket generation.
- Gemini AI or MCP tool implementations.
- Provisioning billable AWS resources.

## Open Questions

- Final MVP module prioritization (which subset of Phases 2–6 ships in public launch v1).
- Marketplace scope approval (deferred until product definition).
- Verified concurrency/RPS targets and availability SLOs.

## Related Documents

- [Feature Modules](FEATURE_MODULES.md)
- [User Roles & Permissions](USER_ROLES_AND_PERMISSIONS.md)
- [Phased Roadmap](../implementation/PHASED_ROADMAP.md)
- [MVP Acceptance Criteria](../implementation/MVP_ACCEPTANCE_CRITERIA.md)
