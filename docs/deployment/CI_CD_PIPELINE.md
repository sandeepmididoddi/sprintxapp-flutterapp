# CI/CD Pipeline

**Status:** Local-safe CI checks `IMPLEMENTED` (`.github/workflows/ci.yml`) | CD to AWS `PLANNED`

## Purpose and Scope

Defines SprintX's GitHub Actions CI/CD workflow using OIDC federation to AWS (no long-lived AWS access keys).

## GitHub Actions Deployment Pipeline

```mermaid
flowchart LR
    PR["Pull Request / Push"] --> Checks["Quality Checks (Lint, Format, Typecheck)"]
    Checks --> Tests["Unit & Integration Tests"]
    Tests --> Sec["Dependency & Container Scans (PLANNED)"]
    Sec --> Build["Docker Build & Push to ECR (PLANNED)"]
    Build --> OIDC["AWS Auth via GitHub OIDC (PLANNED)"]
    OIDC --> Dev["Deploy Dev + Smoke Tests"]
    Dev --> Stg["Deploy Staging + Smoke Tests"]
    Stg --> Gate{"Manual Approval Gate"}
    Gate --> Prod["Deploy Production (ECS Rolling)"]
    Prod --> Smoke["Post-Deploy Smoke Tests"]
    Smoke -->|Fail| Rollback["Rollback ECS Task Definition"]
```

## Implemented in Phase 1 (`.github/workflows/ci.yml`)

- Python services (`services/api`, `services/realtime`, `services/worker`): `uv` install, `ruff check`, `pytest`.
- Web monorepo (`apps/web`): `pnpm` install, `typecheck`, `lint`, `test`, `build`.
- Flutter (`apps/mobile`): `flutter pub get`, `flutter analyze`, `flutter test`.
- **Zero AWS deployment or cloud provisioning occurs in Phase 1.**

## Open Questions

- GitHub Actions AWS OIDC IAM role ARNs and ECR repository naming once AWS accounts are created.
- Security scanner selection (Trivy, CodeQL, `pip-audit`, `pnpm audit`).

## Related Documents

- [AWS Deployment](AWS_DEPLOYMENT.md)
- [Release Checklist](../implementation/RELEASE_CHECKLIST.md)
- [Testing Strategy](../implementation/TESTING_STRATEGY.md)
