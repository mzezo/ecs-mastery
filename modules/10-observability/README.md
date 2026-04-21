# Module 10: Observability

**Time:** 4 hours
**Output:** A service you can debug without logging into a box.

---

## 🧠 The three pillars (plus one)

1. **Metrics** — numbers over time (CPU, req/s, latency)
2. **Logs** — events with context
3. **Traces** — request flow across services
4. **Events** — state transitions (deploy start, task stopped, alarm fired)

ECS gives you #4 natively. You build 1–3.

---

## 📊 Container Insights (metrics)

Enable at the cluster level:

```bash
aws ecs update-cluster-settings --cluster $C \
  --settings name=containerInsights,value=enabled
```

Gives you per-task and per-service CPU/memory/network at 1-minute granularity. Bills ~$0.30/task/month for standard, $0.60 for enhanced. Worth it.

**Enhanced Container Insights** (newer) adds per-container granularity and pre-built dashboards. Turn it on for prod.

---

## 📝 Logging — the right way

### Log driver: `awslogs` (default)
Simplest. Each container writes to a CloudWatch log group.

**Always set:**
```json
"logConfiguration": {
  "logDriver": "awslogs",
  "options": {
    "awslogs-group": "/ecs/myservice",
    "awslogs-region": "us-east-1",
    "awslogs-stream-prefix": "ecs",
    "awslogs-create-group": "true",
    "mode": "non-blocking",           // ← don't block your app on log I/O
    "max-buffer-size": "25m"
  }
}
```

**`mode: non-blocking`** is the hidden gem. Without it, a CloudWatch blip backs up into your app's stdout and can stall request handling.

### Log driver: `awsfirelens` (FireLens)
For routing logs to alternate destinations (Datadog, Splunk, Elasticsearch, S3). Runs Fluent Bit/Fluentd as a sidecar.

Pattern: sidecar container in the task with `firelensConfiguration`, app containers use `awsfirelens` driver pointing at it.

### Structured logs
Emit JSON. Always. Text logs are unsearchable past ~1000 events.

```json
{"ts":"2025-04-20T10:00:00Z","level":"info","service":"webapp","trace_id":"abc","user_id":"42","msg":"Order placed","order_id":"o-123","amount_cents":4200}
```

### Retention
Set it on every log group. Default is "never" = infinite cost.

```bash
aws logs put-retention-policy --log-group-name /ecs/myservice --retention-in-days 30
```

Common tiers: 7d (dev), 30d (staging), 90–365d (prod, depending on compliance).

---

## 🔍 CloudWatch Logs Insights queries

Your daily driver:

```
fields @timestamp, @message
| filter level = "error"
| sort @timestamp desc
| limit 100
```

```
filter ispresent(duration_ms) and duration_ms > 1000
| stats avg(duration_ms), max(duration_ms), count() by endpoint
```

Save the useful ones as saved queries in the console. Share with your team.

---

## 🕸️ Tracing — OpenTelemetry + X-Ray

Deploy the **AWS Distro for OpenTelemetry (ADOT) collector** as a sidecar:

```json
{
  "name": "otel-collector",
  "image": "amazon/aws-otel-collector:latest",
  "essential": true,
  "command": ["--config=/etc/ecs/ecs-cloudwatch-xray.yaml"]
}
```

Your app sends OTLP to `localhost:4317` (gRPC) or `:4318` (HTTP). Collector fans out to X-Ray and CloudWatch metrics.

**Why this matters:** In a microservices system, you can't debug latency without traces. CPU metrics tell you something is slow; traces tell you *what* is slow.

---

## 🎛️ The service dashboard (every prod service needs one)

CloudWatch dashboard with:

1. **Traffic** — RequestCount, RequestCountPerTarget
2. **Latency** — TargetResponseTime p50/p90/p99
3. **Errors** — HTTPCode_Target_5XX_Count, HTTPCode_Target_4XX_Count
4. **Saturation** — CPUUtilization, MemoryUtilization
5. **Task health** — RunningCount, DesiredCount, PendingCount
6. **Scaling events** — overlaid on the traffic/latency graphs
7. **Deploy markers** — use CloudWatch annotations from CI/CD

The USE method (Utilization, Saturation, Errors) + RED method (Rate, Errors, Duration) together cover this.

---

## 🚨 Alarms that actually page

**Tier 1 (page someone):**
- `RunningCount < DesiredCount * 0.5` for 5 min
- `UnHealthyHostCount > 0` on target group for 3 min
- `TargetResponseTime p99 > SLO` for 5 min
- `HTTPCode_Target_5XX_Count / RequestCount > 1%` for 5 min

**Tier 2 (ticket, investigate tomorrow):**
- `CPUUtilization > 85%` for 15 min
- Scaling activity count > threshold/hour (oscillation indicator)
- Task stop rate above baseline
- `TerminationNotice` stops (Spot) above threshold

**Never page on (but track):**
- Individual task stops (normal during scaling + deploys)
- 4XX rates (usually client problem, not yours)

---

## 🎯 SLI/SLO design for ECS services

**Good SLIs for HTTP services:**
- Availability: `2xx + 3xx + 4xx / total` (exclude 5xx, not 4xx — 4xx is usually client error)
- Latency: `% requests under threshold`, e.g., `p99 < 500ms`

Implement as CloudWatch metric math over ALB metrics. Alarm when SLO burn rate is too fast.

**Error budget burn rate alarms:**
- Fast burn: 2% of 30-day budget burned in 1 hour → page
- Slow burn: 5% burned in 6 hours → ticket

Google's SRE workbook has the math. Don't reinvent.

---

## 🧪 Lab

1. Enable Container Insights on your cluster
2. Add ADOT collector sidecar to the Module 5 service
3. Instrument the app with OpenTelemetry SDK, emit traces
4. Build a CloudWatch dashboard covering USE/RED
5. Write 3 Logs Insights queries you'd actually use in an incident
6. Implement 2 tier-1 alarms

→ Next: **[Module 11: CI/CD](../11-cicd/)**
