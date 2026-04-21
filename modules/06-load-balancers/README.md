# Module 6: Load Balancer Integration

**Time:** 3 hours
**Output:** You can configure ALB + ECS for any workload pattern and tune draining/health checks for SLO.

---

## 🧠 How ECS and ALB hand off

1. ECS service has a `loadBalancers` config pointing at a target group
2. Task starts → ECS registers its ENI IP as a target
3. ALB waits for healthy target status (per health check) before sending traffic
4. On deploy/stop: ALB deregisters the target, respects `deregistration_delay` (draining)

This dance has ~6 tunable knobs and each one breaks a different way.

---

## 🎛️ The knobs that matter

### Target group `target_type`
For `awsvpc` mode: **`ip`**, not `instance`. This is almost always the right answer. (`instance` is only for legacy bridge-mode EC2.)

### Health check config
```
path                 = "/health"  # shallow, fast, no DB calls
interval             = 15s        # balance freshness vs ALB load
timeout              = 5s
healthy_threshold    = 2
unhealthy_threshold  = 3
matcher              = "200"
```

- **Shallow health checks.** Don't query the DB. `/health` returns 200 if the process is alive. Use `/ready` separately for deep checks you trigger less often.
- **unhealthy_threshold = 3** prevents flapping on transient blips.
- **interval = 15s** is a good default. Lower for fast recovery, higher to reduce load.

### `healthCheckGracePeriodSeconds` (on the ECS service)
Startup grace before ALB failures count. Crucial for slow-starting apps:
- Simple Go/Node: 30s
- Python/Django: 60s
- JVM/Spring Boot: 120–180s
- Large containers w/ lots of init: 300s+

**If this is too low, new tasks get killed before they're ready → deploy rollback storm.**

### `deregistration_delay` (on the target group)
How long ALB waits before fully removing a draining target. Default 300s.

- **Stateless fast requests:** 30s is plenty
- **Long-running requests:** size to your P99 response time + buffer
- **Websockets / long polling:** 300s+ or handle client reconnect gracefully

### `stopTimeout` (in task definition)
Container-level. How long ECS waits between SIGTERM and SIGKILL. Default 30s, max 120s (Fargate).

**Coordinate these three:** `deregistration_delay ≥ stopTimeout`. Otherwise the ALB drains for 5 min but the container got SIGKILL'd at 30s — you've killed in-flight requests.

### Listener rules
Path-based routing lets you run multiple services behind one ALB:

```
ALB → listener 443
     ├── /api/v1/users/*  → target group users-svc
     ├── /api/v1/orders/* → target group orders-svc
     └── *                → target group webapp
```

One ALB per environment, usually. Per-service ALBs are expensive.

### Slow start mode
Target group setting. When a new target becomes healthy, ALB ramps traffic up linearly over N seconds. Useful for warm-up-sensitive apps (JIT, cache fill).

---

## 🎯 The common configurations

### Stateless web service
```
health check path        = /health
grace period             = 60
deregistration delay     = 30
stopTimeout              = 30
slow start               = 0 (off)
```

### Slow-starting JVM API
```
health check path        = /actuator/health/liveness
grace period             = 180
deregistration delay     = 60
stopTimeout              = 60
slow start               = 30
```

### Websocket service
```
health check path        = /ws/health (or TCP if no HTTP health endpoint)
grace period             = 90
deregistration delay     = 600
stopTimeout              = 120
stickiness               = on (app-based cookie)
slow start               = 0
```

---

## 🧯 The deploy-time interaction with ALB

During a rolling deploy with `maximumPercent=200, minimumHealthyPercent=100`:

1. Old tasks (N) still running, registered in TG
2. New tasks (N) launched → ENIs register in TG → wait for healthy
3. Both serving traffic (2N total capacity briefly)
4. Old tasks drained → deregistered → `deregistration_delay` → stopped
5. Back to N tasks

**Capacity requirements:** need 2N IPs in subnets during deploy. This is where `/27` subnets fail.

**If new tasks fail healthcheck:** deployment stalls. With **circuit breaker enabled**, it rolls back to the prior task def automatically.

---

## 🔧 NLB vs ALB for ECS

Use **ALB** unless you specifically need:
- Ultra-low latency (NLB is layer 4, no HTTP parsing)
- TCP/UDP protocols other than HTTP(S)
- Static IPs (NLB has these; ALB doesn't without Global Accelerator)
- Extreme throughput (NLB handles millions of RPS)

Everything else — ALB. Path routing, listener rules, WAF, target health are all reasons.

---

## 🧪 Lab

1. Deploy the service from Module 5 behind an ALB
2. Set grace period to 5s (deliberately too short) and observe deploy failures
3. Add a `/burn-cpu?ms=5000` endpoint; start a long request; then deploy. See what happens to the in-flight request with `stopTimeout=10` vs `stopTimeout=60`
4. Enable deployment circuit breaker; push a broken image; observe auto-rollback

→ Next: **[Module 7: Capacity Providers](../07-capacity-providers/)**
