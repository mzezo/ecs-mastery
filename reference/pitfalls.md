# Common ECS Pitfalls (and how to avoid them)

> The landmines. Every one of these has caused real production incidents. If you've hit 80% of these personally, you're senior. If you've *avoided* them by design, you're staff+.

---

## 🚨 Tier 1: Will cause a production incident

### 1. The service scales to zero during peak hours
**Symptom:** Perfectly healthy service drops to 0 tasks, usually during your highest-traffic window. ALB goes to 503.

**Root causes (all three can produce this same symptom):**
1. **CloudFormation/Terraform drift:** IaC sets `desiredCount=2` on every apply; autoscaling took it to 20; CI runs and stomps it back to 2 (or 0 if someone removed the parameter). *Fix:* use lifecycle ignores (`ignore_changes = [desired_count]` in Terraform, `UpdatePolicy` in CFN).
2. **Scaling min=0 with stale alarm state:** Scheduled action set min=0 overnight and the un-schedule-back-up action failed or was removed. *Fix:* never set min=0 on a prod-traffic-serving service; use explicit "off-hours" min>=1.
3. **Deployment circuit breaker rollback to a task def that can't start:** Circuit breaker rolled back to a revision whose image no longer exists in ECR (cleanup policy deleted it). *Fix:* retain images that are referenced by any active task def.

**Prevention:** Alarms on `RunningTaskCount < MinThreshold` for **every** prod service. PagerDuty on breach.

### 2. `CannotPullContainerError`
**Symptom:** Task goes PENDING → STOPPED fast. `stoppedReason` contains "CannotPullContainerError."

**Top causes in order of frequency:**
1. Execution role missing `AmazonECSTaskExecutionRolePolicy` (or ECR perms for private repos)
2. Fargate task in a private subnet with no NAT gateway and no VPC endpoint for ECR/S3
3. Image tag doesn't exist (typo, tag got deleted, immutable tags not in use)
4. ECR cross-account — repo policy doesn't grant pull to the caller account

**Debug ladder:** Role perms → network path → image tag existence → repo policy.

### 3. Task stuck in PROVISIONING forever
**Symptom:** Task never reaches RUNNING. Eventually `stoppedReason` mentions ENI or IP.

**Causes:**
- Subnet has no free IPs (more common than you'd think on `/27` subnets)
- Security group limit hit (5 per ENI default; 16 with quota increase)
- VPC ENI limit hit (service quota)

**Prevention:** Use `/24` minimum for ECS subnets. Monitor `AvailableIpAddressCount` CloudWatch metric.

### 4. ALB drains good tasks because health check fails during deploy
**Symptom:** Deploy shows "task failed ELB health check" and rolls back repeatedly. Old tasks work fine; new ones die.

**Causes:**
- `healthCheckGracePeriodSeconds` too low for your app's cold start (JVM apps need 120–180s)
- Health check path doesn't exist in new version (`/health` vs `/healthz`)
- Dependencies (DB, cache) unreachable from new task (SG rules, secrets wrong)

**Fix:** Enable **deployment circuit breaker**, raise grace period, ensure health check is a *shallow* liveness check (not a full DB query).

### 5. Deployment succeeds but old tasks linger forever
**Symptom:** `runningCount` stays above `desiredCount` for hours after deploy.

**Cause:** `maximumPercent=200` + tasks that won't drain due to long-running connections (websockets, long polls, SSE). Deregistration delay stretches.

**Fix:** Lower deregistration delay for stateless, handle `SIGTERM` in your app to close connections gracefully, consider `stopTimeout` in task def.

---

## ⚠️ Tier 2: Silent burn-the-budget

### 6. Target Tracking oscillation / thrashing
**Symptom:** Service keeps scaling up then down in ~5min cycles. Tasks constantly provisioning.

**Causes:**
- Traffic has oscillations faster than the scaling cooldown
- Scale-in is too aggressive
- Metric is noisy (too few tasks, small denominator effects)

**Fix:** Increase scale-in cooldown to 300–600s, switch to `RequestCountPerTarget` for smoother signal, or use a percentile-based custom metric.

### 7. All tasks on one AZ
**Symptom:** AZ outage takes out the whole service despite multi-AZ subnets configured.

**Cause:** Fargate default placement isn't AZ-balanced if subnets are listed and one has more free IPs. On EC2, `placementStrategies` unset.

**Fix:** For EC2 services, explicitly set:
```json
"placementStrategies": [
  { "type": "spread", "field": "attribute:ecs.availability-zone" },
  { "type": "spread", "field": "instanceId" }
]
```
For Fargate, ensure subnets are sized evenly.

### 8. Log group explosion
**Symptom:** CloudWatch Logs bill larger than the ECS bill.

**Causes:**
- No retention set (default = never expire)
- Debug-level logs in prod
- Every container log driver writes to its own log group with `latest` tags

**Fix:** Set retention on every log group (`aws logs put-retention-policy --days 30`), structure logs (EMF or JSON), consider FireLens → S3 for high-volume.

### 9. Secrets re-read on every task start (and that's fine, until it isn't)
**Symptom:** Secrets Manager `GetSecretValue` API throttling during mass-scaling events.

**Cause:** Every new task fetches secrets on startup. If you scale from 10→500 tasks and each hits Secrets Manager, you'll hit the 10,000/sec TPS limit across region.

**Fix:** Cache at the cluster level (sidecar proxy), reduce secret reads via ECS secrets (pre-injected by agent, not per-app API calls), request limit increases proactively.

### 10. FARGATE_SPOT interruption handling
**Symptom:** Random task restarts every few hours, brief 5xx spikes.

**Cause:** Spot capacity reclaimed with 2-minute warning (SIGTERM). App doesn't handle SIGTERM → connections dropped mid-request.

**Fix:** Implement graceful shutdown, subscribe to the Spot interruption SQS via EventBridge, **never use FARGATE_SPOT alone** — always mix with on-demand via base=N.

---

## 🤔 Tier 3: Architecture-level traps

### 11. Service-per-container when you wanted a pod
**Symptom:** "I have an app + a sidecar (logging/proxy/adapter), and I deployed them as separate services. They can't find each other. Why?"

**Cause:** Sidecars are **containers in the same task definition**, sharing network and lifecycle. If they're separate services, they're separate tasks on separate hosts with separate ENIs. That's not a sidecar; that's two services.

**Fix:** One task def, multiple `containerDefinitions`, shared `awsvpc` networking = `localhost:<port>`.

### 12. Scaling EC2 launch type without a cluster auto scaling (CAS) capacity provider
**Symptom:** Service wants to scale up, Fargate tasks start instantly, but EC2 tasks stay in PENDING forever.

**Cause:** No capacity. Without a capacity provider tied to an ASG with managed scaling, the ASG doesn't know the cluster needs more hosts.

**Fix:** Use **capacity providers with managed scaling enabled** — the cluster publishes a `CapacityProviderReservation` metric that the ASG scales on.

### 13. "Let's scale on memory" — the false god
**Symptom:** Memory-based scaling doesn't respond to load, or responds wrong.

**Cause:** JVM and Go apps allocate heap lazily; memory only rises when GC happens. Python/Node memory is often stable regardless of load. Memory usually correlates poorly with request volume.

**Fix:** Use memory as a **protection** (high threshold triggers scaling to prevent OOM), not a **steady-state signal**. Use CPU or request count as primary.

### 14. IAM: giving tasks too much
**Symptom:** Audit finding: task role has `*:*` or `s3:*` on `arn:*`.

**Cause:** Dev set up the task role with "AdministratorAccess" to unblock something, never tightened.

**Fix:** Least-privilege from day one, IAM Access Analyzer reviews, one task role per service (never share).

### 15. Shared task definition families across environments
**Symptom:** Prod and staging reference the same task def family. Someone deploys to staging with `:latest` image; prod autoscaling picks up a new revision; boom.

**Fix:** Per-environment task def families (`myapp-prod`, `myapp-staging`), immutable image tags (git SHA), never use `:latest` in prod.

---

## 🧭 The "why would anyone ever..." patterns

These sound dumb but are extremely common:

- **`:latest` image tag in production.** Pins to whatever was last pushed. Rollback is impossible. Always use immutable tags.
- **Task definition with hard-coded secrets in env vars.** Shows up in CloudTrail. Shows up in `describe-task-definition` output. Use `secrets` field.
- **One giant cluster for all envs.** Cluster is free; separate them.
- **`networkMode: bridge` "because we don't need awsvpc."** You need awsvpc unless you have a specific reason not to. EFS mounts, per-task SGs, and VPC Flow Logs all depend on it.
- **Running DB migrations as a container in the app task def.** Now every task startup runs migrations, races with other tasks, fails non-idempotently. Use a one-off task or a deploy-time CodeBuild step.

---

## 🎯 The "I've seen it once" list

Things you'll encounter maybe twice in your career but remember when you do:

- **Private IP exhaustion in a shared VPC** — Fargate tasks starved for ENIs
- **ECR pull-through cache misconfiguration** — mysterious slow deploys
- **Cross-region ECR replication lag** — deploys succeed in us-east-1, fail in us-west-2 for 10 minutes
- **Container instance draining that never completes** — agent reporting wrong state to control plane
- **`stopTimeout` exceeded during deploy** — old tasks killed mid-request because app ignores SIGTERM

---

→ See also: [troubleshooting.md](./troubleshooting.md) · [rubric.md](./rubric.md) · [README](../README.md)
