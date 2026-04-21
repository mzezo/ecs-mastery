# Module 17: ECS Anywhere & Hybrid

**Time:** 3 hours
**Output:** You know when ECS Anywhere fits and when it's an expensive distraction.

---

## 🧠 What ECS Anywhere is

ECS control plane in AWS, data plane on **your hardware** (on-prem servers, edge devices, other clouds). Register an external instance with the ECS agent + SSM agent, it joins a cluster as "EXTERNAL" launch type.

Key characteristics:
- Same task defs, same scheduling, same APIs
- **No ALB integration** on external instances — use external LB
- **No awsvpc** on external instances (network constraint)
- **No Fargate** on external instances (obviously)
- Charges: $0.01025/hour per managed instance + data

---

## 🎯 When it actually fits

- **Hybrid migration:** run containers on-prem during phased cloud migration, consolidate on one orchestrator
- **Edge computing:** factory floor, retail store, medical device — need containers but not in AWS
- **Data sovereignty:** workloads must stay in-country when no AWS region is local
- **Existing hardware sunk cost:** can't justify re-buying in cloud

---

## 🚫 When it doesn't

- "We want multi-cloud" — ECS Anywhere doesn't solve multi-cloud, it just runs ECS agents elsewhere
- Performance-critical — agent overhead and control plane round-trips add latency
- Simple cloud-native migration — just move to Fargate, skip the hybrid step
- You're considering it because "EKS Anywhere exists" — different product, different needs

---

## 🔌 Setup essentials

1. External instance: Linux (Amazon Linux 2, Ubuntu, RHEL) with net access to AWS
2. Install SSM agent + ECS agent + register with activation code
3. Register as capacity in a cluster (EXTERNAL launch type)
4. Deploy tasks with `requiresCompatibilities: [EXTERNAL]`

Networking: typically `bridge` mode since awsvpc depends on VPC ENIs you don't have. Port mappings, external load balancer.

---

## 🧪 Lab (optional — requires local hardware or VM)

1. Register a local VM as external instance in an AWS cluster
2. Deploy a task definition to EXTERNAL capacity
3. Observe logs flow to CloudWatch
4. Measure control plane latency for task lifecycle events

→ Next: **[Module 18: Governance](../18-governance/)**
