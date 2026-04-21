# Module 9: Deployment Strategies

**Time:** 4 hours
**Output:** You can pick + implement the right deployment strategy (rolling, blue/green, canary) and design automated rollback.

---

## 🧠 The three deployment controllers

| Controller | What it does | When to use |
|---|---|---|
| **ECS (rolling)** | Replaces tasks in place, respecting min/max healthy percent | Default, simple services |
| **CODE_DEPLOY (blue/green)** | Full new fleet, swap traffic at once (or linear/canary) | When you need validation before traffic shift |
| **EXTERNAL** | You drive deployments via the API yourself | Custom CI/CD, progressive delivery tools |

Each service is configured with exactly one controller. You can't mix.

---

## 🔄 Rolling deployment — the knobs

Configured on the service:
```json
"deploymentConfiguration": {
  "minimumHealthyPercent": 100,
  "maximumPercent": 200,
  "deploymentCircuitBreaker": {
    "enable": true,
    "rollback": true
  }
}
```

### The math
- `minimumHealthyPercent = 100`, `maximumPercent = 200`: at N desired, run between N and 2N during deploy. Safe for most things. Needs 2x IPs + 2x Fargate capacity briefly.
- `minimumHealthyPercent = 50`, `maximumPercent = 100`: run between N/2 and N. No extra capacity, but you lose half your serving capacity during deploy. Only for low-traffic non-critical.
- `minimumHealthyPercent = 100`, `maximumPercent = 100`: **impossible for rolling deploys** — you can't add a task without removing one first, but you can't remove one without dropping below healthy. ECS rejects this.

### Deployment circuit breaker
```json
"deploymentCircuitBreaker": { "enable": true, "rollback": true }
```
If tasks keep failing to start or pass health checks, ECS marks the deployment failed and (with `rollback=true`) reverts to the prior task def automatically.

**Always enable this.** There is no scenario where "fail forever without rolling back" is better.

---

## 🔵🟢 Blue/Green with CodeDeploy

Different model entirely. CodeDeploy manages:

1. A **replacement task set** (green) launches alongside the current (blue)
2. Green goes through its own target group with its own ALB listener rule
3. Traffic shifts from blue → green according to a **deployment config**
4. Optional **pre-traffic hook** (Lambda) validates green before shift
5. Optional **post-traffic hook** (Lambda) validates after shift
6. On failure, automatic rollback to blue

### Traffic shift patterns (deployment config)

- `CodeDeployDefault.ECSAllAtOnce` — 100% shift instantly
- `CodeDeployDefault.ECSLinear10PercentEvery1Minutes` — 10% every minute over 10min
- `CodeDeployDefault.ECSCanary10Percent5Minutes` — 10% canary, wait 5min, then 100%

Create custom configs for anything else (canary 5% for 30 min is common).

### Requirements

- Two target groups (blue + green), both wired to the ALB listener
- CodeDeploy application + deployment group
- Service `deploymentController` set to `CODE_DEPLOY`
- IAM role for CodeDeploy with ECS/ALB permissions

### Why it's worth the complexity

- **Zero-time rollback** — traffic shift is just a listener rule change
- **Pre-traffic validation** — smoke tests against green before any real users hit it
- **Real canary with metrics-based decisions** — use CloudWatch alarms in deployment

### When it's overkill

- Dev/staging environments
- Internal tools
- Services where 1-minute rollback (via rolling deploy + circuit breaker) is good enough

---

## 🕊️ Canary with validation — the full pattern

The gold standard for user-facing services:

```
1. Deploy green, 0% traffic
2. Pre-traffic Lambda: smoke test internal endpoint, check DB connectivity
3. Shift 5% traffic to green
4. Wait 15 min, CloudWatch alarm on green-specific error rate + latency
5. If alarm: rollback
6. Shift 50%, wait 15 min
7. Shift 100%, wait 15 min
8. Post-traffic Lambda: integration test suite
9. Terminate blue
```

Implement by:
- Custom CodeDeploy `DeploymentConfig` with the timing you want
- Lambda functions registered as `BeforeAllowTraffic` and `AfterAllowTraffic` hooks
- Target-group-level CloudWatch alarms (e.g., `HTTPCode_Target_5XX_Count` on green TG)
- Rollback triggers in the deployment group reference the alarms

---

## 🚨 Rollback design principles

1. **Every deploy must be revertible.** Immutable image tags (git SHA), task def revisions retained.
2. **Rollback faster than roll-forward.** Don't require a full CI pipeline to revert.
3. **Rollback should happen automatically on clear signals.** Circuit breaker. Alarm-based rollback.
4. **Rollback targets should be known-good.** Not "last green deploy", but "last *stable* deploy" — track this.
5. **Test rollbacks in staging.** If you've never rolled back, you can't rely on it.

### The rollback command (memorize)

```bash
# Find your last-good task def revision
LAST_GOOD=$(aws ecs list-task-definitions --family $FAMILY \
  --status ACTIVE --sort DESC --max-items 5 --query "taskDefinitionArns[1]" --output text)

# Force deploy it
aws ecs update-service --cluster $C --service $S \
  --task-definition $LAST_GOOD --force-new-deployment
```

---

## 🧭 Picking a strategy — decision tree

```
Are you deploying a prod user-facing service?
├─ No  → Rolling with circuit breaker. Done.
└─ Yes
   ├─ Do you need pre-traffic validation?
   │  └─ Yes → CodeDeploy B/G with hooks
   │
   ├─ Do you need gradual canary with real-traffic metrics?
   │  └─ Yes → CodeDeploy canary config
   │
   └─ Otherwise → Rolling with circuit breaker + alarm-based rollback
```

---

## 🧪 Lab

1. Deploy a service with rolling + circuit breaker. Push a task def with a bad image. Watch it roll back.
2. Convert to blue/green with CodeDeploy. Add a pre-traffic Lambda that always passes. Deploy.
3. Make the Lambda fail. Watch CodeDeploy abort and rollback.
4. Set up a canary deployment config (10% for 5 min) with a CloudWatch alarm on green-TG 5XX rate. Push a bad build; see it rollback after canary.

→ Next: **[Module 10: Observability](../10-observability/)**
