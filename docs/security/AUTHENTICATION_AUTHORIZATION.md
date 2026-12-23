# Authentication & Authorization

**Status:** `APPROVED` design | Implementation: `PLANNED` (Phase 2)

## Purpose and Scope

Documents Firebase Authentication integration, internal SprintX identity mapping, token lifecycle, RBAC enforcement, admin access, and account lifecycle.

## Firebase Authentication Sequence

```mermaid
sequenceDiagram
    actor User
    participant Client as Flutter / Next.js Client
    participant FB as Firebase Authentication
    participant API as services/api (FastAPI)
    participant DB as RDS PostgreSQL

    User->>Client: Sign in (approved provider)
    Client->>FB: Authenticate user
    FB-->>Client: Firebase ID token (+ refresh token managed by SDK)
    Client->>API: Request with Authorization: Bearer <ID_TOKEN>
    API->>FB: Verify signature, expiry, issuer, audience (Admin SDK)
    FB-->>API: Valid claims (firebase_uid, email, email_verified)
    API->>DB: Lookup / create mapping in user_auth_identities -> users.id
    DB-->>API: Internal SprintX user (UUID, status, roles)
    API->>API: Check account status & resource permissions
    API-->>Client: Authorized response (or 401 / 403)
```

## Core Identity Rules

- **Internal User ID:** Every domain table references SprintX's internal `users.id` UUID, never `firebase_uid` directly.
- **Account Linking:** `user_auth_identities` links `(provider, provider_uid)` to a single internal user record.
- **Token Refresh & Expiry:** Managed by Firebase client SDKs; backend validates short-lived ID tokens on every request (and optionally checks revocation for sensitive admin/account actions).
- **Logout & Suspension:** Revoking refresh tokens in Firebase and setting `users.status = 'SUSPENDED'` blocks subsequent API and WebSocket access.
- **Admin Access & MFA:** Admin portal (`apps/admin`) requires explicit server-side admin roles; MFA enforcement policy to be confirmed before Phase 2 production rollout.
- **Account Deletion:** Triggered by verified user request; revokes auth identity, deletes/anonymizes PII per retention policy, and logs completion.

## Open Questions

- Exact Firebase sign-in providers enabled at launch (Google, Apple, Email/Password, Phone OTP).
- Mandatory MFA policy for `admin` and `moderator` accounts.
- Session/token revocation check frequency for high-risk endpoints.

## Related Documents

- [User Roles & Permissions](../product/USER_ROLES_AND_PERMISSIONS.md)
- [API Security](../api/API_SECURITY.md)
- [Security Architecture](SECURITY_ARCHITECTURE.md)
