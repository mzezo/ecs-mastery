# Module 16: Cost Optimization

**Time:** 3 hours
**Output:** You can reduce ECS spend 40–70% on eligible workloads without sacrificing reliability.

---

## 💵 Where the money goes

Typical ECS bill breakdown:

1. **Compute** (Fargate or EC2) — usually 60–80%
2. **Data transfer** (NAT, cross-AZ, cross-region) — often 10–25%, sneakily
3. **CloudWatch** (Logs, Container Insights, custom metrics) — 5–15%
4. **Load balancers** — 2–10% (depends on LCU consumption)
5. **ECR storage** — small unless you have massive image history

Optimize in proportion. People obsess over compute while wasting 20% on NAT.

---

## 🎯 The high-leverage moves

### 1. Right-size tasks (usually overprovisioned 2x)
Look at Container Insights **CPU/memory utilization p95** per task. Most people provision for peak, not P95. Drop CPU/mem by 50% on services showing < 40% P95 utilization. Usually saves 30%+ immediately.

### 2. Compute Savings Plans
Cover Fargate. 1-year all-upfront ≈ 27% discount, 3-year ≈ 52%. Commit to baseline capacity (what you run 24/7). Overage bills on-demand.

### 3. FARGATE_SPOT for eligible workloads
70% off Fargate. Eligibility:
- Stateless
- Handles SIGTERM gracefully
- Can tolerate occasional restarts
- Not SLO-critical (or has on-demand base)

Typical eligible workloads: async workers, dev/staging, batch, CI runners.

### 4. Graviton (ARM64)
20% cheaper than x86 Fargate. Requirements:
- Your image has ARM64 variant (multi-arch builds)
- Dependencies support ARM64 (most do in 2026)
- Runtime benchmarks favorable (usually yes)

### 5. VPC endpoints for ECR/S3/Logs
Replaces NAT traffic. Breakeven at ~1 TB/month pulled data. Significant savings for image-pull-heavy clusters.

### 6. Log retention
Set on every log group. Default (never expire) bleeds forever. `30d` for most, `7d` for debug, `365d` for audit.

### 7. Container Insights tier
Enhanced is ~2x standard. For low-traffic dev clusters, standard is fine. For prod with < 50 tasks, enhanced is usually worth it.

### 8. ECR lifecycle policies
```json
{
  "rules": [{
    "rulePriority": 1,
    "description": "Expire untagged images older than 7 days",
    "selection": {
      "tagStatus": "untagged",
      "countType": "sinceImagePushed",
      "countUnit": "days",
      "countNumber": 7
    },
    "action": { "type": "expire" }
  }]
}
```
ECR storage is cheap but grows forever without this.

---

## 🧮 Cost modeling template

For every new service, model before building:

```
Baseline:
  tasks_always_on = N
  tasks_peak = P
  tasks_avg = A

Fargate cost/month:
  vCPU_cost = A * vCPU * $0.04048 * 730
  mem_cost  = A * memGB * $0.004445 * 730

Spot mix (70% Spot, 30% on-demand):
  baseline_cost * 0.7 * 0.3 + baseline_cost * 0.3

Savings Plan on baseline:
  N * vCPU * $0.04048 * 730 * 0.73  (27% off 1yr all-upfront)

Data transfer:
  NAT GB * $0.045 + cross-AZ GB * $0.01

Logs:
  GB ingested * $0.50 + GB stored * $0.03 / month
```

Put this in a spreadsheet. Update quarterly. Surprise yourself.

---

## 🔍 Finding waste

### Compute Optimizer
AWS service that analyzes utilization and recommends right-sizing. Works for ECS Fargate and EC2. **Check it monthly.**

### Cost Explorer filters
- Group by: Service, Usage Type, Tag
- Filter by: tag `Environment=dev` to find dev spend anomalies
- Look for: services with flat spend regardless of traffic (over-provisioned)

### Cost Anomaly Detection
CloudWatch-based. Alerts on unusual spend patterns. Free. Set it up.

### Tagging
Every ECS service tagged with: `Environment`, `Owner`, `CostCenter`, `Service`. Enforce via Config rules. Cost Explorer by tag → who's spending what.

---

## 🧪 Lab

1. Pull Container Insights data for your service; calculate right-sizing recommendations
2. Move one service to FARGATE_SPOT (mixed strategy); measure actual cost change
3. Enable ECR lifecycle policy; see how much storage gets freed
4. Model the cost of Graviton migration; execute if favorable

→ Next: **[Module 17: ECS Anywhere](../17-ecs-anywhere/)**
