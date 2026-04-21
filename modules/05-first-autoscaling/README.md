# Module 5: Your First Auto-Scaling Service

**Time:** 4 hours
**Prerequisite:** Modules 1–4
**Output:** A service that visibly scales up under load and back down when idle

---

## 🧠 The mental model

ECS doesn't actually *have* auto scaling. It has **Application Auto Scaling** wired to it.

```
  CloudWatch Metric
        │ (e.g., CPUUtilization)
        ▼
  CloudWatch Alarm  ──triggers──►  Scaling Policy
                                        │
                                        ▼
                          Application Auto Scaling service
                                        │
                                        ▼
                              Updates ECS Service
                                 desired count
```

**Three separate things** that must all line up:

1. **Scalable target** — "this ECS service is scalable, between min=X and max=Y"
2. **Scaling policy** — "here's how to decide when and by how much to change desired count"
3. **Metric source** — what CloudWatch data drives the policy

Miss step 1 and your policy does nothing silently. (Ask me how I know.)

---

## 📐 The four scaling policy types

| Policy | Use when | Tradeoff |
|---|---|---|
| **Target Tracking** | You have a "utilization-like" metric with a target | Simple; reactive (lagging); can oscillate |
| **Step Scaling** | You need different reactions for different alarm severity | Precise; more config; you own the thresholds |
| **Scheduled** | Traffic is predictable by clock (business hours, nightly batch) | Free; no feedback loop |
| **Predictive** *(Auto Scaling Groups only — not directly ECS services)* | Repeating daily/weekly patterns | ML-driven; needs history |

> **Key insight for later:** In Phase 1 you'll learn that **scheduled + target tracking combined** is usually the right production answer for businesses with predictable peaks. Set the floor with scheduled; let target tracking handle the rest.

---

## 🎯 Target Tracking, demystified

Target Tracking is the default people reach for. It's a PID-lite controller: "keep CPUUtilization at 50%, adjust desired count to make it so."

What it actually does:

1. Creates **two** CloudWatch alarms under the hood (high and low).
2. When the metric crosses the high threshold, it scales out.
3. When it stays low for the cooldown period, it scales in.
4. It automatically calculates step sizes based on how far off target you are.

### The gotchas nobody tells you

1. **Target Tracking does not respect your step preferences.** It picks them. If you need control, use Step Scaling.
2. **Scale-in cooldown defaults are aggressive.** Under spiky traffic you'll scale up, scale down, scale up again — thrashing.
3. **It uses the 1-minute metric by default** for ECS service CPU — but your metric publication can lag. Translation: you're reacting to stale data.
4. **It does not scale to zero.** Minimum is 1. To scale to zero you need custom logic (Phase 2).
5. **Average CPU across a service can hide hotspots.** If one task is pegged and nine are idle, average looks fine.

### The metrics that matter

- `ECSServiceAverageCPUUtilization` (predefined) — averaged across tasks in the service
- `ECSServiceAverageMemoryUtilization` (predefined)
- `ALBRequestCountPerTarget` (predefined, requires ALB) — often **better** than CPU for web services
- **Custom metrics** via CloudWatch Embedded Metric Format (EMF) — queue depth, p99 latency, in-flight requests

> **Opinion:** For most HTTP services, `ALBRequestCountPerTarget` beats CPU. CPU is a *symptom* of load. Requests are the load itself. Scaling on the cause is less laggy than scaling on the effect.

---

## 🪜 Step Scaling, when you need it

Step Scaling lets you say: "If alarm breaches by 0–10%, add 1 task. By 10–30%, add 3. By 30%+, add 10."

```json
{
  "AdjustmentType": "ChangeInCapacity",
  "StepAdjustments": [
    { "MetricIntervalLowerBound": 0,  "MetricIntervalUpperBound": 10, "ScalingAdjustment": 1 },
    { "MetricIntervalLowerBound": 10, "MetricIntervalUpperBound": 30, "ScalingAdjustment": 3 },
    { "MetricIntervalLowerBound": 30,                                 "ScalingAdjustment": 10 }
  ]
}
```

**When Step Scaling wins:**
- Bursty workloads where you need big steps fast
- You've measured that target tracking oscillates
- You have SLA-critical services where "add one task per minute" is too slow

**When it loses:**
- You don't have good threshold data — you're guessing
- The metric signal is noisy; you'll breach thresholds spuriously

---

## ⏰ Scheduled Scaling — the most underused tool

If your traffic has a clock (it almost always does), scheduled scaling is free insurance:

```bash
aws application-autoscaling put-scheduled-action \
  --service-namespace ecs \
  --scalable-dimension ecs:service:DesiredCount \
  --resource-id service/my-cluster/my-service \
  --scheduled-action-name business-hours-floor \
  --schedule "cron(0 8 ? * MON-FRI *)" \
  --scalable-target-action MinCapacity=10,MaxCapacity=50
```

This changes the *min and max* of the scalable target on a schedule. Target Tracking still runs — it just has a higher floor during business hours. This is the single best defense against the **"scaled to zero during peak hours"** CloudFormation drift pattern you've already encountered, because the scheduled action is evaluated independently of alarm state.

---

## 🤔 Reflection prompts

1. You have a web service. Requests-per-task is the cleanest load signal. You configure Target Tracking on `ALBRequestCountPerTarget` with target=100. You go from 500 req/s (5 tasks ideal) to 2000 req/s in 30 seconds. What happens? What could go wrong? What's the upper bound on how fast this can respond?
2. Your service has a 4-minute cold start (JVM, large container). What does this do to your scaling strategy? How do you work around it?
3. Your team wants "scale to zero overnight to save money." What are the three options? What are the tradeoffs?
4. The CloudFormation bug where services scaled to zero at peak — describe three distinct root causes that produce this symptom. *(This is interview-grade; take it seriously.)*

---

## 🧪 Lab: Build it, load-test it, watch it scale

👉 **[Go to Lab 5](./lab.md)** — deploy a service behind an ALB with Target Tracking, generate load with `hey`, screenshot the scaling activity from CloudWatch.

---

## 📚 Canonical reading

- [Service auto scaling](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/service-auto-scaling.html)
- [Target tracking scaling policies](https://docs.aws.amazon.com/autoscaling/application/userguide/application-auto-scaling-target-tracking.html)
- [Step scaling policies](https://docs.aws.amazon.com/autoscaling/application/userguide/application-auto-scaling-step-scaling-policies.html)
- [CloudWatch Embedded Metric Format](https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/CloudWatch_Embedded_Metric_Format.html) — for custom metrics

## ✅ Exit criteria

- [ ] You deployed a service with Target Tracking and watched it scale out *and* in
- [ ] You can name at least three gotchas of Target Tracking from memory
- [ ] You explained scheduled + target tracking combined in your own words
- [ ] You identified three distinct root causes of "service scaled to zero during peak" (you've seen at least one firsthand)

→ **Phase 0 capstone:** combine modules 1–5 into the capstone deploy described in [phase-0 README](../../phase-0-mvp/README.md).
