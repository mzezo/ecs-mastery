# Module 1: ECS Core Mental Model

**Time:** 2 hours
**Prerequisite:** Docker basics
**Output:** A correct mental model + one manually-launched task

---

## 🧠 The mental model, in one paragraph

ECS is an **orchestrator**: you declare what you want running, and it makes it so. You describe a container (or group of them) in a **task definition** — a versioned, immutable JSON blueprint. You give that blueprint to a **service**, which tells the **scheduler** how many copies (**tasks**) should be running and where. The scheduler places tasks on **capacity** (Fargate's managed infra, or EC2 instances in your cluster). Each running task gets an **ENI** (in the default `awsvpc` network mode), an IAM identity (**task role**), and a way to pull its image (**execution role**). The **service** keeps the desired count true — replacing failed tasks, integrating with load balancers, and driving rolling/blue-green deployments. **Auto scaling** sits on top of the service and adjusts desired count in response to metrics.

Read that three times. Every single ECS question decomposes into pieces of that paragraph.

---

## 🏗️ The objects, precisely

### Cluster
A logical grouping. Not a thing that runs — a namespace for services and tasks. A cluster can mix Fargate, EC2, and ECS Anywhere capacity.

**Gotcha:** A cluster is free. You can have many. Separate environments (dev/stage/prod) with separate clusters — always.

### Task Definition
An **immutable, versioned** JSON document describing one or more containers that run together as a unit. Versions are called **revisions** (`my-task:7`).

Key fields you will configure constantly:
- `family` — logical name (revisions increment under this)
- `containerDefinitions[]` — image, cpu, memory, portMappings, env, secrets, logConfiguration
- `cpu` / `memory` — task-level (Fargate requires this; EC2 can set per-container)
- `networkMode` — almost always `awsvpc` (the others are legacy or special cases)
- `taskRoleArn` — the identity your **application code** uses
- `executionRoleArn` — the identity ECS uses to **pull the image and write logs**
- `requiresCompatibilities` — `["FARGATE"]` or `["EC2"]` or both

### Task
A **running instance** of a task definition. Tasks have a lifecycle:

```
PROVISIONING → PENDING → ACTIVATING → RUNNING → DEACTIVATING → STOPPING → DEPROVISIONING → STOPPED
```

When a task gets stuck, **which state** it's stuck in tells you where to look. Memorize this lifecycle.

### Service
The **controller** that keeps N tasks running from a given task definition, integrates with a load balancer, and handles deployments. Services are what auto-scaling acts on.

Services have:
- **Desired count** — what you want running
- **Running count** — what's actually up
- **Deployment configuration** — rolling update knobs, circuit breaker, deployment controller type
- **Placement strategy / constraints** — only for EC2 launch type

### Container Instance (EC2 launch type only)
An EC2 VM registered into your ECS cluster via the **ECS agent**. Fargate users: you don't see these; AWS manages them.

---

## 🧭 The request path (draw this on a whiteboard)

```
                 ┌──────────────────────────┐
 You (or IaC) →  │  CreateService / Update  │ → ECS Control Plane
                 └──────────────────────────┘
                              │
                              ▼
                      ┌───────────────┐
                      │   Scheduler   │ — decides where to place tasks
                      └───────────────┘
                              │
             ┌────────────────┴───────────────┐
             ▼                                ▼
      ┌──────────────┐               ┌────────────────┐
      │   Fargate    │               │ EC2 via agent  │
      │ (AWS-managed)│               │   (you manage) │
      └──────────────┘               └────────────────┘
             │                                │
             ▼                                ▼
        [Task runs] ← ENI, IAM role, log driver → CloudWatch
```

When a scaling policy fires, it changes the service's **desired count**. The scheduler reacts. The ALB target group gets new targets registered and waits for them to be healthy before sending traffic. Draining the old ones respects the deregistration delay.

---

## 🤔 Reflection prompts (write answers in your notes)

Before the lab, try to answer these from your current knowledge. Come back to them after.

1. If I update a task definition, what happens to tasks running the old revision? What makes them get replaced?
2. What's the difference between a service stopping a task (rolling deploy) vs a task crashing? What does each look like in the service events?
3. Why does `awsvpc` mode mean each task has its own ENI? What problem does this solve vs `bridge` mode?
4. If I have 10 Fargate tasks and 5 of them fail their ALB health check, what does the service do? What does the ALB do? What does the user see?

*(If you can't answer any of these cleanly, the lab will help.)*

---

## 🧪 Lab: Launch nginx manually (and get it wrong on purpose)

👉 **[Go to Lab 1](./lab.md)**

The lab walks you through:
1. Creating a cluster (empty, Fargate-ready)
2. Registering a task definition for `nginx:alpine`
3. Running a **standalone task** (not a service yet — we want to see the primitive)
4. Deliberately breaking the execution role to observe the `CannotPullContainerError`
5. Fixing it
6. Inspecting the ENI, the task IAM identity, and the CloudWatch logs

---

## 📚 Canonical reading

- [Amazon ECS — What is Amazon ECS?](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/Welcome.html)
- [Task definition parameters](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/task_definition_parameters.html) — skim, then bookmark
- [Task lifecycle](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/task-lifecycle.html)

## ✅ Exit criteria

- [ ] You launched and stopped a task without using a service
- [ ] You can list at least three task definition fields from memory
- [ ] You recited the task lifecycle states in order
- [ ] You caused and recognized a `CannotPullContainerError`
- [ ] You wrote answers to all four reflection prompts

→ Next: **[Module 2: Fargate vs EC2](../02-launch-types/)**
