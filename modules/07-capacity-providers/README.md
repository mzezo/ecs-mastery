# Module 7: Capacity Providers Deep Dive

**Time:** 4 hours
**Prerequisite:** Phase 0 complete
**Output:** You can design a capacity provider strategy for any workload with cost + reliability tradeoffs explicit.

---

## 🧠 Why capacity providers exist

Before capacity providers, you had `launchType: FARGATE` or `launchType: EC2`. Binary. No blending.

Capacity providers abstract **where tasks run** from **how many run**. A cluster has one or more capacity providers. A service picks a **strategy** — which providers, in what ratio, with what base reserve. ECS schedules tasks to honor that strategy.

The unlock: **Spot + on-demand mixing, automatic cluster auto-scaling, and blue/green host migrations** — all without service code changes.

---

## 📋 The providers

| Provider | Managed by | Cost | Interruptible? |
|---|---|---|---|
| `FARGATE` | AWS | Baseline | No |
| `FARGATE_SPOT` | AWS | ~70% off | Yes (2-min notice) |
| Your ASG (EC2) | You | Depends on instances + Spot | Depends |

For EC2: you create an **Auto Scaling Group**, then register it as a capacity provider. Enable **managed scaling** and ECS publishes the `CapacityProviderReservation` metric, which drives the ASG to scale.

---

## 🧮 Strategy semantics

A strategy is an array of `{capacityProvider, weight, base}`:

- **`base`**: how many tasks *must* go to this provider before any go elsewhere. Only one provider can have `base > 0` per strategy.
- **`weight`**: the ratio for *additional* tasks beyond the base.

### Example 1: "Guaranteed minimum on demand, rest on Spot"
```json
[
  { "capacityProvider": "FARGATE",      "base": 2, "weight": 1 },
  { "capacityProvider": "FARGATE_SPOT", "weight": 4 }
]
```
Tasks 1–2: on-demand. Tasks 3+: 4:1 split between on-demand (1) and Spot (4). So at 10 tasks: 2 base + 2 weighted on-demand + 6 Spot.

### Example 2: "Cheap by default, fall back on demand"
```json
[
  { "capacityProvider": "FARGATE_SPOT", "weight": 4 },
  { "capacityProvider": "FARGATE",      "weight": 1 }
]
```
80% Spot, 20% on-demand, no guarantees. If Spot capacity vanishes, the 20% on-demand remains.

### Example 3: "Spot first, on-demand burst"
Doesn't exist cleanly. Base is one-shot (per strategy). If you want dynamic fallback, you need multiple services or custom orchestration.

---

## 📊 Managed scaling for EC2 capacity providers

When you enable managed scaling on an EC2 capacity provider:

1. ECS publishes `CapacityProviderReservation` (%) metric for the cluster
2. Target = 100 by default (means "fit all tasks tightly")
3. ECS creates a target-tracking policy on the ASG with that metric
4. ASG scales EC2 capacity up/down to keep task demand satisfied

Target tuning:
- **Target = 100:** max density, minimum spare capacity — slowest to absorb scale-out bursts
- **Target = 80:** ~20% spare — faster burst absorption, costs more
- **Target = 50:** ~50% spare — for SLO-critical services

**Warm pool pattern:** set target = 80, maintain min instances = some floor. You always have headroom.

---

## 🧯 FARGATE_SPOT interruption handling

Spot capacity can be reclaimed. You get:

1. **2-minute warning** delivered as SIGTERM to container + EventBridge event
2. Task taken out of ALB target group (deregister delay applies)
3. Task stopped with `stopCode: TerminationNotice`

**What your app must do:**
- Handle SIGTERM: stop accepting new work, finish current work, exit cleanly
- Make work idempotent (retries safe)
- Commit state frequently (checkpoint, ack messages)

**What your infrastructure must do:**
- Never run a service *only* on Spot (use base on-demand)
- Diversify Spot instance types (multiple ASGs or mixed instance policies)
- Alarm on `TerminationNotice` stops > threshold/hour

---

## 🎯 Strategy recipes by workload

| Workload | Strategy |
|---|---|
| **Prod API with SLO** | 100% FARGATE or EC2 on-demand. No Spot. |
| **Prod API, cost-sensitive** | 2-3 base FARGATE, weight-4 FARGATE_SPOT. Tolerate < 5% interruption impact. |
| **Dev/staging** | 100% FARGATE_SPOT. It's OK if it breaks. |
| **Batch/async workers** | 100% FARGATE_SPOT with idempotent processing |
| **High-throughput, stable** | EC2 ASG with Spot diversification, large instances, ENI trunking |
| **Predictable peak** | Scheduled scaling of the ASG (for EC2) + strategy with base on-demand |

---

## 🧪 Lab

1. Create a cluster with both `FARGATE` and `FARGATE_SPOT` capacity providers
2. Deploy a service with strategy base=1 FARGATE + weight=4 FARGATE_SPOT
3. Scale it to 10 tasks; count the distribution
4. Simulate a Spot interruption: manually stop a Spot task
5. Watch the service replace it — where does the replacement land?

---

## 📚 Reading

- [Capacity providers](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/cluster-capacity-providers.html)
- [Cluster Auto Scaling](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/asg-capacity-providers.html)
- [Handling Spot interruptions](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/fargate-capacity-providers.html)

→ Next: **[Module 8: Scaling Policies in Depth](../08-scaling-policies/)**
