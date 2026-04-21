# ECS & Auto Scaling Cheat Sheet

> Pin this. Everything you'll reach for during interviews and incidents.

---

## 🗂️ Object model at a glance

| Object | What it is | Lives where |
|---|---|---|
| **Cluster** | Logical namespace | ECS control plane |
| **Task Definition** | Immutable container blueprint (versioned) | ECS control plane |
| **Task** | Running instance of a task definition | Fargate / EC2 / Anywhere |
| **Service** | Controller that keeps N tasks running + LB integration | ECS control plane |
| **Capacity Provider** | Abstraction over compute source (FARGATE, FARGATE_SPOT, ASG) | Cluster-attached |
| **Container Agent** | Daemon on EC2 that registers instance + runs tasks | EC2 only |
| **ENI** | Network interface attached to each awsvpc task | Your VPC |

---

## ⚡ Essential AWS CLI

### Service operations
```bash
# List services in a cluster
aws ecs list-services --cluster $CLUSTER

# Describe a service (the incident first-command)
aws ecs describe-services --cluster $CLUSTER --services $SVC \
  --query 'services[0].[status,desiredCount,runningCount,pendingCount,events[:5]]'

# Force a new deployment (re-pulls image, replaces tasks)
aws ecs update-service --cluster $CLUSTER --service $SVC --force-new-deployment

# Change desired count manually (bypass autoscaling temporarily)
aws ecs update-service --cluster $CLUSTER --service $SVC --desired-count 5
```

### Task inspection
```bash
# List tasks for a service
aws ecs list-tasks --cluster $CLUSTER --service-name $SVC

# Why did a task stop? (the second incident command)
aws ecs describe-tasks --cluster $CLUSTER --tasks $TASK_ARN \
  --query 'tasks[0].[lastStatus,stopCode,stoppedReason,containers[].reason]'

# Exec into a running task (ECS Exec must be enabled)
aws ecs execute-command --cluster $CLUSTER --task $TASK_ARN \
  --container app --interactive --command "/bin/sh"
```

### Scaling
```bash
# Register as scalable target (you must do this FIRST)
aws application-autoscaling register-scalable-target \
  --service-namespace ecs \
  --resource-id service/$CLUSTER/$SVC \
  --scalable-dimension ecs:service:DesiredCount \
  --min-capacity 2 --max-capacity 20

# Show all scaling policies on a service
aws application-autoscaling describe-scaling-policies \
  --service-namespace ecs --resource-id service/$CLUSTER/$SVC

# Show scaling activity history (incident command #3)
aws application-autoscaling describe-scaling-activities \
  --service-namespace ecs --resource-id service/$CLUSTER/$SVC

# Schedule a min/max change
aws application-autoscaling put-scheduled-action \
  --service-namespace ecs \
  --scalable-dimension ecs:service:DesiredCount \
  --resource-id service/$CLUSTER/$SVC \
  --scheduled-action-name peak-hours \
  --schedule "cron(0 9 ? * MON-FRI *)" \
  --scalable-target-action MinCapacity=10,MaxCapacity=50
```

---

## 🔁 Task lifecycle (memorize in order)

```
PROVISIONING → PENDING → ACTIVATING → RUNNING → DEACTIVATING → STOPPING → DEPROVISIONING → STOPPED
```

| Stuck in... | Usually means |
|---|---|
| `PROVISIONING` | ENI can't be created (subnet full, SG limit, no IPs) |
| `PENDING` | Waiting for capacity (EC2 capacity exhausted, Fargate quota) |
| `ACTIVATING` | Waiting for load balancer target registration or health checks |
| `DEACTIVATING`/`STOPPING` | `stopTimeout`, draining, health check grace |

---

## 🎛️ IAM — the two roles nobody gets right at first

| Role | Purpose | Typical perms |
|---|---|---|
| **Execution Role** | Used by ECS/Fargate agent to **pull image, write logs, fetch secrets** | `ecr:*` read, `logs:*`, `secretsmanager:GetSecretValue`, `ssm:GetParameters`, `kms:Decrypt` |
| **Task Role** | Used by **your application code** inside the container | Whatever your app needs (S3, DynamoDB, etc.) |

**Memory device:** *Execution = setup. Task = runtime.*

---

## 🕸️ Network modes (and when to use each)

| Mode | Per-task ENI? | Use case |
|---|---|---|
| `awsvpc` | **Yes** | Default. Required for Fargate. Best isolation, SG per task. |
| `bridge` | No (shares host) | EC2 only, legacy, dynamic port mapping |
| `host` | No (uses host) | EC2 only, one task per port per host (edge case) |
| `none` | No networking | Testing/specialized workloads |

**Rule:** Use `awsvpc`. Only deviate with a written justification.

---

## 📊 Scaling policy cheat-grid

| Policy | Reaction speed | Complexity | Best for |
|---|---|---|---|
| **Target Tracking** | Moderate (60–120s) | Low | Steady utilization-driven scaling |
| **Step Scaling** | Fast if configured right | Medium | Burst-prone, SLO-critical |
| **Scheduled** | Instant at time | Low | Predictable patterns |
| **Scheduled + Target Tracking** | Fast + safe | Low | **Production default** for business-hours workloads |

---

## 🚦 Capacity providers cheat-grid

| Provider | Pros | Cons | Use when |
|---|---|---|---|
| `FARGATE` | Zero ops, fast scale | Most expensive | Default for most workloads |
| `FARGATE_SPOT` | 70% cheaper | 2-min interrupt notice | Stateless, fault-tolerant batch |
| `EC2` (ASG) | Cheapest at scale, GPU/custom AMI, ENI trunking | You manage hosts | High scale, special compute, Windows with custom setups |
| **Mix w/ weights** | Cost + reliability blend | More config | Production: e.g., base=2 FARGATE + weight=4 FARGATE_SPOT |

### Capacity provider strategy example
```json
[
  { "capacityProvider": "FARGATE",      "base": 2, "weight": 1 },
  { "capacityProvider": "FARGATE_SPOT", "weight": 4 }
]
```
Translation: Always keep 2 on-demand Fargate tasks (base=2). For every additional task, place 4 on Spot for every 1 on on-demand (weight ratio).

---

## 📈 Metrics that matter

| Metric | Source | Good for scaling? | Notes |
|---|---|---|---|
| `CPUUtilization` | `AWS/ECS` | OK | Lagging indicator, averaged across tasks |
| `MemoryUtilization` | `AWS/ECS` | Risky | Memory doesn't always correlate with load |
| `RequestCountPerTarget` | `AWS/ApplicationELB` | **Best for HTTP** | Load *cause*, not symptom |
| `ApproximateNumberOfMessagesVisible` | `AWS/SQS` | **Best for queues** | Scale workers on queue depth |
| Custom EMF metrics | App → CloudWatch | Best when available | p99 latency, in-flight, queue time |

---

## 🔌 ALB integration essentials

- **Target group type:** `ip` (for `awsvpc`) — not `instance`
- **Health check grace period:** Set generously for slow starters (JVM apps: 120–180s). Too low = healthy tasks killed before they're ready.
- **Deregistration delay (draining):** Default 300s. Drop to 30–60s for stateless fast apps; keep 300s if clients hold long connections.
- **Stickiness:** Off by default, on for websockets/stateful. Think hard before enabling.
- **Slow start:** Gradually ramp traffic to new targets. Useful for warm-up-sensitive services.

---

## 🔒 Secrets — the right way

```json
"secrets": [
  { "name": "DB_PASSWORD",
    "valueFrom": "arn:aws:secretsmanager:us-east-1:123:secret:prod/db-AbCdEf" },
  { "name": "API_KEY",
    "valueFrom": "arn:aws:ssm:us-east-1:123:parameter/prod/api-key" }
]
```

- Use **Secrets Manager** for rotating credentials (DB passwords, API keys)
- Use **SSM Parameter Store** (SecureString) for config values that rarely change (cheaper)
- Execution role needs: `secretsmanager:GetSecretValue`, `ssm:GetParameters`, `kms:Decrypt`
- **Never** put secrets in environment variables inline in task defs — they leak to CloudTrail/logs

---

## 💰 Cost optimization quick wins

1. **Use `FARGATE_SPOT`** for non-critical or stateless workloads (70% discount)
2. **Right-size** based on Container Insights CPU/mem usage (most tasks are 2x over-provisioned)
3. **Compute Savings Plans** cover Fargate — commit to 1yr/3yr for baseline capacity
4. **Graviton (ARM)** — 20% cheaper than x86 Fargate, if your image supports it
5. **Delete zombie services** from dev/staging accounts nightly
6. **Consolidate log groups** and set retention (30-day default bleeds money)

---

## 🧯 Scaling patterns by workload

| Workload | Pattern |
|---|---|
| **HTTP API, steady traffic** | Target Tracking on `RequestCountPerTarget` |
| **HTTP API, business hours** | Scheduled (set min) + Target Tracking |
| **HTTP API, spiky** | Step Scaling with aggressive upper steps |
| **Queue worker** | Target Tracking on `ApproximateNumberOfMessagesVisible` / task count |
| **Batch job** | Step Scaling on backlog; scale to 0 via scheduled action overnight |
| **Stateful** | Usually *don't* autoscale; use larger fewer tasks + graceful draining |
| **Cold-start heavy (JVM)** | Scheduled pre-warm + Target Tracking with long cooldown |

---

## 🚨 Incident response — the first 5 commands

When something's wrong, run these in order:

```bash
# 1. What does the service think?
aws ecs describe-services --cluster $C --services $S \
  --query 'services[0].[status,desiredCount,runningCount,events[:10]]'

# 2. Why are tasks stopping? (look at ALL stopped in last hour)
aws ecs list-tasks --cluster $C --service-name $S --desired-status STOPPED | \
  jq -r '.taskArns[]' | \
  xargs -I {} aws ecs describe-tasks --cluster $C --tasks {} \
  --query 'tasks[0].[stoppedAt,stopCode,stoppedReason]'

# 3. What is auto-scaling doing?
aws application-autoscaling describe-scaling-activities \
  --service-namespace ecs --resource-id service/$C/$S --max-results 20

# 4. What do the alarms look like?
aws cloudwatch describe-alarms --state-value ALARM \
  --query 'MetricAlarms[?contains(AlarmName, `'$S'`)]'

# 5. Tail logs
aws logs tail /ecs/$S --follow --since 15m
```

---

## 🧠 Scaling decision tree

```
New service. Do I know its traffic pattern?
│
├─ No → Start Target Tracking on CPU 50%, min=2, max=10. Observe for 2 weeks.
│
└─ Yes, has daily/weekly pattern?
   │
   ├─ Yes → Scheduled min/max + Target Tracking on best metric
   │
   └─ No, it's bursty
      │
      ├─ Cold start < 30s → Target Tracking, tight cooldown
      │
      └─ Cold start > 60s → Step Scaling with big upper steps + warm pool strategy
```

---

## 🔑 Keywords to drop in interviews

- "**Lagging control loop**" — explains Target Tracking's responsiveness issue
- "**ENI trunking**" — EC2 feature that multiplies awsvpc task density
- "**Graceful draining**" — the ALB deregistration delay behavior
- "**Capacity provider managed scaling**" — the ASG metric the cluster manages for you
- "**Circuit breaker**" — the deployment feature that auto-rolls-back failed deploys
- "**ECS Exec**" — SSM-based shell into a task (no SSH)
- "**Service Connect**" — ECS's native service discovery + mTLS
- "**Fargate ephemeral storage**" — the 20GB default you can raise to 200GB

---

→ Back to [README](../README.md)
