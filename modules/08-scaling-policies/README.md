# Module 8: Scaling Policies in Depth

**Time:** 4 hours
**Prerequisite:** Module 5, Module 7
**Output:** You can design the right scaling policy mix for any workload, justify the metric choice, and tune cooldowns to hit an SLO.

---

## 🧠 The control-loop view

Every scaling policy is a **feedback controller**:

```
    SetPoint (target)
         │
         ▼
    [Compare] ◄──── Measurement (CloudWatch metric)
         │
         ▼
     [Decide] ──── Policy logic
         │
         ▼
    [Actuate] ──── Change desiredCount
         │
         ▼
    [System]  ──── Tasks start/stop → new metric
         │
         └──► back to Measurement
```

Two properties matter:
1. **Loop latency** — time from perturbation → steady state. Driven by metric publish interval, alarm evaluation, task start time.
2. **Loop stability** — does it oscillate? Driven by cooldowns, step sizes, metric noise.

Expert-level scaling is about understanding and tuning these two.

---

## 🎯 Target Tracking — the deeper model

Target Tracking creates a target-tracking scaling policy that manages **two CloudWatch alarms automatically**. When either breaches, it computes the needed capacity change using AWS's (undocumented in detail) algorithm, roughly:

```
new_desired = current * (current_metric / target_metric)
```

Bounded by min/max and moderated by cooldown.

### What you can tune

- `TargetValue` — the target metric value
- `ScaleInCooldown` — seconds before another scale-in after one completes
- `ScaleOutCooldown` — seconds before another scale-out after one completes
- `DisableScaleIn` — if true, only scales out (useful during rollouts, risky to leave on)

### What you cannot tune

- Step sizes (computed)
- Alarm thresholds (derived from target value)
- Evaluation periods (fixed)

### When to pick it

- You have a known, proportional metric (CPU, request count)
- You're OK with ~2–4 min reaction time
- You want to "set and forget"

---

## 🪜 Step Scaling — precise control

You provide the alarms (yourself) and the step function (yourself). More config, more power.

```
Alarm: CPUHigh = CPU > 70% for 2 datapoints of 1 minute
 ↓ fires
Step Scaling policy with adjustments:
  - MetricIntervalLowerBound: 0,  UpperBound: 10 → +2 tasks
  - MetricIntervalLowerBound: 10, UpperBound: 20 → +5 tasks
  - MetricIntervalLowerBound: 20 → +10 tasks
```

"MetricIntervalBound" is **above the alarm threshold.** If CPU is 75% (5% over 70), lower=0 upper=10 applies → +2 tasks. If CPU is 85%, lower=10 upper=20 applies → +5 tasks.

### The adjustment types

- `ChangeInCapacity` — add/remove N tasks
- `ExactCapacity` — set to exactly N (rare)
- `PercentChangeInCapacity` — change by N% (better for large services)

`PercentChangeInCapacity` is the expert move for large services. "Add 20% tasks" scales better than "add 5 tasks" — 5 tasks is huge at small scale and invisible at large scale.

### When to pick it

- You need faster reactions than Target Tracking (you control alarm eval period)
- You know the shape of the response you want
- You've measured Target Tracking misbehaving

---

## ⏰ Scheduled Scaling — the force multiplier

Not a "policy type" per se — it's a **scheduled action** that changes the scalable target's min/max on a cron. The best practice is to combine it with Target Tracking.

```
# Peak hours: floor is high, let Target Tracking do its thing
cron(45 8 ? * MON-FRI *) → min=20, max=100

# Off hours: low floor
cron(0 19 ? * MON-FRI *) → min=2, max=20

# Weekend: minimal
cron(0 0 ? * SAT *) → min=1, max=10
```

Why combine: Scheduled is *instant* at the clock but *blind to actual load.* Target Tracking is *reactive* to load but *slow.* Together they cover each other.

---

## 🧪 Custom metrics via EMF

CloudWatch Embedded Metric Format lets your app emit a structured log line that CloudWatch parses into a custom metric, **at zero API cost**.

```json
{
  "_aws": {
    "Timestamp": 1700000000000,
    "CloudWatchMetrics": [{
      "Namespace": "MyApp",
      "Dimensions": [["ServiceName"]],
      "Metrics": [
        {"Name": "InflightRequests", "Unit": "Count"},
        {"Name": "P99LatencyMs", "Unit": "Milliseconds"}
      ]
    }]
  },
  "ServiceName": "webapp",
  "InflightRequests": 42,
  "P99LatencyMs": 187
}
```

Emit this as a log line. CloudWatch auto-extracts the metrics. Now you can scale on `InflightRequests/Task`.

### Good custom metrics for scaling

- **In-flight requests per task** — best leading indicator for web services
- **Queue-processing lag** — for worker tiers
- **Business latency** — e.g., p95 response time of your critical endpoint
- **Saturation signals** — thread pool utilization, connection pool exhaustion

---

## 🧮 Metric math for composite scaling

CloudWatch metric math lets you combine metrics into a derived metric that drives scaling:

```
m1 = SUM(ApproximateNumberOfMessagesVisible from SQS)
m2 = SUM(RunningTaskCount from ECS)
expression: IF(m2 > 0, m1 / m2, m1)   # messages per task
```

Then use this in a Target Tracking policy. This is how you build "scale on queue-depth-per-task" precisely.

---

## 🚦 Choosing the metric — the hierarchy

```
1. Business SLI (p99 latency, error rate) ── best, rarely available as direct signal
2. Load cause (req/sec, queue depth, in-flight) ── excellent, leading indicator
3. Load symptom (CPU, memory) ── OK, lagging indicator
4. Resource saturation (thread pool, connections) ── as protection, not steady
```

Always scale on the **highest item in the hierarchy that you can reliably measure.**

---

## 🌊 Handling oscillation

Oscillation = load signal has a period shorter than your control loop's settling time.

**Diagnosis steps:**

1. Look at `describe-scaling-activities` — is it up/down/up/down within 15 min?
2. Check the metric graph — is the *signal itself* oscillating (real load variation) or is it a measurement artifact?
3. Check task churn — are tasks starting/stopping unusually often?

**Fixes in order of preference:**

1. Pick a smoother metric (request count is smoother than CPU; p95 latency is smoother than CPU)
2. Longer scale-in cooldown (300–600s)
3. Require multiple datapoints before acting (reduces noise sensitivity)
4. Metric math to average over a longer window
5. Switch from Target Tracking to Step Scaling with deliberate hysteresis (big gap between scale-out and scale-in thresholds)

---

## 🧊 Cold-start interaction

If your task takes 90s to be healthy, your effective scale-out latency is *alarm_latency + cooldown + 90s.* For a bursty service, that's too slow.

**Tactics:**

- **Over-provision via scheduled actions.** Cheapest fix.
- **Warm pool.** Keep tasks running but not in the load balancer; swap in when needed (advanced, custom orchestration).
- **Fix the cold start.** Smaller image, JVM tiered compilation, connection pool lazy init. Real engineering work.

---

## 🔬 Measuring your scaling loop

You should know these numbers for every production service you own:

| Measurement | How to get it |
|---|---|
| Alarm evaluation latency | CloudWatch alarm details |
| Scaling policy execution latency | `describe-scaling-activities` StartTime vs EndTime |
| Task start to ALB-healthy | Task `pullStartedAt` to target group healthy event |
| End-to-end (burst → new task serving) | Load test: start load, measure when latency recovers |

If you haven't measured, you haven't tuned.

---

## 🧪 Lab

1. Deploy a service with Target Tracking on CPU at 50%
2. Load it hard; measure end-to-end scale-out time
3. Add scheduled action to bump min to 10 at a specific clock time; observe the jump
4. Implement EMF in the app to emit `InFlightRequests`; switch Target Tracking to use it
5. Compare: which policy reacts to load faster? Which oscillates less?

---

## 📚 Reading

- [Application Auto Scaling — Target Tracking](https://docs.aws.amazon.com/autoscaling/application/userguide/application-auto-scaling-target-tracking.html)
- [Step Scaling Policies](https://docs.aws.amazon.com/autoscaling/application/userguide/application-auto-scaling-step-scaling-policies.html)
- [CloudWatch Metric Math](https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/using-metric-math.html)
- [EMF specification](https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/CloudWatch_Embedded_Metric_Format_Specification.html)

→ Next: **[Module 9: Deployment Strategies](../09-deployments/)**
