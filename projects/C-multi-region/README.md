# Project C — Multi-Region Active-Active

**Phase:** 2
**Prereq:** Project A deployed in one region
**Duration:** 2 weeks

---

## The brief

Deploy Project A (or a simplified version) into two AWS regions active-active, with automated failover and cross-region data replication.

## Architecture

```
                   ┌─ Route 53 (latency-based + health checks)
                   │
        ┌──────────┴──────────┐
        │                     │
   us-east-1                us-west-2
    (primary)              (secondary)
     │ │ │                   │ │ │
   Same ECS stack         Same ECS stack
        │                     │
        └── DynamoDB Global Tables ──┘
        └── ECR Cross-region Replication ──┘
```

## Requirements

- [ ] Same Terraform module deployed to two regions, parameterized
- [ ] ECR repo in primary region, replication to secondary (images available in both)
- [ ] DynamoDB Global Tables for any persistent state
- [ ] Route 53 hosted zone with latency-based routing to both ALBs
- [ ] Route 53 health checks against each ALB `/health`
- [ ] Automatic failover (unhealthy region out of rotation)
- [ ] Each region sized for 100% of current load (not 50% — you need headroom for failover)
- [ ] Identical observability in both regions + a combined dashboard

## DR test requirements

Execute and document:

1. **Planned failover:** drain us-east-1 by setting weight=0 in Route 53. Measure: convergence time, error budget consumed.
2. **Unplanned failover:** block ALB health check port in us-east-1 (via SG rule). Measure: detection time, failover time, impact.
3. **Regional recovery:** restore us-east-1, validate traffic returns, no split-brain data issues.

Track these numbers:

| Test | MTTD | MTTR | Errors during event | Data inconsistency? |
|---|---|---|---|---|
| Planned failover | | | | |
| Unplanned failover | | | | |

## Deliverables

1. Terraform with per-region and shared (Route 53 / cross-region) modules
2. DR runbook (how to: plan a failover, execute, validate, roll back)
3. `dr-test-results.md` — actual numbers from the tests above
4. Architecture diagram
5. ADR: "Active-active vs active-passive for this workload"
6. Cost comparison: single-region vs multi-region

## Evaluation

Expert signal: you've actually *executed* the DR tests, not just designed for them. You have real MTTD/MTTR numbers. You've hit at least one surprise (health check flapping, DNS TTL caching, replication lag) and documented the resolution.
