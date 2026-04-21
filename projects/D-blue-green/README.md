# Project D — Blue/Green Deployment with Automated Rollback

**Phase:** 2
**Prereq:** Project A's `orders-svc` or similar
**Duration:** 1 week

---

## The brief

Convert one service from rolling deployment to **CodeDeploy blue/green** with:
- Pre-traffic validation Lambda (internal smoke test)
- Linear traffic shift (10% every 1 minute)
- Post-traffic validation Lambda (integration smoke test)
- Automatic rollback on CloudWatch alarm
- Full audit trail

Then deliberately break it, in several ways, and verify every failure mode triggers rollback.

## Requirements

- [ ] CodeDeploy application + deployment group
- [ ] Two target groups (blue + green), both wired to the ALB listener
- [ ] Service `deploymentController: CODE_DEPLOY`
- [ ] Pre-traffic Lambda: hits internal endpoints on green, validates DB connectivity, signals SUCCESS/FAILURE to CodeDeploy
- [ ] Post-traffic Lambda: hits public endpoint through load balancer, validates end-to-end path
- [ ] CloudWatch alarms on green TG: 5xx rate, p99 latency, healthy host count
- [ ] Rollback triggers in deployment group referencing those alarms
- [ ] GitHub Actions pipeline invokes CodeDeploy, waits for completion

## Test scenarios (ALL must work)

Each should be a separate documented test:

1. **Happy path:** ship a good build; linear shift completes; blue terminated.
2. **Pre-traffic failure:** ship a build where green fails internal health check. Expected: no traffic shift, immediate rollback.
3. **Mid-shift alarm:** ship a build that returns 500s at ~30% shift. Expected: alarm fires, CodeDeploy rolls back, traffic returns to blue within 2 min.
4. **Post-traffic failure:** ship a build that passes pre-check but fails post-check. Expected: rollback.
5. **Manual abort mid-shift:** `stop-deployment --auto-rollback-enabled`. Expected: clean rollback.

## Deliverables

1. IaC for CodeDeploy app + hooks (Terraform + Lambda code)
2. GitHub Actions workflow for "deploy via CodeDeploy"
3. `test-matrix.md` with screenshots/logs for all 5 scenarios
4. Comparison: rolling-deploy vs blue/green for this service — time, complexity, risk, cost
5. Decision doc: which services would you migrate to B/G, which stay on rolling?

## Evaluation

Expert signal: your rollback works *reliably under all failure modes you tested.* You can explain the exact sequence of events during each rollback trigger — which Lambda, which alarm, what CodeDeploy did, what the ALB did. You have opinions about when B/G is worth it.
