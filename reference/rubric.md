# Expert Readiness Rubric

> How do you know you're done? Here's the scorecard. Score yourself honestly — nobody else will see this.

Each competency has four levels. You're "expert" when you're at **level 3 or 4 across ≥ 80% of rows** and not at level 1 anywhere.

**Levels:**
- **1 — Novice:** heard of it
- **2 — Intermediate:** can do with documentation open
- **3 — Proficient:** can do from memory, can explain tradeoffs
- **4 — Expert:** can *teach* it, owns the failure modes, has strong opinions

---

## 🧱 Core ECS

| Competency | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| Task definition vs task vs service | ☐ | ☐ | ☐ | ☐ |
| Task lifecycle states in order | ☐ | ☐ | ☐ | ☐ |
| Task role vs execution role | ☐ | ☐ | ☐ | ☐ |
| awsvpc networking model | ☐ | ☐ | ☐ | ☐ |
| ALB integration (target groups, health checks, draining) | ☐ | ☐ | ☐ | ☐ |
| Deployment types (rolling, blue/green, external) | ☐ | ☐ | ☐ | ☐ |
| Deployment circuit breaker | ☐ | ☐ | ☐ | ☐ |
| ECS Exec | ☐ | ☐ | ☐ | ☐ |
| Service Connect | ☐ | ☐ | ☐ | ☐ |
| Fargate vs EC2 tradeoff articulation | ☐ | ☐ | ☐ | ☐ |

---

## 📊 Scaling

| Competency | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| Target Tracking mechanics + gotchas | ☐ | ☐ | ☐ | ☐ |
| Step Scaling configuration | ☐ | ☐ | ☐ | ☐ |
| Scheduled scaling patterns | ☐ | ☐ | ☐ | ☐ |
| When to combine scaling strategies | ☐ | ☐ | ☐ | ☐ |
| Metric selection (CPU vs req-per-target vs custom) | ☐ | ☐ | ☐ | ☐ |
| Scale-in thrashing diagnosis + fix | ☐ | ☐ | ☐ | ☐ |
| Capacity providers (strategy, weights, base) | ☐ | ☐ | ☐ | ☐ |
| Cluster auto-scaling with CAS | ☐ | ☐ | ☐ | ☐ |
| FARGATE_SPOT interruption handling | ☐ | ☐ | ☐ | ☐ |
| "Scaled to zero at peak" — 3 root causes | ☐ | ☐ | ☐ | ☐ |
| Scaling under cold-start constraints | ☐ | ☐ | ☐ | ☐ |
| Custom metrics via EMF | ☐ | ☐ | ☐ | ☐ |

---

## 🌐 Networking

| Competency | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| ENI attachment + subnet IP planning | ☐ | ☐ | ☐ | ☐ |
| Security group per task | ☐ | ☐ | ☐ | ☐ |
| VPC endpoints for ECR/S3/logs (private subnet patterns) | ☐ | ☐ | ☐ | ☐ |
| NAT gateway cost implications | ☐ | ☐ | ☐ | ☐ |
| ENI trunking (when + why) | ☐ | ☐ | ☐ | ☐ |
| Service Connect vs Cloud Map vs App Mesh | ☐ | ☐ | ☐ | ☐ |
| Cross-AZ placement strategies | ☐ | ☐ | ☐ | ☐ |

---

## 🔒 Security

| Competency | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| Least-privilege task role design | ☐ | ☐ | ☐ | ☐ |
| Secrets Manager + SSM Parameter Store patterns | ☐ | ☐ | ☐ | ☐ |
| KMS for secrets encryption | ☐ | ☐ | ☐ | ☐ |
| Image scanning (ECR enhanced, Inspector) | ☐ | ☐ | ☐ | ☐ |
| Read-only root filesystem | ☐ | ☐ | ☐ | ☐ |
| IMDSv2 enforcement on EC2 | ☐ | ☐ | ☐ | ☐ |
| VPC Flow Logs + Container Insights for audit | ☐ | ☐ | ☐ | ☐ |

---

## 💰 Cost & Performance

| Competency | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| Right-sizing from Container Insights | ☐ | ☐ | ☐ | ☐ |
| Savings Plans (Compute) for Fargate | ☐ | ☐ | ☐ | ☐ |
| Graviton/ARM migration | ☐ | ☐ | ☐ | ☐ |
| FARGATE_SPOT mix strategy | ☐ | ☐ | ☐ | ☐ |
| Cost modeling before architecture decisions | ☐ | ☐ | ☐ | ☐ |
| Compute Optimizer for ECS | ☐ | ☐ | ☐ | ☐ |

---

## 🔭 Observability

| Competency | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| Container Insights setup + reading | ☐ | ☐ | ☐ | ☐ |
| Structured logging + EMF | ☐ | ☐ | ☐ | ☐ |
| Distributed tracing (X-Ray / OpenTelemetry) | ☐ | ☐ | ☐ | ☐ |
| FireLens to custom sinks | ☐ | ☐ | ☐ | ☐ |
| Service-level SLIs/SLOs for containerized services | ☐ | ☐ | ☐ | ☐ |

---

## 🏗️ Architecture & Platform

| Competency | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| Multi-AZ design (placement + scaling) | ☐ | ☐ | ☐ | ☐ |
| Multi-region active-active | ☐ | ☐ | ☐ | ☐ |
| Multi-account platform (Control Tower, OUs) | ☐ | ☐ | ☐ | ☐ |
| IaC patterns (Terraform, CDK, CloudFormation) | ☐ | ☐ | ☐ | ☐ |
| CI/CD integration (GitHub Actions, CodePipeline) | ☐ | ☐ | ☐ | ☐ |
| ECS vs EKS vs Lambda decision framework | ☐ | ☐ | ☐ | ☐ |
| ECS Anywhere use cases | ☐ | ☐ | ☐ | ☐ |

---

## 🧪 Hands-on Signals (done / not done)

These are binary — either you've shipped it or you haven't:

- [ ] Deployed a production-serving ECS service used by real users
- [ ] Diagnosed and fixed a scaling incident in production
- [ ] Written reusable IaC modules for ECS services (used by other teams)
- [ ] Migrated a service between Fargate and EC2 (either direction)
- [ ] Implemented blue/green deployment with CodeDeploy and tested rollback
- [ ] Set up a custom metric-driven scaling policy
- [ ] Load-tested a service and tuned scaling to hit a specific SLO
- [ ] Designed a cross-region DR architecture
- [ ] Presented an architectural decision record (ADR) for an ECS design choice
- [ ] Mentored a junior through their first ECS deployment

---

## 🎤 Architecture decision signals

You can, in a 45-minute interview whiteboard, produce:

- **Cost-optimized ETL on ECS** — Spot-heavy, bursty batch workload; explain queue depth scaling, Spot handling, idempotency
- **Multi-region highly available API** — with Route 53, cross-region replication, RPO/RTO numbers
- **ECS platform for 50+ teams** — namespacing, guardrails, SCPs, shared services, self-service
- **Real-time websocket service** — stickiness, scaling on connection count, graceful drain under load
- **Migration path from Lambda/ECS/EKS** to the other two — with decision tree and tradeoffs

---

## 📈 Performance targets (concrete numbers to hit)

At expert level, you should have designed or run services that meet numbers like these:

| Metric | Target |
|---|---|
| Task start time (Fargate) | < 45s P50, < 90s P99 |
| Scale-out time (load spike → healthy new task) | < 3 min P50 |
| Deploy time (blue/green) | < 10 min for 20 tasks |
| Cost per million requests (varies hugely by workload) | You can model it |
| Service availability | 99.95% monthly (multi-AZ); 99.99% (multi-region) |
| Cost reduction via Spot/right-sizing vs on-demand | 40–70% on eligible workloads |

---

## 🏆 Stretch signals (staff+ territory)

- [ ] Written a public blog post / conference talk on an ECS topic
- [ ] Contributed to an open-source ECS tool (ecs-cli, Copilot, etc.)
- [ ] Built internal tooling that abstracts ECS for your org
- [ ] AWS Solutions Architect Professional certification (the containers questions are non-trivial)
- [ ] AWS DevOps Engineer Professional certification

---

## 🎯 Self-scoring

| Rows at Level 3+ | Verdict |
|---|---|
| < 50% | Intermediate. Keep going. |
| 50–79% | Advanced. You can own services in production. |
| 80–95% | Expert. You should be making architectural calls. |
| 95%+ with staff+ signals | Principal/Staff-track. Teach others. |

---

→ Back to [README](../README.md)
