# Project A — Microservices E-commerce

**Phase:** 1 (end-of-phase capstone)
**Duration:** 1–2 weeks
**Cost to run:** ~$3–5/day if kept up; destroy between sessions

---

## The brief

Build a 3-service e-commerce backend on ECS Fargate with CI/CD, behind a single ALB.

## Services

1. **`catalog-svc`** — read-heavy, returns product data
2. **`orders-svc`** — write-heavy, accepts orders, calls `catalog-svc` for validation
3. **`notifications-svc`** — async worker, consumes an SQS queue populated by `orders-svc`

## Architecture

```
Internet → ALB (path rules)
           ├── /catalog/*   → catalog-svc
           ├── /orders/*    → orders-svc (sync)
           └── (worker)     ← orders-svc pushes to SQS → notifications-svc
```

## Requirements

- [ ] Each service in its own ECR repo, immutable tags (git SHA)
- [ ] Each service has its own task role with least-privilege (only orders-svc can SQS:SendMessage)
- [ ] All services use `awsvpc` in private subnets with VPC endpoints (no NAT)
- [ ] catalog-svc on 100% FARGATE (critical path)
- [ ] orders-svc on base=2 FARGATE + FARGATE_SPOT weighted
- [ ] notifications-svc on 100% FARGATE_SPOT (worker, idempotent)
- [ ] Target Tracking scaling on `ALBRequestCountPerTarget` for sync services
- [ ] Target Tracking scaling on queue-depth-per-task for notifications-svc
- [ ] Deployment circuit breaker on all three
- [ ] GitHub Actions pipeline with OIDC, scan gate, smoke test
- [ ] Container Insights enabled, dashboards per service
- [ ] Tier-1 alarms wired to SNS (no pager target needed for lab)

## Stretch goals

- [ ] Service Connect for service-to-service calls (remove internal ALB hops)
- [ ] X-Ray tracing across all three services
- [ ] Structured logs with trace IDs

## Deliverables

1. Terraform code in a `projects/A-microservices/infra/` subdirectory
2. App code per service (Python/Node/Go — your pick)
3. GitHub Actions workflows
4. Architecture diagram (draw.io or Mermaid in README)
5. Deploy it end-to-end, take a screenshot of `describe-services` for each showing healthy deployment
6. ADR: "Why I chose capacity provider mix X for each service"

## Evaluation

Expert signal: you can explain each architectural choice without saying "because the module told me to." You've hit at least three unexpected issues and documented the fixes in a `lessons-learned.md`.
