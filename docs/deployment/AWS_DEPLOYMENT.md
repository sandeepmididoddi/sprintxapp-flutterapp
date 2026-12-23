# AWS Deployment Topology

**Status:** `APPROVED` target topology (`ap-south-1`, Mumbai) | **Not yet provisioned**

## Purpose and Scope

Describes the planned AWS production topology for SprintX. No billable AWS resources are created during Phase 1 Foundation.

## AWS Deployment Topology Diagram

```mermaid
flowchart TB
    Users["Mobile / Web / Admin Users"] --> R53["Route 53 (DNS)"]
    R53 --> CF["CloudFront (CDN for Media & Static)"]
    R53 --> WAF["AWS WAF"]
    WAF --> ALB["Application Load Balancer (Public Subnets)"]

    subgraph VPC["SprintX VPC — ap-south-1 (Mumbai)"]
        subgraph Pub["Public Subnets (Multi-AZ)"]
            ALB
            NAT["NAT Gateway"]
        end

        subgraph PrivApp["Private App Subnets (Multi-AZ) — ECS Fargate"]
            API["services/api"]
            RT["services/realtime (WS)"]
            WRK["services/worker"]
            AI["services/ai (PLANNED)"]
        end

        subgraph PrivData["Private Data Subnets (Multi-AZ)"]
            RDS[("RDS PostgreSQL")]
            REDIS[("ElastiCache Redis")]
        end
    end

    CF --> S3[("S3 Private Media Bucket")]
    ALB --> API & RT
    API --> RDS & S3 & SQS["SQS + DLQ"] & EB["EventBridge"]
    RT --> REDIS & RDS
    SQS --> WRK --> RDS
    WRK --> SES["Amazon SES"]
    API & WRK & RT --> SM["Secrets Manager / KMS"]
    API & WRK & RT --> CW["CloudWatch Logs & Metrics"]
    ECR["Amazon ECR"] -.-> PrivApp
    CT["CloudTrail"] -.-> VPC
```

## Service Mapping

- **Compute:** ECS Fargate (`services/api`, `services/realtime`, `services/worker`, future `services/ai`).
- **Networking:** Multi-AZ VPC with public (ALB/NAT), private app (ECS), and private data (RDS/Redis) subnets.
- **Storage & Delivery:** Private S3 bucket behind CloudFront with Origin Access Control.
- **Registry & Security:** ECR for container images, KMS for encryption, Secrets Manager for runtime secrets, least-privilege IAM task roles.
- **Observability:** CloudWatch Logs/Metrics/Alarms + CloudTrail audit history.

## Open Questions

- Exact ECS vCPU/memory task definitions and NAT Gateway count (1 vs Multi-AZ) per environment (`dev` vs `prod`).
- Next.js web/admin hosting model (ECS Fargate container vs AWS Amplify/CloudFront+static where compatible).

## Related Documents

- [Infrastructure & Terraform](INFRASTRUCTURE_TERRAFORM.md)
- [CI/CD Pipeline](CI_CD_PIPELINE.md)
- [Environment Strategy](ENVIRONMENT_STRATEGY.md)
- [Scaling & Capacity Plan](../operations/SCALING_AND_CAPACITY_PLAN.md)
