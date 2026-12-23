# Frontend Architecture

**Status:** `APPROVED` baseline | Foundation shells `IMPLEMENTED`

## Purpose and Scope

Defines architecture for SprintX's Flutter mobile app and shared Next.js monorepo (`user` and `admin` web apps), enforcing the **screen-first** workflow.

## Architecture Diagram

```mermaid
flowchart TB
    subgraph Mobile["apps/mobile (Flutter & Dart)"]
        MUI["Presentation (Screens / Widgets)"]
        MState["Riverpod State & Controllers"]
        MRoute["GoRouter Navigation"]
        MDomain["Domain Models & Use Cases"]
        MData["Repositories & Dio API Client"]
        MStore["Secure Storage"]
        MUI --> MState --> MDomain --> MData
        MUI --> MRoute
        MData --> MStore
    end

    subgraph Web["apps/web (Next.js + TypeScript Monorepo)"]
        WUser["apps/user (Next.js App Router)"]
        WAdmin["apps/admin (Next.js App Router)"]
        PkgUI["packages/ui (Design System)"]
        PkgClient["packages/api-client (Typed HTTP)"]
        PkgTypes["packages/types (Shared DTOs)"]
        PkgCfg["packages/config (TS / ESLint)"]
        WUser --> PkgUI & PkgClient & PkgTypes
        WAdmin --> PkgUI & PkgClient & PkgTypes
        PkgClient --> PkgTypes
    end

    MData --> API["services/api (/api/v1/)"]
    PkgClient --> API
```

## Mobile (`apps/mobile`)

- Feature-first layout under `lib/features/<feature>/` (`presentation/`, `application/`, `domain/`, `data/`).
- Shared foundation under `lib/core/` (`config/`, `network/`, `router/`, `theme/`, `storage/`).
- Riverpod for DI and state, GoRouter for declarative routing, Dio for HTTP requests with typed error mapping.
- No business logic or raw HTTP calls inside widgets. No hardcoded production URLs or secrets.

## Web & Admin (`apps/web`)

- Separate Next.js applications (`apps/user`, `apps/admin`) sharing only genuinely reusable packages (`@sprintx/ui`, `@sprintx/api-client`, `@sprintx/types`, `@sprintx/config`).
- Strict TypeScript (`strict: true`, `noUncheckedIndexedAccess: true`).
- Auth-aware route protection & RBAC gates in Phase 2+, backed by server-side authorization.

## Screen-First Workflow

Every new screen requires a row in [SCREEN_INVENTORY.md](../product/SCREEN_INVENTORY.md) covering purpose, role, states, API dependencies, validation, accessibility, and acceptance criteria **before** code is written.

## Open Questions

- Shared brand color palette, typography, and design tokens once Figma assets are provided.
- Responsive breakpoint matrix and localization (i18n) strategy.

## Related Documents

- [Flutter Guidelines](../engineering/FLUTTER_GUIDELINES.md)
- [Next.js Guidelines](../engineering/NEXTJS_GUIDELINES.md)
- [Screen Inventory](../product/SCREEN_INVENTORY.md)
