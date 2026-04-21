# Module 18: Governance & Platform

**Time:** 6 hours
**Output:** You can design an ECS platform serving many teams safely.

---

## 🧠 The platform engineering lens

Single-team ECS is a config problem. 50-team ECS is a **platform** problem:

- How do teams self-serve without needing platform eyes on every request?
- How do you enforce standards (tagging, security) without becoming a bottleneck?
- How do you prevent one team's mistake from impacting another?
- How do you audit? Who broke what? Who owns what?

---

## 🏢 Multi-account architecture

**Control Tower + Organizations:**
- Root OU with shared services
- OUs per environment: `prod`, `staging`, `dev`, `sandbox`
- OUs per line of business: `payments`, `platform`, `data`
- Shared accounts: networking (TGW), security (audit/logs), tools (ECR, pipelines)

Each team's workload lives in its own account. Blast radius = account. One team's wrecked IAM doesn't touch another's.

**Shared infrastructure:**
- **Transit Gateway** — connects VPCs across accounts
- **ECR in a central account** — pushed once, pulled from anywhere (with cross-account repo policies)
- **CloudTrail aggregation** — central audit logs
- **Central SSO** — via IAM Identity Center

---

## 🛡️ Service Control Policies (SCPs) for ECS

SCPs = guardrails you can't remove even with admin in the account. Examples:

**Prevent privileged containers:**
```json
{
  "Effect": "Deny",
  "Action": "ecs:RegisterTaskDefinition",
  "Resource": "*",
  "Condition": {
    "StringEquals": { "ecs:privileged": "true" }
  }
}
```

**Require VPC awsvpc mode:**
```json
{
  "Effect": "Deny",
  "Action": "ecs:RegisterTaskDefinition",
  "Resource": "*",
  "Condition": {
    "StringNotEquals": { "ecs:network-mode": "awsvpc" }
  }
}
```

**Prevent deletion of production task definitions:**
```json
{
  "Effect": "Deny",
  "Action": ["ecs:DeregisterTaskDefinition", "ecs:DeleteTaskDefinitions"],
  "Resource": "arn:aws:ecs:*:*:task-definition/prod-*"
}
```

---

## 🧩 IaC module strategy

**Don't** ship raw Terraform/CloudFormation to teams. They'll diverge, mistakes compound.

**Do** ship opinionated modules:

```hcl
module "ecs_service" {
  source = "git::https://github.com/org/terraform-aws-ecs-service?ref=v2.3.1"

  name          = "users-api"
  image         = "..."
  vpc_id        = var.vpc_id
  subnets       = var.private_subnets

  min_tasks     = 2
  max_tasks     = 20
  scaling_metric = "RequestCountPerTarget"
  scaling_target = 100

  environment   = "prod"
}
```

Module sets all defaults right: security group rules, log retention, circuit breaker, alarms, tags, etc. Teams only touch variables.

Versioned modules + changelog + migration guides.

---

## 🏷️ Mandatory tagging

Enforce via SCP + Config rule:

- `Environment` (prod/staging/dev)
- `Owner` (team/squad)
- `Service` (logical service name)
- `CostCenter` (for chargeback)
- `Runbook` (URL)
- `DataClassification` (public/internal/confidential/restricted)

Untagged resources = auto-alerted → auto-cleaned in dev accounts.

---

## 📊 Platform observability

Central dashboards answering:
- Which teams have failing deploys this week?
- Which services are exceeding cost targets?
- Which services lack runbooks / alarms / proper tagging?
- Where are the Spot interruption hotspots?
- Who's over-provisioned vs right-sized?

Build in a single pane (QuickSight dashboard fed from Cost Explorer + Container Insights + Config).

---

## 🔧 Self-service patterns

**Service catalog:**
- AWS Service Catalog products for "standard ECS service"
- Team fills a form, gets a deployable stack
- Guardrails baked in

**Internal developer portal (Backstage, etc.):**
- Service registry
- Deploy buttons
- Runbook templates
- Cost dashboards per service

**GitOps:**
- Every service defined in git
- PR-based deploys
- Review/approval workflow
- Automatic rollback hooks

---

## 🧪 Lab / capstone exercise

Design (don't implement) a platform for 20 teams:

1. Diagram the account structure
2. Write 3 SCPs that cover common ECS mistakes
3. Specify a Terraform module for "standard ECS service" with defaults you'd enforce
4. List the 10 dashboards/alarms the platform team would own
5. Write the ADR for "why we chose ECS (not EKS) as our standard orchestrator"

→ **End of curriculum.** Check the [rubric](../../reference/rubric.md). Start mentoring others.
