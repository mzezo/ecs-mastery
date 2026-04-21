# Module 12: Multi-Region & Disaster Recovery

**Time:** 5 hours
**Output:** You can design active-active or active-passive multi-region ECS architectures with RPO/RTO numbers.

---

## 🧠 The taxonomy

| Pattern | RTO | RPO | Cost | Complexity |
|---|---|---|---|---|
| **Backup & restore** | Hours | Hours | Low | Low |
| **Pilot light** | 30min–1h | Minutes | Medium | Medium |
| **Warm standby** | Minutes | Seconds | High | High |
| **Active-active** | Seconds | Near-zero | Very high | Very high |

Pick the cheapest pattern that meets your real business RTO/RTO, not your aspirational ones. Most services don't need active-active.

---

## 🌍 Active-active design

**Traffic routing:**
- **Route 53 latency-based routing** — users hit nearest region, failover on health
- **Global Accelerator** — anycast IPs, instant failover, no DNS TTL waiting
- **CloudFront** — origin failover between regions for cached workloads

For low-latency-critical, Global Accelerator wins. For cost, Route 53. For static + dynamic, CloudFront w/ Lambda@Edge routing.

**Data layer (the hard part):**
- **DynamoDB Global Tables** — eventually consistent, last-write-wins, single-digit ms
- **Aurora Global Database** — async cross-region replication, ~1s lag, one writer region
- **S3 Cross-Region Replication** — async, minutes of lag
- **Event streaming via MSK/Kinesis** — manual replication, your code handles conflicts

**The consistency question:** multi-region = eventual consistency. Design your app for it. Idempotent operations, conflict resolution, version vectors.

---

## 🏗️ Per-service deployment

Same ECS service stack deployed in each region via the same IaC module. Parameterize:
- VPC CIDRs (non-overlapping for future peering)
- Data layer endpoints (each region has its replica)
- Secrets (replicated Secrets Manager)
- ECR (cross-region replication enabled)

**ECR replication:** push once, pulls available in all replica regions. Adds ~minutes of lag; handle with retry-on-deploy.

---

## 🚦 Failover mechanics

Automated (preferred):
- Route 53 health checks against ALB endpoints in each region
- Health check fails → traffic shifts to healthy region
- DNS TTL dictates convergence time (use 60s, not 300s)

Manual (for controlled scenarios):
- Runbook-driven weight flips
- Great for testing, compliance windows

**Never have a single-human-dependency failover.** Document + automate + test.

---

## 🧪 DR testing (the thing everyone skips)

- **Quarterly** — tabletop exercise, read the runbook, identify gaps
- **Semi-annually** — actual failover in staging
- **Annually** — full game day: real prod failover during a low-traffic window

Track: MTTD (detection), MTTR (recovery), data loss. Measure improvement over time.

---

## 🧮 Per-region sizing

Active-active with 2 regions:
- If 100% load splits 50/50: size each for 100% (must absorb if other fails)
- Cost: ~2x vs single-region
- Some orgs accept 75% each — degraded service during failover

Active-passive:
- Primary sized for 100%
- Secondary sized for minimum warm-keepalive (often 20–30%), scales up on failover
- Cost: ~1.2–1.3x vs single-region
- Tradeoff: failover isn't seamless — passive must scale out

---

## 📚 Reading

- [AWS Multi-Region Fundamentals whitepaper](https://docs.aws.amazon.com/whitepapers/latest/aws-multi-region-fundamentals/aws-multi-region-fundamentals.html)
- [Advanced Multi-AZ Resilience Patterns](https://docs.aws.amazon.com/whitepapers/latest/advanced-multi-az-resilience-patterns/advanced-multi-az-resilience-patterns.html)
- [AWS Well-Architected: Reliability Pillar](https://docs.aws.amazon.com/wellarchitected/latest/reliability-pillar/welcome.html)

→ **Project C** [Multi-Region Active-Active](../../projects/C-multi-region/) — build it.
