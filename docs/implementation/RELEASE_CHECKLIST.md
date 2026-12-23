# Release Checklist

**Status:** `APPROVED` template — execute for every `staging` and `production` release (Phases 2–8).

## Purpose and Scope

Provides the pre-release, deployment, smoke-test, rollback, and sign-off checklist.

## Pre-Release Validation

- [ ] Scope matches approved milestone/release notes; no unapproved changes in diff.
- [ ] All CI checks green (lint, format, typecheck, unit/integration tests, builds).
- [ ] Documentation updated (`API_ENDPOINTS.md`, `DATA_DICTIONARY.md`, `SCREEN_INVENTORY.md`, status labels).
- [ ] Database Alembic migrations reviewed for backwards compatibility and lock safety.
- [ ] Secrets/config verified in AWS Secrets Manager (zero secrets committed or hardcoded).
- [ ] Dependency and container vulnerability scans reviewed (no unresolved critical issues).
- [ ] Backup/PITR verified healthy prior to running production migrations.

## Deployment & Verification

- [ ] Manual production approval gate completed.
- [ ] Migrations applied cleanly (dry-run verified in `staging` first).
- [ ] ECS Fargate services rolled out cleanly (`api`, `realtime`, `worker`, `ai` if enabled).
- [ ] Post-deploy smoke tests executed (health endpoints, auth check, key user journeys, webhook endpoint responsiveness).
- [ ] CloudWatch logs, 5xx error rates, latency, SQS DLQ depth, and RDS metrics normal.

## Rollback Plan

- [ ] Previous known-good ECS task definition ARN recorded.
- [ ] Migration rollback/forward-fix plan documented.
- [ ] Feature flag kill-switch verified for high-risk modules.

## Sign-Off

- Release Version / Commit SHA: `TBD`
- Approved By / Timestamp (UTC): `TBD`
- Post-Release Notes & Known Limitations: `TBD`

## Open Questions

- Exact approver group and automated changelog tooling prior to first staging deployment.

## Related Documents

- [CI/CD Pipeline](../deployment/CI_CD_PIPELINE.md)
- [Backup & Disaster Recovery](../deployment/BACKUP_AND_DISASTER_RECOVERY.md)
- [Incident Response](../operations/INCIDENT_RESPONSE.md)
