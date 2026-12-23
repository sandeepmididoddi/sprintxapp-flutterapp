# Security Architecture

**Status:** `APPROVED` security baseline | Controls implemented progressively across Phases 2–8

## Purpose and Scope

Defines SprintX's trust boundaries, threat model highlights, encryption, secrets management, network isolation, IAM, WAF, and audit logging controls.

> **Important:** Do **not** claim end-to-end encryption, ISO/SOC2 certification, or regulatory compliance unless implementation and independent evidence exist.

## Trust Boundaries

1. **Public Internet → Edge:** Route 53 → AWS WAF → CloudFront / ALB (TLS 1.2+ mandatory).
2. **Edge → Application Tier:** ECS Fargate tasks inside private subnets accepting traffic only from ALB security groups.
3. **Application → Data Tier:** RDS PostgreSQL & ElastiCache Redis isolated in private subnets with no public IP and strict security groups.
4. **Application → External Providers:** Outbound HTTPS to Firebase, Razorpay, SES, MapLibre provider, and future Gemini APIs.
5. **AI/MCP Boundary:** `services/ai` accesses data solely via authenticated, permission-scoped internal APIs — never raw database credentials.

## Key Security Controls

- **Encryption:** TLS in transit; AWS KMS encryption at rest for RDS, S3, SQS, EBS, and Secrets Manager.
- **Secrets:** AWS Secrets Manager (zero long-lived secrets in source control, Docker images, mobile apps, or `NEXT_PUBLIC_*`).
- **IAM:** Least-privilege ECS task roles; GitHub Actions uses **OIDC** short-lived credentials instead of static AWS keys.
- **File Security:** Private S3 buckets, short-lived presigned URLs, MIME/size validation, planned malware scanning.
- **Application Security:** Pydantic validation, parameterized SQL, server-side RBAC, CSRF/CORS restrictions, webhook HMAC verification, atomic ticket check-ins.
- **Monitoring & Audit:** CloudTrail for AWS API actions, CloudWatch structured logs & alarms, append-only `audit_logs` table (Phase 2+) for admin/moderation/payment actions.

## Threat Focus Areas

- Broken object-level authorization (IDOR) on profiles, chats, tickets, and startup admin actions.
- Payment/webhook spoofing or replay attacks.
- Duplicate QR ticket check-in (prevented by atomic conditional DB update).
- Malicious file uploads via presigned S3 URLs.
- Abuse/spam on feed, chat, auth, and search endpoints.
- Prompt injection / data exfiltration in future Phase 7 AI/MCP workflows.

## Open Questions

- Security scanning toolchain (e.g., Dependabot, Trivy, CodeQL, `bandit`/`pip-audit`) for Phase 8 readiness.
- External penetration testing schedule prior to public launch.

## Related Documents

- [Authentication & Authorization](AUTHENTICATION_AUTHORIZATION.md)
- [Data Privacy](DATA_PRIVACY.md)
- [API Security](../api/API_SECURITY.md)
