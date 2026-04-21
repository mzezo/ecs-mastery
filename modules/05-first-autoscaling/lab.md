# Lab 5: Auto-Scaling Service in Action

**Time:** 90 min
**Cost:** ~$1–2 if you clean up same day
**You'll need:** Completed Labs 1–4, `hey` or `ab` installed locally

---

## 🎯 Goals

1. Deploy a stateless web service on Fargate behind an ALB
2. Wire Target Tracking scaling (CPU + request count)
3. Generate load; watch it scale out
4. Stop load; watch it scale in
5. Observe — and explain — the scale-in lag

---

## Architecture

```
  [hey/ab load gen] → [ALB] → [Target Group] → [ECS Service: 2–10 tasks]
                                                      │
                                                      ▼
                                          [App Auto Scaling policies]
                                                      │
                                                      ▼
                                              [CloudWatch alarms]
```

---

## Step 1 — Use IaC this time

From here on, stop clicking and start writing Terraform. The file `main.tf` in this lab's directory has a complete setup. Read it before you apply.

```bash
cd modules/05-first-autoscaling/lab-assets/
terraform init
terraform apply
```

Key resources created:

- VPC + 2 public subnets (for brevity — prod would use private + NAT)
- ALB + target group + listener
- ECS cluster + task def (small Python/Flask app that burns CPU proportionally to request count)
- ECS service, 2 tasks desired, min=2 max=10
- **Two** scaling policies: CPU target 50% and requests-per-target target 100

## Step 2 — Verify the scalable target exists

```bash
aws application-autoscaling describe-scalable-targets \
  --service-namespace ecs \
  --resource-ids service/ecs-mastery-lab/webapp
```

> **Stop:** If this returns an empty array, nothing is going to scale. The scaling policy references a target that doesn't exist. This is the silent-failure mode. Fix IaC first.

## Step 3 — Baseline the metrics

Before load, take a screenshot of:
- `AWS/ECS` → `CPUUtilization` for your service (should be ~1–5%)
- `AWS/ApplicationELB` → `RequestCountPerTarget` (should be ~0)
- ECS service → "Tasks" tab showing 2 running

## Step 4 — Generate load

Get the ALB DNS from Terraform output:

```bash
ALB=$(terraform output -raw alb_dns)
```

Light load first — feel it out:

```bash
hey -z 30s -c 10 http://$ALB/burn
```

Now real load:

```bash
hey -z 5m -c 200 http://$ALB/burn
```

## Step 5 — Watch it scale

In one terminal:

```bash
watch -n 5 "aws ecs describe-services \
  --cluster ecs-mastery-lab --services webapp \
  --query 'services[0].[desiredCount,runningCount,pendingCount]' --output table"
```

In another, watch events:

```bash
watch -n 5 "aws ecs describe-services \
  --cluster ecs-mastery-lab --services webapp \
  --query 'services[0].events[:5]' --output table"
```

Open CloudWatch → Alarms. You'll see the alarms firing.

> **Prediction exercise:** Before looking, predict: how long from load-start until the first new task is RUNNING and taking traffic?
>
> <details><summary>What you'll actually see</summary>
>
> ~60s for the alarm to breach (1-minute metric period), + ~20s for the scaling policy to act, + ~30–60s for Fargate to provision the new task, + ~30s for the ALB health check to pass, + ~15s target group registration. Total: **~2.5–4 minutes** from "load starts" to "new task taking traffic." This is the lagging-control-loop problem. Can you beat it? That's what Step Scaling + pre-warming are for.
> </details>

## Step 6 — Observe the scale-in lag

Stop the load generator. Watch the service.

- How long before `desiredCount` drops?
- How long before the tasks actually stop?
- Where's the time going?

Notice: scale-in is **deliberately slower** than scale-out. Target Tracking's default scale-in cooldown is 300s, and it requires the metric to stay below threshold for multiple datapoints. This is a feature, not a bug — you don't want to scale in aggressively and then need to scale back out 30 seconds later.

## Step 7 — Break the scale-in

Run this to see thrashing:

```bash
# Oscillating load: 60s on, 60s off, repeat
while true; do
  hey -z 60s -c 200 http://$ALB/burn
  sleep 60
done
```

Watch the scaling activity. What do you see? How would you fix it?

<details><summary>The fix</summary>

Increase the scale-in cooldown, or add a scheduled action that sets a higher minimum during predictably busy windows, or switch to Step Scaling with larger cooldowns. The root cause is that your metric signal is oscillating *faster than your controller's response time.* You have to either smooth the signal or make the controller more patient.
</details>

## Step 8 — Read the CloudWatch scaling activity

```bash
aws application-autoscaling describe-scaling-activities \
  --service-namespace ecs \
  --resource-id service/ecs-mastery-lab/webapp \
  --max-results 10
```

Every row is a scaling decision. `StatusMessage` tells you why it did what it did. **Memorize this command** — it's the first thing to run in a scaling incident.

## Step 9 — Clean up

```bash
terraform destroy
```

---

## 📝 Post-lab deliverables (for your notes)

Create `lab-5-notes.md` with:

1. A screenshot of the scaling activity graph showing tasks going 2 → N → 2
2. Your measured time-to-first-new-task-healthy
3. Your answer to: "I have a service with a 90-second cold start. How do I configure scaling to maintain p99 < 500ms under 10x-in-60-seconds bursts?"
4. A paragraph on why `RequestCountPerTarget` is often better than CPU

→ Phase 0 complete. Capstone time, then **[Phase 1](../../phase-1-production/)**.
