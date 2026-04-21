# Module 2: Fargate vs EC2 Launch Types

**Time:** 2 hours
**Output:** You can justify the choice with concrete numbers and tradeoffs.

---

## 🧠 The core distinction

| | **Fargate** | **EC2** |
|---|---|---|
| Who manages the host? | AWS | You |
| Billing unit | Per-task vCPU-second + GB-second | Per EC2 instance-hour |
| Cold start | ~30–60s | ~0–5s (if capacity exists) |
| Per-task ENI | Always | Only with awsvpc mode |
| Custom kernel/AMI | No | Yes |
| GPU | Limited (only certain sizes) | Full support |
| Max per-task CPU | 16 vCPU | Limited by instance |
| Max per-task memory | 120 GB | Limited by instance |
| Daemon-set pattern (log shippers, etc.) | Not supported | Supported |
| ENI trunking (more tasks per instance) | N/A | Yes (supported instance types) |

---

## 💵 The cost conversation (the useful version)

At list price, Fargate costs ~**1.5–3x** what equivalent EC2 does. But that's before you count:

- **EC2 operational overhead:** patching, AMI management, cluster capacity tuning, agent upgrades
- **Utilization:** EC2 billed by the hour regardless of task density; Fargate billed per-task. If you can't fill instances to ≥70%, Fargate wins.
- **Spot:** FARGATE_SPOT is ~70% off. EC2 Spot can be deeper but needs your own interruption handling.
- **Reserved/Savings Plans:** Compute Savings Plans cover both. Apply them where your baseline is.

### The rule of thumb

- **< 20 tasks steady-state, varied workload:** Fargate wins on ops cost alone
- **> 100 tasks steady-state, homogeneous:** EC2 likely wins on compute cost
- **20–100 range:** do the math both ways

### The math you should actually do

```
Fargate monthly cost = tasks * (vCPU * $0.04048 + memGB * $0.004445) * 730h
EC2 monthly cost     = instances * instance_hourly_price * 730h
                     + management overhead (usually 10-20% of eng time)
```

Plug your own numbers. Don't guess.

---

## 🚦 When to pick each

**Pick Fargate when:**
- You're early — move faster, no host management
- Workload is spiky or unpredictable (no idle instance cost)
- Security/compliance benefits from AWS-managed host
- Per-task isolation matters (blast radius of a bad container)

**Pick EC2 when:**
- High steady-state scale (cost dominates)
- You need GPU, ARM-specific, or very large instances
- You need daemon-set patterns (per-host log shippers, observability agents)
- You have strict regulatory requirements about the host
- You need Windows containers with specific AD integration

**Pick both (mixed capacity providers in one cluster) when:**
- Baseline on EC2 (cost-optimized), bursts on Fargate (ops-simple)

---

## 🧪 Lab

Deploy the same task definition on both launch types. Measure:

1. Cold start time (launch → healthy)
2. Actual billed cost after running for 1 hour
3. Deploy time for a rolling update

Write up which you'd pick for: (a) a 5-req/sec internal tool, (b) a 10k-req/sec user-facing API, (c) a nightly batch that runs 30 min.

→ Next: **[Module 3: Networking](../03-networking/)**
