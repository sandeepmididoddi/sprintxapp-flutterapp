# Backup and Disaster Recovery

**Status:** `PLANNED` (concrete RTO/RPO targets require approval before production — Section 35)

## Purpose and Scope

Outlines backup, recovery, restore testing, and disaster recovery expectations for SprintX stateful systems.

## Stateful Asset Protection

| Asset | Planned Protection Strategy | Status |
|---|---|---|
| RDS PostgreSQL | Automated daily backups, Point-in-Time Recovery (PITR), deletion protection, Multi-AZ failover in prod | `PLANNED` |
| Amazon S3 (media) | Bucket versioning, private ACLs, lifecycle policies, optional cross-region replication | `PLANNED` |
| ElastiCache Redis | Ephemeral cache/pub-sub only — **never** source of truth; state reconstructs from PostgreSQL | `APPROVED` |
| Terraform State | Versioned, encrypted S3 bucket with access logging | `PLANNED` |
| Secrets Manager | Automated rotation where supported; least-privilege recovery policies | `PLANNED` |

## Restore Testing Discipline

- Backups are **unverified** until restored into an isolated test environment.
- Schedule regular restore drills prior to production launch and after major schema changes; record measured restore duration against approved RTO/RPO.
- Document step-by-step runbooks for RDS PITR, SQS DLQ replay, and ECS task rollback.

## Open Questions

- Approved **RTO** (Recovery Time Objective) and **RPO** (Recovery Point Objective) targets.
- Backup retention duration (e.g., 7/14/35 days automated + monthly snapshots).
- Whether cross-region DR outside `ap-south-1` is required (and its data-residency impact).

## Related Documents

- [AWS Deployment](AWS_DEPLOYMENT.md)
- [Database Design](../database/DATABASE_DESIGN.md)
- [Incident Response](../operations/INCIDENT_RESPONSE.md)
