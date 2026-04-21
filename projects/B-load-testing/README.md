# Project B — Load-Tested Auto-Scaling Platform

**Phase:** 1
**Prereq:** Project A deployed
**Duration:** 1 week
**Goal:** Tune scaling to meet a measurable SLO under realistic load.

---

## The brief

You have Project A running. Define SLOs, load-test it, tune scaling until you hit them. Document what you did and why.

## Target SLOs

Pick values you'll commit to (these are reasonable starting points):

- **Availability:** 99.9% monthly (less than ~43 min downtime/month)
- **Latency:** p99 `< 500ms` for `orders-svc` POST endpoint
- **Error rate:** < 0.1% of 5xx responses over 5-min windows

## Load profile

Use [k6](https://k6.io/) or `hey`. Implement three scenarios:

1. **Baseline steady:** 100 RPS sustained for 30 min
2. **Ramp:** 50 → 500 RPS over 10 min, hold 10 min, ramp down
3. **Spike:** 100 RPS baseline, 10x spike to 1000 RPS for 2 min, back down

## Experiment matrix

Run each scenario with at least these scaling configurations:

| Config | Expectation |
|---|---|
| Target Tracking on CPU 50% | Baseline, lagging, works for steady |
| Target Tracking on ALBRequestCountPerTarget 100 | Better for ramps |
| Step Scaling with aggressive steps | Best for spike |
| Scheduled pre-scale before spike | Best case — no miss |

For each, record:
- Max p99 latency observed
- Total 5xx count
- Tasks-started count
- Cost (approximate: task-minutes * vCPU cost)
- SLO met? yes/no

## Tuning exercises

1. **Oscillation hunt:** find a load pattern that makes Target Tracking oscillate. Document the signal and the fix.
2. **Cold start mitigation:** intentionally add a 60s sleep to app startup; retune scaling.
3. **Metric swap:** implement an EMF-based `InFlightRequests/Task` custom metric; retune.

## Deliverables

1. `loadtest/` directory with k6 scripts
2. `results.md` with a table of all runs + screenshots of scaling activity
3. `tuning-notes.md` — your reasoning for each tweak
4. Final scaling config that meets all three SLOs under all three scenarios
5. A `blame-the-tool` paragraph: what did Target Tracking do that surprised you? What would you change about the AWS product?

## Evaluation

Expert signal: you hit the SLO *with cost justification.* Anyone can over-provision to hit an SLO. The expert move is hitting it while keeping avg utilization above some floor (say 40%) so you're not paying for idle capacity.
