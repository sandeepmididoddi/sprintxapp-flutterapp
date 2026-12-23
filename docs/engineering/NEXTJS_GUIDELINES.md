# Next.js Engineering Guidelines

**Status:** `APPROVED` | Applied in `apps/web/`

## Purpose and Scope

Standards for the SprintX `pnpm` Next.js monorepo containing separate user (`apps/user`) and admin (`apps/admin`) applications plus shared packages.

## Approved Rules

- **Strict TypeScript:** Enable `strict: true` and `noUncheckedIndexedAccess: true` in `@sprintx/config`. Avoid `any`.
- **Separate Apps:** Keep user-facing routes and admin operations in separate deployable Next.js apps (`apps/user`, `apps/admin`) to reduce bundle exposure and tighten security policies.
- **Shared Packages:** Place only truly shared code in:
  - `@sprintx/ui` — reusable accessible React primitives & design tokens
  - `@sprintx/api-client` — typed fetch/HTTP client targeting `/api/v1/`
  - `@sprintx/types` — shared API DTO interfaces
  - `@sprintx/config` — shared TypeScript & ESLint configs
- **Environment Vars:** Only non-secret public values belong in `NEXT_PUBLIC_*`. Never expose secrets in client bundles.
- **Auth & RBAC (Phase 2+):** Protect routes cleanly in middleware/server layouts, while remembering the backend is always authoritative.
- **Accessibility:** Semantic HTML landmarks, keyboard navigation, focus states, WCAG-friendly contrast, and responsive layouts.

## Verification Commands

```bash
cd apps/web
pnpm typecheck
pnpm lint
pnpm test
pnpm build
```

## Open Questions

- Confirm whether Tailwind CSS or CSS Modules/vanilla tokens will be adopted once brand designs arrive.
- Select E2E test runner (e.g., Playwright) in Phase 2+.

## Related Documents

- [Frontend Architecture](../architecture/FRONTEND_ARCHITECTURE.md)
- [Project Structure](PROJECT_STRUCTURE.md)
- [Testing Strategy](../implementation/TESTING_STRATEGY.md)
