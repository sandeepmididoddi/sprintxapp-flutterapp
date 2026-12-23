# SprintX Feature Modules

**Status:** `APPROVED` module taxonomy | Modules below Phase 1 are `PLANNED`

## Purpose and Scope

Maps SprintX product capabilities into bounded modules, dependencies, permissions, and delivery phases.

## Module Catalogue

### Core Platform
| Module | Capabilities | Key Dependencies | Phase | Status |
|---|---|---|---|---|
| `auth` | Firebase token verification, internal user mapping, session/account lifecycle | Firebase Auth, PostgreSQL | Phase 2 | `PLANNED` |
| `users` | Profiles, onboarding, skills, preferences, privacy controls | `auth`, `media` | Phase 2–3 | `PLANNED` |
| `startups` | Startup profiles, teams, product launches, traction updates | `users`, `media` | Phase 3 | `PLANNED` |
| `feed` | Posts, media attachments, likes, comments, shares, moderation hooks | `users`, `startups`, `media` | Phase 3 | `PLANNED` |
| `network` | Following, professional connection requests, blocking | `users` | Phase 3 | `PLANNED` |
| `search` | PostgreSQL FTS + `pg_trgm` across users, startups, posts, events | Core domain tables | Phase 3 | `PLANNED` |
| `media` | S3 presigned uploads/downloads, metadata, async processing | S3, SQS Worker | Phase 3 | `PLANNED` |
| `chat` | 1:1 & group messaging, presence, receipts, reconnects | `services/realtime`, Redis, PostgreSQL | Phase 4 | `PLANNED` |
| `notifications` | Outbox pattern, in-app inbox, FCM push, SES email | Worker, SQS, FCM, SES | Phase 4 | `PLANNED` |

### Ecosystem
| Module | Capabilities | Key Dependencies | Phase | Status |
|---|---|---|---|---|
| `communities` | Groups, channels, membership roles, group posts | `users`, `feed` | Phase 5 | `PLANNED` |
| `innovation` | Project & innovation showcases | `users`, `startups`, `media` | Phase 5 | `PLANNED` |
| `learning` | Articles, curated knowledge, resources | `users`, `media` | Phase 5 | `PLANNED` |
| `jobs` | Talent & job listings, applications | `users`, `startups` | Phase 5 | `PLANNED` |
| `mentorship` | Mentor profiles, discovery, booking/requests | `users`, `notifications` | Phase 5 | `PLANNED` |
| `investors` | Investor profiles, funding discovery, startup matching | `users`, `startups` | Phase 5 | `PLANNED` |
| `hubs` | Universities, innovation hubs, accelerators, cohorts | `users`, `communities` | Phase 5 | `PLANNED` |
| `events` | Discovery, location/map view, schedules, organizer tools | `users`, MapLibre, `media` | Phase 6 | `PLANNED` |
| `payments` | Bookings, Razorpay orders, signatures, webhooks, refunds | `events`, Razorpay | Phase 6 | `PLANNED` |
| `tickets` | Unique opaque/signed QR tickets, atomic one-time check-in | `payments`, `events` | Phase 6 | `PLANNED` |
| `marketplace` | Subject to approved product scope | TBD | TBD | `PROPOSED` |

### Administration
| Module | Capabilities | Key Dependencies | Phase | Status |
|---|---|---|---|---|
| `admin` | User management, RBAC assignment, platform analytics | `auth`, `audit` | Phase 2–6 | `PLANNED` |
| `moderation` | Reports, abuse queues, content takedowns, suspensions | `feed`, `communities`, `audit` | Phase 3–6 | `PLANNED` |
| `audit` | Append-only audit trail for sensitive & admin actions | PostgreSQL | Phase 2 | `PLANNED` |
| `announcements` | Controlled broadcasts via notification worker | `notifications`, `admin` | Phase 4–6 | `PLANNED` |

### Future Intelligence
| Module | Capabilities | Key Dependencies | Phase | Status |
|---|---|---|---|---|
| `ai` | Gemini discovery, recommendations, semantic search (`pgvector`), MCP tools | `services/ai`, internal APIs | Phase 7 | `PLANNED` |

## Open Questions

- Exact boundary and revenue model for the proposed `marketplace` module.
- Whether `communities` launches before or after `events` in the public MVP.

## Related Documents

- [Product Requirements](PRODUCT_REQUIREMENTS.md)
- [Backend Architecture](../architecture/BACKEND_ARCHITECTURE.md)
- [Phased Roadmap](../implementation/PHASED_ROADMAP.md)
