# Screen Inventory (Screen-First Workflow)

**Status:** `PROPOSED` template — no product UI screenshots have been approved or provided yet.

## Purpose and Scope

Tracks every Flutter and Next.js screen before implementation. Under SprintX's **screen-first** rule (Section 7), engineers must **not** invent UI details unsupported by approved screenshots or written requirements.

## Required Fields per Screen

1. Screen ID, Name, Platform (`mobile` / `web-user` / `web-admin`), Route
2. Purpose, Intended User, Entry Point, Back-Navigation
3. Required Role / Permissions
4. Visible Components & User Interactions
5. States: `loading`, `empty`, `error`, `offline`, `success`, `permission-denied`
6. API & Data Dependencies, Validation Rules
7. Accessibility & Responsive Behavior
8. Screen-Level Acceptance Criteria & Implementation Status

## Current Inventory

| Screen ID | Name | Platform | Route | Role | Entry Point | Components / Actions | API Dependencies | States | Acceptance Criteria | Status |
|---|---|---|---|---|---|---|---|---|---|---|
| `FND-MOB-001` | Foundation Shell | `mobile` | `/` | `visitor` | App launch | Brand title, environment badge, API health status trigger/indicator | `GET /api/v1/health` (optional check) | loading, ok, error | Boots cleanly, uses design tokens, passes widget test | `IMPLEMENTED` |
| `FND-WEB-001` | User Web Foundation Shell | `web-user` | `/` | `visitor` | Browser root | Brand title, phase notice, API status link | `GET /api/v1/health` (optional) | loading, ok, error | Builds strictly in TS, accessible landmarks | `IMPLEMENTED` |
| `FND-ADM-001` | Admin Web Foundation Shell | `web-admin` | `/` | `visitor` (placeholder only) | Admin browser root | Admin workspace placeholder notice | None (auth in Phase 2) | static | Builds strictly in TS, clearly separated from user app | `IMPLEMENTED` |
| `TBD` | Product screens (Auth, Feed, Profile, Startups, Chat, Events, Payments, Admin) | `mobile` / `web` | TBD | TBD | TBD | Awaiting approved screenshots/designs | TBD | TBD | TBD | `PLANNED` |

## Open Questions

- Share approved Figma links or screenshots to populate Phase 2 (Auth & Onboarding) screen records before UI coding begins.
- Confirm shared navigation shell conventions (bottom tabs on mobile, top/side nav on web).

## Related Documents

- [Frontend Architecture](../architecture/FRONTEND_ARCHITECTURE.md)
- [User Journeys](USER_JOURNEYS.md)
- [Development Workflow](../engineering/DEVELOPMENT_WORKFLOW.md)
