# Phase 1 — Production: Hardening & Scaling Depth

**Duration:** 4–6 weeks (≈ 10 hrs/week)
**Prerequisites:** Phase 0 complete
**Outcome:** A service you'd be comfortable putting real user traffic on, with CI/CD and observability.

---

## What you'll build

A multi-AZ microservices app (Project A) with:
- Fargate + Spot mix via capacity providers
- Request-count-based + scheduled scaling combined
- Blue/green deployments with CodeDeploy
- Full observability (Container Insights + tracing + custom metrics)
- GitHub Actions CI/CD with OIDC, image scanning, circuit-breaker rollback

Then (Project B) you'll load-test it, intentionally break it, and tune the scaling to hit an SLO.

---

## Modules

| # | Module | Time |
|---|---|---|
| 6 | [Load Balancer Integration](../modules/06-load-balancers/) | 3h |
| 7 | [Capacity Providers Deep Dive](../modules/07-capacity-providers/) | 4h |
| 8 | [Scaling Policies in Depth](../modules/08-scaling-policies/) | 4h |
| 9 | [Deployment Strategies](../modules/09-deployments/) | 4h |
| 10 | [Observability](../modules/10-observability/) | 4h |
| 11 | [CI/CD Pipelines](../modules/11-cicd/) | 3h |

**Capstone projects:**
- [Project A: Microservices](../projects/A-microservices/)
- [Project B: Load-Tested Scaling](../projects/B-load-testing/)

---

## Exit criteria

- [ ] You've tuned a scaling policy to hit a measured p99 SLO
- [ ] You've implemented blue/green with automatic rollback and *tested* rollback
- [ ] Your service has actionable dashboards + alarms that page the right people
- [ ] Your CI/CD pipeline uses OIDC, scans images, and runs smoke tests
- [ ] You've mixed on-demand + Spot with a documented strategy
- [ ] You can diagnose a scaling oscillation and fix it

→ Then: **[Phase 2](../phase-2-expert/)**.
