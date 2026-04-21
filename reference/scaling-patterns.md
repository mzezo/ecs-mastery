# Scaling Patterns Catalog

> A cookbook. For each pattern: when to use it, the config sketch, and the tradeoffs. Steal freely.

---

## 1. Steady HTTP API — "the default"

**When:** Web service with moderate, fairly predictable traffic. Few minutes of burst tolerance.

**Config:**
- Capacity providers: FARGATE (base=2) + FARGATE_SPOT (weight=3) if stateless
- Scaling: Target Tracking on `ALBRequestCountPerTarget` (target = per-task capacity, usually 50–200 RPS depending on app)
- Min = 2 (always), Max = 10x expected peak
- Scale-in cooldown: 300s, Scale-out cooldown: 60s

**Why these numbers:** min=2 is multi-AZ safety; max=10x is your blast-radius ceiling. Request count is a leading indicator of CPU.

**Pitfall:** If your task has a warm cache (JIT, connection pool), the first 30s of traffic gets slower responses. Consider `slow_start` on the target group.

---

## 2. Bursty service with SLO — "the step-scaler"

**When:** p99 latency must stay < X ms even during 10x bursts. You can't afford the 2-minute Target Tracking lag.

**Config:**
- Capacity providers: mostly on-demand FARGATE (Spot interruptions will blow your SLO)
- Scaling: Step Scaling with aggressive upper steps
  ```
  alarm breached by 0–20% → +2 tasks
  alarm breached by 20–50% → +5 tasks
  alarm breached by 50%+ → +10 tasks (or % of current)
  ```
- Evaluate on a 1-minute alarm with 1 datapoint to alarm
- Pre-warmed pool: min = 2x steady-state baseline

**Why:** Big step sizes reach the needed capacity in one cycle rather than ramping.

**Pitfall:** Over-provisions aggressively. Pair with a cautious scale-in (multiple datapoints, long cooldown) so you don't yo-yo.

---

## 3. Business-hours workload — "the scheduler sandwich"

**When:** Traffic is heavily correlated with business hours. Off-hours is near zero.

**Config:**
- Scheduled actions:
  - `cron(45 8 ? * MON-FRI *)` — set min=20, max=100 (peak mode)
  - `cron(0 19 ? * MON-FRI *)` — set min=2, max=20 (off-peak)
- Target Tracking sits on top with target=70% CPU
- Never set min=0 on a service that serves traffic

**Why:** Scheduled actions are instant and free. Target Tracking handles variance within the window. Belt-and-suspenders — if Target Tracking misbehaves, the scheduled floor protects you.

**Pitfall:** Daylight savings. Holidays. The Sunday-night deploy pipeline. Make sure your "go high" schedule fires early enough for your scale-out + warmup time.

---

## 4. Queue worker — "the depth-driven"

**When:** Workers process messages from SQS (or equivalent). Goal: keep queue depth bounded.

**Config:**
- Capacity providers: FARGATE_SPOT heavy (workers are usually idempotent)
- Scaling: Target Tracking on **messages-per-task** custom metric
  - `ApproximateNumberOfMessagesVisible / RunningTaskCount`
  - Target: 10 messages per task (tune to your processing rate)
- Or: Step Scaling on `ApproximateNumberOfMessagesVisible` directly with bigger steps

**Implementation note:** The messages-per-task math doesn't exist as a built-in metric. Create it with a metric math expression in CloudWatch or publish a custom metric from a small sidecar.

**Why:** Queue depth directly measures work. CPU scaling is silly here — a worker might be CPU-idle while waiting on downstream I/O.

**Pitfall:** Scale-to-zero temptation. If queue is empty, why run workers? Because when a message arrives, you need a worker *now*, not in 3 minutes. Either keep a warm pool or accept the latency.

---

## 5. Scale-to-zero batch — "the overnight processor"

**When:** Nightly batch job. Completely OK to have zero capacity for 20 hours a day.

**Config:**
- EventBridge rule on schedule → StartTask (or set desired count to N)
- Scheduled scale-down action after job completion window
- No Target Tracking needed

**Alternative:** Use **ECS RunTask** directly triggered by EventBridge; no service at all. Cheaper and simpler.

**Pitfall:** State leaks. Logs, DB connections, temp files, ECR pulls — all have startup cost that now happens every night. Measure total cost vs keeping 1 task warm; the answer isn't always "scale to zero."

---

## 6. Stateful service — "the don't-autoscale"

**When:** WebSockets, long-lived sessions, any per-connection state in the task.

**Config:**
- Usually: **disable autoscaling**. Run fixed N tasks, sized generously.
- If you must scale: scale on connection count + use ALB stickiness
- Long deregistration delay (600s+) so connections finish
- Task definition: `stopTimeout: 120` + SIGTERM handler in app that migrates or disconnects gracefully

**Why:** Scaling stateful services is a distributed-systems problem, not a scaling-policy problem. The right answer is usually "make it stateless" (move state to Redis/DynamoDB), then apply pattern #1.

---

## 7. Multi-tier app — "the independent scalers"

**When:** Frontend + API + worker tiers. Each has different load profiles.

**Config:** Each tier is a separate service with its own scaling policy. *Never* scale the stack as a unit.

- **Frontend:** pattern #1 (request-count Target Tracking)
- **API:** pattern #1 or #2 depending on SLO
- **Worker:** pattern #4 (queue-depth)

**Pitfall:** Thundering herd. Frontend scales up 5x; API must scale too. If they're coupled through a synchronous call, you need the API's scaling to lead the frontend's — or buffer via a queue.

---

## 8. Cold-start-heavy app — "the warmed pool"

**When:** JVM app, large container, 60+ second startup. Scaling reacts too slowly for bursts.

**Config:**
- **Scheduled pre-warm** before expected peaks (min=N with N = P90 of your expected peak)
- Long scale-in cooldown (stay warm)
- Health check grace period: 180–300s
- Target Tracking on request count, but know it's protective, not responsive

**Alternative:** Fix the cold start. AppCDS, CRaC for JVM, smaller images, lazy initialization. Sometimes worth a sprint of engineering vs. permanent over-provisioning.

---

## 9. Multi-region active-active — "the global"

**When:** Users are global; regional failure unacceptable.

**Config:**
- Same service stack deployed in 2+ regions (via IaC, same modules)
- Route 53 weighted routing OR latency-based routing OR Global Accelerator
- Each region auto-scales independently
- Cross-region: DynamoDB Global Tables, Aurora Global DB, or explicit replication
- Dashboards show per-region and aggregate

**Scaling per-region:** Size each region for *100% of load* if active-passive, or *60–70%* if truly active-active (you want slack for failover).

**Pitfall:** Data consistency. Global Tables is eventually consistent. Aurora Global has replication lag. Design your app for it.

---

## 10. Canary with scaling — "the safe rollout"

**When:** You want to deploy new versions to a slice of traffic before full rollout.

**Config:**
- Two services (v1-stable and v2-canary) behind the same ALB
- Weighted target groups at the listener rule: 95% to v1, 5% to v2
- v2 autoscales proportionally (small absolute min)
- CloudWatch alarm on v2 error rate; CodeDeploy hook rolls back if breached
- Gradually shift weights: 95/5 → 75/25 → 50/50 → 0/100

**Alternative:** CodeDeploy blue/green with linear shift (does the weight math for you). Usually simpler.

---

## Pattern selection decision tree

```
┌─────────────────────────────┐
│ Stateful (connections/data)?│
└─────┬───────────────────────┘
      │ yes → #6 (don't autoscale) or re-architect
      │ no
      ▼
┌─────────────────────────────┐
│ Queue-driven worker?        │
└─────┬───────────────────────┘
      │ yes → #4 (depth-driven)
      │ no
      ▼
┌─────────────────────────────┐
│ Nightly batch / can be 0?   │
└─────┬───────────────────────┘
      │ yes → #5 (EventBridge + RunTask)
      │ no
      ▼
┌─────────────────────────────┐
│ Business hours pattern?     │
└─────┬───────────────────────┘
      │ yes → #3 (scheduler sandwich)
      │ no
      ▼
┌─────────────────────────────┐
│ Strict p99 SLO + bursty?    │
└─────┬───────────────────────┘
      │ yes → #2 (step scaler)
      │ no
      ▼
┌─────────────────────────────┐
│ Cold start > 60s?           │
└─────┬───────────────────────┘
      │ yes → #8 (warmed pool)
      │ no
      ▼
      Default: #1 (steady HTTP API)
```

---

→ Back to [README](../README.md)
