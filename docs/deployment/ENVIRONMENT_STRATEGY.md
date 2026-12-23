# Environment Strategy

**Status:** `APPROVED` baseline

## Purpose and Scope

Defines strict isolation and configuration rules across `local`, `dev`, `staging`, and `production`.

## Environments

| Environment | Purpose | Data & Credentials | Hosting |
|---|---|---|---|
| `local` | Developer workstation | Synthetic seed data only; `.env` from `.env.example` | Host + `docker-compose.yml` |
| `dev` | Continuous integration & early feature testing | Non-production test data; separate Firebase/Razorpay test keys | AWS `ap-south-1` (low-cost sizing) |
| `staging` | Pre-release QA, migrations, load & smoke tests | Production-like topology; test payment mode only | AWS `ap-south-1` |
| `production` | Live SprintX users & real transactions | Real data, live keys in Secrets Manager, strict access & approvals | AWS `ap-south-1` (Multi-AZ) |

## Isolation Rules

- Never share databases, Redis clusters, S3 buckets, SQS queues, Firebase projects, or Razorpay live keys between production and lower environments.
- Never copy raw production PII into local/dev environments without anonymization.
- Environment-specific config is injected via environment variables / Secrets Manager, never baked into container images or mobile binaries.

## Open Questions

- Domain naming convention across `dev`, `staging`, and `production` (`api.dev.*` vs `dev-api.*`).
- Mobile flavor setup (Android product flavors / iOS schemes) for switching Firebase projects cleanly.

## Related Documents

- [Infrastructure & Terraform](INFRASTRUCTURE_TERRAFORM.md)
- [CI/CD Pipeline](CI_CD_PIPELINE.md)
- [Security Architecture](../security/SECURITY_ARCHITECTURE.md)
