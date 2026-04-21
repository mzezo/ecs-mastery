# ECS Troubleshooting Playbook

> A systematic approach. When something breaks, run the ladder — don't guess.

---

## 🪜 The universal debug ladder

When *anything* is wrong with an ECS service, go in this order:

```
1. Service state      → Does ECS think this is healthy?
2. Task state         → Are individual tasks healthy?
3. Task logs          → What did the app say before it died?
4. Network path       → Can traffic reach the task?
5. Load balancer      → Is the target group healthy?
6. Scaling state      → Did auto-scaling do something surprising?
7. IAM / secrets      → Did permissions change?
8. Recent deploys     → Did anything recently change?
```

Jump around only after you've ruled the upper rungs out.

---

## 🔍 Common symptom → diagnosis map

### Symptom: "My service is returning 503s"

1. Is the ALB getting requests? → ALB `RequestCount` metric
2. Does the ALB have healthy targets? → Target group "Targets" tab
3. Are tasks RUNNING? → `describe-services` → runningCount
4. Are tasks passing the *ECS* task health check (if defined)? → `describe-tasks` → healthStatus
5. Are tasks passing the *ALB* target group health check? → Target group health

**Most common actual cause:** The ALB target group health check fails even though the app is up. Path wrong, SG blocks, or grace period too short.

### Symptom: "Deploy fails and rolls back"

1. Check service events — `describe-services --query 'services[0].events'`
2. Check the *new* task's stopped reason
3. Most common causes:
   - Image pull fails (ECR perm, image doesn't exist)
   - Health check fails (see above)
   - Resource exhausted (Fargate quota, EC2 capacity)
   - Secret fetch fails (Secrets Manager perm, secret doesn't exist)

### Symptom: "Auto-scaling isn't doing anything"

Check in order:

1. **Is the scalable target registered?** `describe-scalable-targets`. If empty → policy is orphaned.
2. **Is the CloudWatch alarm in ALARM state?** If OK, the scaling condition isn't met.
3. **What are the last scaling activities?** `describe-scaling-activities` — the StatusMessage usually tells you.
4. **Is `min == max`?** Set during an incident and forgotten. Classic.
5. **Is there an in-flight deployment?** ECS won't scale during deploys.

### Symptom: "My service's CPU is at 10% but ALB shows 5xx"

Tasks are up but can't serve requests. Usually:

- App is blocked on a downstream (DB, cache) that's slow
- App has an internal thread pool exhaustion
- Health check passes (shallow) but real traffic fails (deep)

**CPU-based scaling won't save you here.** Switch to `RequestCountPerTarget` or p99 latency-based custom metric.

### Symptom: "ECS Exec doesn't work"

Checklist:
- [ ] `enableExecuteCommand=true` on the service
- [ ] Task role has `ssmmessages:*` perms
- [ ] Task was started *after* the setting was enabled (service needs new deployment)
- [ ] SSM Session Manager prereqs (no VPC endpoint issue if private subnets)

Command to verify task is exec-capable:
```bash
aws ecs describe-tasks --cluster $C --tasks $T \
  --query 'tasks[0].enableExecuteCommand'
```

### Symptom: "Fargate tasks very slow to start"

Investigate:
- Image size (>1GB matters — pull takes longer)
- Ephemeral storage size (larger = slower cold start)
- No ECR pull-through cache / no private ECR in same region
- `platformVersion` set to an old version
- Secrets Manager / SSM round trips multiplying start time

Typical Fargate cold start: 30–60s. >90s means something's wrong.

---

## 🔬 Deep-dive: the stopped task forensics

When a task stopped unexpectedly, this is your template:

```bash
TASK=<arn>
aws ecs describe-tasks --cluster $C --tasks $TASK \
  --query 'tasks[0].{
    status: lastStatus,
    stopCode: stopCode,
    stoppedReason: stoppedReason,
    startedAt: startedAt,
    stoppedAt: stoppedAt,
    containers: containers[].{
      name: name,
      exitCode: exitCode,
      reason: reason,
      lastStatus: lastStatus,
      healthStatus: healthStatus
    }
  }'
```

`stopCode` values and meanings:

| stopCode | Means |
|---|---|
| `TaskFailedToStart` | Never got to RUNNING — look at `stoppedReason` for pull/resource/role issue |
| `EssentialContainerExited` | A container marked `essential:true` exited. Exit code tells you why. |
| `UserInitiated` | Someone (or a deploy) stopped it intentionally |
| `ServiceSchedulerInitiated` | Service replaced it (deploy, failed health check, desired count reduction) |
| `TerminationNotice` | Spot capacity reclaim (FARGATE_SPOT) |

---

## 🌐 Network path debugging

When tasks can't reach something (external API, RDS, another service):

```
Task → ENI → Subnet route table → IGW/NAT → Internet
                                → VPC endpoint → AWS service
                                → Peering / TGW → other VPC
```

Work outward from the task:

1. **Task SG allows outbound** (usually yes, default SG is open outbound)
2. **Destination SG allows inbound from task SG** (most common miss)
3. **NACLs** (rarely the cause, but check — they're stateless)
4. **Route table** has route to destination
5. **VPC endpoint** exists + has correct SG + has route

Debug from inside the task with ECS Exec:
```bash
# Exec in
aws ecs execute-command --cluster $C --task $T --container app \
  --interactive --command "/bin/sh"

# From inside:
nslookup my-db.region.rds.amazonaws.com
curl -v https://api.example.com
nc -zv my-db.region.rds.amazonaws.com 5432
```

---

## 📉 Metrics & logs: where to look

| What you're investigating | Where to look |
|---|---|
| Per-task CPU/memory | Container Insights → Tasks view |
| Per-service aggregate | `AWS/ECS` namespace → CPUUtilization/MemoryUtilization |
| ALB health | `AWS/ApplicationELB` → UnHealthyHostCount, TargetResponseTime, HTTPCode_Target_5XX_Count |
| Scaling decisions | `describe-scaling-activities` + CloudWatch Alarm history |
| App logs | Log group per task def family — `aws logs tail /ecs/$family --follow` |
| Deploy history | ECS service → Deployments tab, or CodeDeploy if B/G |
| Control-plane events | CloudTrail `eventSource=ecs.amazonaws.com` |

---

## 🧪 Pre-incident checklist (so you're ready)

Run this on any service you own:

- [ ] Alarm: `RunningTaskCount < desiredCount * 0.5` for 5 min → Pager
- [ ] Alarm: `UnHealthyHostCount > 0` on target group for 3 min → Pager
- [ ] Alarm: ALB 5XX rate > 1% for 5 min → Pager
- [ ] Alarm: `CPUUtilization > 85%` for 10 min → Warning
- [ ] Dashboard with: task counts, CPU/mem/req per target, ALB latency p50/p99, error rate, deploy markers
- [ ] ECS Exec is enabled (you'll want it mid-incident, can't enable then)
- [ ] Runbook linked in the alarm description
- [ ] Tags on service: `Owner`, `Runbook`, `Severity`

---

## 🆘 "I'm in an incident right now" — 3-minute checklist

Copy this to Slack/whatever for the on-caller:

```
[ ] Is there an active deploy? → `describe-services` events
[ ] What's the task count? Desired vs Running?
[ ] Any alarms firing besides the one that paged?
[ ] Did anyone push a new task def in the last hour?
[ ] Is this region-wide or one AZ?
[ ] Any dependency (DB, upstream API) degraded?
[ ] Can we roll back the last deploy? (force-new-deployment to prior task def)
```

**Rollback command (memorize):**
```bash
aws ecs update-service --cluster $C --service $S \
  --task-definition $FAMILY:$LAST_GOOD_REVISION --force-new-deployment
```

---

→ See also: [pitfalls.md](./pitfalls.md) · [cheatsheet.md](./cheatsheet.md) · [README](../README.md)
