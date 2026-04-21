# AWS ECS & Auto Scaling — Expert Mastery Path

> An opinionated, hands-on curriculum for mid-level AWS practitioners aiming for expert-level mastery of **Amazon ECS** and **container auto scaling**. Built for engineers who want to make architectural decisions, own production incidents, and design scaling systems that don't silently fail at 3am.

[![AWS](https://img.shields.io/badge/AWS-ECS-FF9900?logo=amazonaws&logoColor=white)](https://aws.amazon.com/ecs/)
[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Level](https://img.shields.io/badge/level-Intermediate%20→%20Expert-red.svg)](#)
[![Duration](https://img.shields.io/badge/duration-12--16%20weeks-green.svg)](#)

---

## 🎯 Who this is for

You're comfortable deploying containers. You've used ECS, maybe Fargate. You can read a task definition without flinching. But you want to:

- Design multi-region ECS architectures that survive AZ failures
- Debug *why* your service scaled to zero at peak hours
- Choose between capacity providers with real cost/latency tradeoffs in mind
- Pass a staff/principal-level system design interview focused on containers
- Own the scaling strategy for a production platform

If that's you, keep reading.

## 📚 Curriculum Structure

This is a **minimum viable plan (MVP)** followed by **two phased expansions**. Don't skip the MVP — it's where the muscle memory lives.

| Phase | Focus | Duration | Outcome |
|---|---|---|---|
| **[MVP](./phase-0-mvp/)** | Foundations + first production deploy | 3–4 weeks | Running ECS service with auto scaling |
| **[Phase 1](./phase-1-production/)** | Production hardening, scaling depth | 4–6 weeks | Multi-AZ service with CI/CD, blue/green |
| **[Phase 2](./phase-2-expert/)** | Multi-region, governance, platform thinking | 5–6 weeks | Platform-level ECS expertise |

---

## 🗺️ Full Module Map

### Phase 0 — MVP (Weeks 1–4)

- **[Module 1: ECS Core Mental Model](./modules/01-core-model/)** — clusters, tasks, services, task definitions
- **[Module 2: Fargate vs EC2 Launch Types](./modules/02-launch-types/)** — when each wins, cost math
- **[Module 3: Networking Fundamentals](./modules/03-networking/)** — awsvpc mode, ENIs, security groups
- **[Module 4: IAM for ECS](./modules/04-iam/)** — task role vs execution role (the #1 confusion)
- **[Module 5: First Auto Scaling Service](./modules/05-first-autoscaling/)** — Target Tracking on CPU

### Phase 1 — Production (Weeks 5–10)

- **[Module 6: Load Balancer Integration](./modules/06-load-balancers/)** — ALB target groups, health checks, draining
- **[Module 7: Capacity Providers Deep Dive](./modules/07-capacity-providers/)** — FARGATE_SPOT, ASG providers, managed scaling
- **[Module 8: Scaling Policies in Depth](./modules/08-scaling-policies/)** — Target Tracking vs Step Scaling vs Scheduled, metric math
- **[Module 9: Deployment Strategies](./modules/09-deployments/)** — Rolling, Blue/Green via CodeDeploy, circuit breaker
- **[Module 10: Observability](./modules/10-observability/)** — CloudWatch Container Insights, structured logs, distributed tracing
- **[Module 11: CI/CD Pipelines](./modules/11-cicd/)** — GitHub Actions, CodePipeline, image scanning, immutable tags

### Phase 2 — Expert (Weeks 11–16)

- **[Module 12: Multi-Region & DR](./modules/12-multi-region/)** — active-active patterns, Route 53 failover
- **[Module 13: Advanced Capacity Strategy](./modules/13-advanced-capacity/)** — Spot diversification, warm pools, predictive scaling
- **[Module 14: Service Mesh & Service Connect](./modules/14-service-connect/)** — ECS Service Connect vs App Mesh, Cloud Map
- **[Module 15: Security Automation](./modules/15-security/)** — runtime security, secrets rotation, least-privilege automation
- **[Module 16: Cost Optimization](./modules/16-cost/)** — Savings Plans, right-sizing, Compute Optimizer
- **[Module 17: ECS Anywhere & Hybrid](./modules/17-ecs-anywhere/)** — on-prem ECS, use cases
- **[Module 18: Governance & Platform](./modules/18-governance/)** — multi-account, Control Tower, SCPs for ECS

---

## 🛠️ Practical Projects

Every phase ends with a capstone. The projects compound — Phase 2 builds on Phase 1's infrastructure.

1. **[Project A: Microservices E-commerce](./projects/A-microservices/)** — 3 services, ALB, ECR, CI/CD
2. **[Project B: Load-Tested Auto-Scaling Platform](./projects/B-load-testing/)** — k6 load generator, custom metric scaling, chaos testing
3. **[Project C: Multi-Region Active-Active](./projects/C-multi-region/)** — cross-region replication, Route 53 weighted routing
4. **[Project D: Blue/Green with Automated Rollback](./projects/D-blue-green/)** — CodeDeploy hooks, canary analysis

---

## 📖 Reference Materials

- **[Cheat Sheet](./reference/cheatsheet.md)** — commands, concepts, scaling patterns (pin this)
- **[Common Pitfalls](./reference/pitfalls.md)** — the production landmines
- **[Troubleshooting Playbook](./reference/troubleshooting.md)** — systematic debugging
- **[Expert Readiness Rubric](./reference/rubric.md)** — self-assessment scorecard
- **[Scaling Patterns Catalog](./reference/scaling-patterns.md)** — recipes with tradeoffs

---

## 🚀 Getting Started

```bash
# Clone this repo
git clone https://github.com/<your-username>/ecs-mastery.git
cd ecs-mastery

# Prereqs check
./scripts/check-prereqs.sh
```

> 📘 **Want to deploy this as an interactive site?** See [DEPLOY.md](./DEPLOY.md) — one-click GitHub Pages setup with search, dark mode, and code copy.

### Prerequisites

- AWS account with admin (for learning — lock down later)
- AWS CLI v2 configured
- Docker Desktop or equivalent
- Terraform ≥ 1.6 OR AWS CDK v2 (examples use both)
- `jq`, `curl`, `k6` (for load tests)
- Basic comfort with Linux, HTTP, TCP

### Your First Hour

1. Read [Module 1](./modules/01-core-model/) (20 min)
2. Run the [Module 1 lab](./modules/01-core-model/lab.md) (30 min)
3. Deploy your first service with [Module 5](./modules/05-first-autoscaling/) (10 min to kick off; 30 min total)

---

## 🎓 How to Use This Curriculum

### Option A: Linear (recommended for first pass)
Go module by module. Each has: concept notes → lab → quiz → reflection prompt.

### Option B: Project-first
Pick a project. Follow its linked modules only. Fastest path to "shipped something."

### Option C: Interview prep
Jump to [Reference/Rubric](./reference/rubric.md), identify gaps, study just those modules, do the capstone projects for signal.

---

## ✅ Expert Readiness Criteria

You're ready to call yourself an ECS expert when you can, without looking things up:

- [ ] Explain why Target Tracking is a lagging control loop and when Step Scaling beats it
- [ ] Debug a service stuck in `PROVISIONING` in under 10 minutes
- [ ] Design a multi-region active-active ECS architecture end-to-end on a whiteboard
- [ ] Justify FARGATE vs EC2 with capacity provider vs FARGATE_SPOT with concrete cost numbers for a given workload
- [ ] Write a CloudFormation/Terraform module for an ECS service that a junior can reuse safely
- [ ] Diagnose the "scaled-to-zero-during-peak" failure pattern and name the three root causes
- [ ] Tune a scaling policy to hit a p99 latency SLO under bursty load
- [ ] Explain ENI trunking and when you need it
- [ ] Pass the AWS Solutions Architect Professional exam containers section cold

Full rubric: **[reference/rubric.md](./reference/rubric.md)**

---

## 🤝 Contributing

Found a bug, have a better analogy, or want to add a scaling pattern? PRs welcome. See [CONTRIBUTING.md](./CONTRIBUTING.md).

## 📄 License

MIT — see [LICENSE](./LICENSE).

---

**Start here →** [Phase 0: MVP](./phase-0-mvp/README.md)
