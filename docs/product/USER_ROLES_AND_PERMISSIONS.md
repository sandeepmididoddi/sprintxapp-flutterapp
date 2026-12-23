# User Roles and Permissions

**Status:** `PROPOSED` baseline matrix — final matrix requires product owner sign-off (Section 35).

## Purpose and Scope

Defines SprintX personas, platform roles, high-level permission boundaries, and authorization enforcement principles.

## Enforcement Principles

- **Backend Authoritative:** All authorization checks run server-side inside `services/api` and `services/realtime`. Hiding UI elements is never security.
- **Internal Identity:** Roles attach to internal SprintX user UUIDs, never raw Firebase UIDs alone.
- **Least Privilege:** Users receive minimum permissions needed for their role; admin actions require elevated scopes and generate audit logs.
- **Multi-Role Support:** A single user may hold a base role (`member`) plus domain roles (e.g., `founder` and `organizer`).

## Candidate Role Catalogue

| Role | Description | Typical Access |
|---|---|---|
| `visitor` | Unauthenticated user | Public landing/discovery views explicitly marked public |
| `member` | Standard registered user | Own profile, public discovery, feed interaction, connections, chat, event registration |
| `founder` | Verified/declared startup founder | `member` + create/manage startup profile, team invites, launches, job postings |
| `investor` | Investor persona | `member` + investor profile & startup/funding discovery workflows |
| `mentor` | Mentor/advisor persona | `member` + mentor profile & mentorship request management |
| `recruiter` | Hiring persona | `member` + job listings & candidate pipeline for authorized organizations |
| `organizer` | Event organizer | `member` + create/manage owned events, ticket tiers, attendee lists, QR check-in |
| `moderator` | Trust & safety staff | Review reports, hide/restore flagged content, warn/flag accounts (audited) |
| `admin` | Platform administrator | User/role management, event/community overrides, announcements, analytics, audit logs |

## High-Level Permission Matrix (Draft — `PROPOSED`)

| Action | Visitor | Member | Founder | Organizer | Moderator | Admin |
|---|---|---|---|---|---|---|
| View public profiles/startups/events | Yes | Yes | Yes | Yes | Yes | Yes |
| Edit own profile & settings | No | Yes | Yes | Yes | Yes | Yes |
| Create/edit own startup | No | Conditional | Yes | Conditional | No | Override |
| Post, like, comment, follow, chat | No | Yes | Yes | Yes | Yes | Yes |
| Register/pay for event & view own ticket | No | Yes | Yes | Yes | Yes | Yes |
| Create event & scan QR tickets (own event) | No | No | Conditional | Yes | No | Override |
| Review abuse reports & moderate content | No | No | No | No | Yes | Yes |
| Manage user roles / suspensions | No | No | No | No | Flag only | Yes |
| View audit logs & platform analytics | No | No | No | Own events | Scoped | Yes |

## Open Questions

- Verification workflow for `founder`, `investor`, `mentor`, `recruiter`, and `organizer` badges/roles.
- Sub-roles inside `admin` (e.g., `super_admin`, `support`, `finance_ops`) and mandatory MFA policy.
- Organization/team-level RBAC (e.g., multiple editors on a startup or university hub).

## Related Documents

- [Authentication & Authorization](../security/AUTHENTICATION_AUTHORIZATION.md)
- [API Security](../api/API_SECURITY.md)
- [Product Requirements](PRODUCT_REQUIREMENTS.md)
