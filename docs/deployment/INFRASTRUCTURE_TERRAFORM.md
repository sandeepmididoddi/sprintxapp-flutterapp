# Infrastructure as Code (Terraform)

**Status:** `APPROVED` strategy | Directory placeholders created; modules & provisioning `PLANNED` (Phase 8 / pre-staging approval)

## Purpose and Scope

Defines how SprintX manages AWS infrastructure reproducibly using Terraform without drift or manual console changes.

## Directory Layout

```text
infrastructure/terraform/
├── modules/              # Reusable modules (vpc, ecs, rds, redis, s3, sqs, alb, iam, ...)
└── environments/
    ├── dev/              # Development environment stack
    ├── staging/          # Staging environment stack
    └── production/       # Production environment stack (strict approval gates)
```

## Standards

- **Remote State:** Encrypted S3 backend with DynamoDB state locking (or native S3 locking where supported) per environment, strictly separated.
- **Region:** Default `ap-south-1` (Mumbai).
- **Secrets:** Reference Secrets Manager ARNs; never pass plaintext passwords into `.tf` files or committed `.tfvars`.
- **Lifecycle:** Protect stateful resources (RDS, S3, KMS keys) with `prevent_destroy = true` in staging/production.
- **Validation:** Run `terraform fmt -check`, `terraform validate`, and `terraform plan` in CI; require human review before `apply` to staging/production.

## Open Questions

- Exact AWS account layout (single account w/ isolated VPCs vs AWS Organizations separate accounts per env).
- Module granularity and tagging taxonomy (`Environment`, `Service`, `Owner`, `ManagedBy`).

## Related Documents

- [AWS Deployment](AWS_DEPLOYMENT.md)
- [Environment Strategy](ENVIRONMENT_STRATEGY.md)
- [CI/CD Pipeline](CI_CD_PIPELINE.md)
