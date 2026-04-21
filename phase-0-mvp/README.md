# Phase 0 — MVP: Foundations & First Deploy

**Duration:** 3–4 weeks (≈ 8–12 hrs/week)
**Prerequisites:** AWS account, AWS CLI, Docker, basic networking
**Outcome:** A running ECS service on Fargate with working auto scaling, behind an ALB, with metrics you trust.

---

## Why this phase exists

You cannot reason about scaling until you have a correct mental model of what ECS actually schedules, where state lives, and who is responsible for what. Most production scaling bugs trace back to a fuzzy model of one of these things:

1. The difference between a **task definition** (template) and a **task** (instance)
2. What the **ECS agent** vs **scheduler** vs **service** actually do
3. Why **task role** and **execution role** both exist and aren't the same thing
4. What **awsvpc** mode changes about your networking

Spend the time here. Phase 1 gets a lot easier if you do.

---

## Modules

| # | Module | Time | Lab |
|---|---|---|---|
| 1 | [ECS Core Mental Model](../modules/01-core-model/) | 2h | Deploy nginx task manually |
| 2 | [Fargate vs EC2 Launch Types](../modules/02-launch-types/) | 2h | Same task on both, compare |
| 3 | [Networking Fundamentals](../modules/03-networking/) | 3h | awsvpc ENI inspection |
| 4 | [IAM for ECS](../modules/04-iam/) | 2h | Break it, then fix it |
| 5 | [First Auto Scaling Service](../modules/05-first-autoscaling/) | 4h | Target Tracking on CPU |

**Capstone:** Deploy a stateless web service on Fargate, behind an ALB, that auto-scales from 2 → 10 tasks on CPU > 60% and scales back down. Generate load with `ab` or `hey`. Screenshot the scaling activity.

---

## Learning ritual

For each module:

1. **Read** the concept notes (15–30 min)
2. **Do** the lab (30–90 min) — don't skip, don't copy-paste blindly
3. **Answer** the reflection prompts in your own words (in a notes file)
4. **Break** something deliberately — e.g., remove a permission, watch the failure mode, then fix it

The "break it deliberately" step is the one most people skip. It's also where expertise comes from.

---

## What "done" looks like for Phase 0

You can, without Googling:

- Draw the relationship between cluster → service → task → task definition → container
- Explain when you'd pick Fargate over EC2 and vice versa with at least 3 concrete criteria
- Write an IAM trust policy for a task role from memory (roughly)
- Set up Target Tracking scaling in the console AND via CLI AND via IaC
- Read a CloudWatch metric graph and predict what the scaler will do next

→ Once all five are true, move to [Phase 1](../phase-1-production/).

---

## Recommended resources

- **[Amazon ECS Developer Guide](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/Welcome.html)** — the canonical reference
- **[ECS Workshop](https://ecsworkshop.com/)** — official AWS hands-on
- **[Containers on AWS](https://containersonaws.com/)** — pattern catalog by AWS container SAs
- **[AWS Well-Architected: Container Lens](https://docs.aws.amazon.com/wellarchitected/latest/container-build-lens/container-build-lens.html)**
