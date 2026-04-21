# Lab 5 — Terraform Assets

This directory contains the IaC for Lab 5. Read [`main.tf`](./main.tf) before applying — the comments are part of the lesson.

## Usage

```bash
terraform init
terraform apply          # ~3 minutes to stand up
terraform output         # get the ALB DNS + load test command
```

## What gets created

- VPC with 2 public subnets (for lab simplicity — real prod uses private + NAT/endpoints)
- ALB + target group (type `ip` for awsvpc)
- ECS cluster with Container Insights enabled
- Task definition running a tiny Python/Flask CPU-burn app
- Service with 2 tasks, circuit breaker enabled, lifecycle-ignoring desired_count
- **Scalable target registered** (this is the thing people forget)
- Two scaling policies: CPU 50% target, requests-per-target 100 target

## Cost

~$0.50–$1.00 for a 2-hour lab if you destroy after. Leave it running and you'll pay ~$15/day.

## Teardown

```bash
terraform destroy
```

If destroy fails on the log group: the ECS service is still draining. Wait 2 min, retry.

## What to change for "production"

This is a learning stack, not a production stack. To productionize:

1. Private subnets + NAT gateway (or VPC endpoints)
2. HTTPS listener with ACM cert, HTTP → HTTPS redirect
3. WAF on the ALB
4. ECR repo for your own image, not public docker image
5. Real task role with scoped permissions (this one's empty)
6. Tags everywhere
7. Alarms wired to SNS/PagerDuty

The [Project A](../../../projects/A-microservices/) stack does all of these.
