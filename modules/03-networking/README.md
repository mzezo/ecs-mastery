# Module 3: Networking Fundamentals

**Time:** 3 hours
**Output:** You can debug any ECS networking issue from first principles.

---

## 🧠 The awsvpc model

In `awsvpc` mode, **every task gets its own ENI** with its own private IP in your VPC. Consequences:

- Each task has its own security group(s)
- Each task consumes a subnet IP
- ENI limits per EC2 instance cap task density (see ENI trunking)
- VPC Flow Logs, NACLs, VPC endpoints all work naturally

This is what you want. The old `bridge`/`host` modes share the host's network, lose per-task isolation, and create port-mapping hell.

---

## 🧮 Subnet IP planning

A Fargate task = 1 IP. Plus overhead for ENIs during task replacement (deploys double up briefly).

**Formula:** `max_tasks * 1.5` IPs minimum per subnet (1.5 accounts for rolling deploy headroom with `maximumPercent=200`).

Common mistake: `/27` subnets (32 IPs, ~27 usable). Fine for small services, fatal at scale. Use `/24` or `/23` for ECS subnets.

Monitor `AvailableIpAddressCount` per subnet. Alarm at < 20%.

---

## 🛣️ The common network topologies

### Public subnet, public IP (the "quick lab" pattern)
- `assignPublicIp=ENABLED`
- Tasks pull images directly from internet
- **Never use in production** for anything non-public

### Private subnet + NAT gateway (the "default prod" pattern)
- Tasks in private subnets, route 0.0.0.0/0 → NAT → IGW
- NAT gateway gets expensive at scale ($0.045/hr per gateway + $0.045/GB processed)
- Simple, reliable, secure

### Private subnet + VPC endpoints (the "cost-optimized prod" pattern)
- VPC endpoints for ECR API, ECR DKR, S3 (for ECR layers), CloudWatch Logs, Secrets Manager
- No NAT needed for AWS service traffic — just for non-AWS egress
- Significant cost savings at high task density
- More config, more things that can break

---

## 🏷️ Security groups per task

Design rule: **one SG per service**, named clearly, composable.

```
sg-webapp-prod    → allows inbound 8080 from sg-alb-prod
sg-alb-prod       → allows inbound 443 from 0.0.0.0/0
sg-db-prod        → allows inbound 5432 from sg-webapp-prod
```

Never use one mega-SG with 50 rules. You won't be able to reason about it in 6 months.

---

## 🪢 ENI trunking (the secret density multiplier)

Default: each awsvpc task on EC2 consumes one of the instance's ENIs. On a `c5.large`, that's 3 ENIs → 3 tasks max (one is the primary).

With **ENI trunking enabled** on supported instance types:
- The instance gets a "trunk ENI"
- Each task gets a "branch ENI" on the trunk
- Task density goes from 3 to 10+ depending on instance

Enable via account setting:
```bash
aws ecs put-account-setting --name awsvpcTrunking --value enabled
```

Only matters for EC2 launch type. If you're on Fargate, ignore this.

---

## 🔌 VPC endpoints ECS needs (private subnet, no NAT)

| Endpoint | Type | For |
|---|---|---|
| `com.amazonaws.region.ecr.api` | Interface | ECR control plane |
| `com.amazonaws.region.ecr.dkr` | Interface | ECR image pulls |
| `com.amazonaws.region.s3` | Gateway | ECR layer storage |
| `com.amazonaws.region.logs` | Interface | CloudWatch Logs |
| `com.amazonaws.region.secretsmanager` | Interface | Secrets |
| `com.amazonaws.region.ssm` | Interface | SSM Parameter Store |
| `com.amazonaws.region.ssmmessages` | Interface | ECS Exec |
| `com.amazonaws.region.ecs-agent` | Interface | EC2 agent (EC2 only) |
| `com.amazonaws.region.ecs-telemetry` | Interface | Container Insights |

Interface endpoints cost ~$0.01/hr each + $0.01/GB. Worth it for ECR pulls in high-traffic clusters.

---

## 🧪 Lab

1. Launch a task in a private subnet with no NAT and no endpoints → watch it fail with image pull error
2. Add the ECR + S3 + Logs endpoints → retry → succeeds
3. Read VPC Flow Logs for your task's ENI — see the endpoint traffic
4. Measure NAT data charges vs endpoint charges for 1 GB of pulls

→ Next: **[Module 4: IAM](../04-iam/)**
