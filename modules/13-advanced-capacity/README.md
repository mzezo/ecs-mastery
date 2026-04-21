# Module 13: Advanced Capacity Strategy

**Time:** 4 hours
**Output:** You can design Spot-heavy, burst-ready capacity strategies that survive real production load.

---

## 🎯 Spot diversification

Running on a single Spot instance type = single point of failure. When AWS reclaims that pool, all your capacity vanishes.

**Fix:** ASG mixed instance policy with 4+ instance types and 2+ sizes:
- `c5.large, c5a.large, c6i.large, m5.large, m6i.large`
- Across all AZs
- Spot allocation strategy: `price-capacity-optimized`

Rule of thumb: **more diversification = lower interruption rate**. AWS docs have historical interruption rates by instance type; pick low-interruption types for long-lived workloads.

---

## 🔥 Warm pools (EC2 only)

ASG feature: maintain pre-initialized, stopped instances. Start them on-demand faster than cold-launch.

```
warm pool: 5 instances (stopped)
asg: desired=10, min=10, max=50
scale event: desired=20
→ 5 warm instances start (seconds)
→ 5 new instances launch (minutes)
```

Only worth it if:
- Your bootstrap is slow (config management, AMI bake, agent installs)
- Burst patterns are well-understood
- You've measured the gain

For Fargate, warm pools don't apply. Use scheduled pre-scale instead.

---

## 🔮 Predictive scaling (EC2 only)

ASG feature (not ECS directly). ML model learns your daily/weekly traffic pattern from history, scales *preemptively*.

- Needs 14+ days of history to kick in
- Only handles predictable patterns
- Layer on top of reactive scaling

Use when you have clear diurnal patterns. Don't use for genuinely unpredictable bursts.

---

## 📊 Capacity math you should know

**Per-cluster capacity ceiling (Fargate):**
- Per-account-per-region service quotas: on-demand Fargate vCPU, Spot Fargate vCPU
- Request increases ahead of known peaks (a week in advance)
- Monitor `ServiceQuotaLimitExceeded` events

**Per-cluster capacity ceiling (EC2):**
- ASG max size
- Instance type availability in each AZ
- ENI limits per instance (→ task density cap)

---

## 🧰 Advanced capacity provider patterns

### Multi-ASG strategy
Multiple ASGs in the same cluster, different instance types, different capacity providers. Gives you:
- Spot on small instances (batch workers)
- On-demand on large instances (stateful stuff)
- GPU ASG for ML workloads

Each service picks the right capacity provider mix.

### Tiered strategy
```
Tier 1 (critical): 100% FARGATE on-demand
Tier 2 (standard): base=2 FARGATE + weight=4 FARGATE_SPOT
Tier 3 (batch):    100% FARGATE_SPOT
```

Apply by service, encoded in IaC modules.

---

## 🧪 Lab

1. Set up an ASG with 4 instance types mixed, Spot + on-demand
2. Register as ECS capacity provider with managed scaling
3. Run a service at 20 tasks, watch the distribution across types
4. Simulate Spot reclaim (stop instances via API), watch replacement
5. Measure time-to-recover vs single-instance-type baseline

→ Next: **[Module 14: Service Connect](../14-service-connect/)**
