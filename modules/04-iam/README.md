# Module 4: IAM for ECS

**Time:** 2 hours
**Output:** You never again confuse task role and execution role.

---

## 🧠 The two-role model

| Role | Principal | Used for | You write it for |
|---|---|---|---|
| **Execution role** | The ECS agent / Fargate | Pulling image, writing logs, fetching secrets | Every task definition |
| **Task role** | Your application code | AWS API calls from inside the container | Each app that talks to AWS |

**Memory device:** Execution happens **before** your code runs. Task happens **during** your code running.

---

## ✅ Canonical execution role

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "ecr:GetAuthorizationToken",
        "ecr:BatchCheckLayerAvailability",
        "ecr:GetDownloadUrlForLayer",
        "ecr:BatchGetImage"
      ],
      "Resource": "*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "logs:CreateLogStream",
        "logs:PutLogEvents"
      ],
      "Resource": "arn:aws:logs:*:*:log-group:/ecs/*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "secretsmanager:GetSecretValue",
        "ssm:GetParameters",
        "kms:Decrypt"
      ],
      "Resource": [
        "arn:aws:secretsmanager:*:*:secret:prod/*",
        "arn:aws:ssm:*:*:parameter/prod/*"
      ]
    }
  ]
}
```

In most cases the AWS-managed `AmazonECSTaskExecutionRolePolicy` is enough. Add secrets perms explicitly.

---

## 🎯 Task role design principles

1. **One role per service.** Never share across services.
2. **Least privilege, resource-scoped.** `s3:GetObject` on `arn:aws:s3:::my-bucket/*`, not `*`.
3. **No human-assumable trust.** Trust policy is `ecs-tasks.amazonaws.com` and nothing else.
4. **Conditions where possible.** `aws:SourceArn`, `aws:SourceAccount` to prevent confused deputy.
5. **Use IAM Access Analyzer** to catch accidents.

### Trust policy template

```json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": { "Service": "ecs-tasks.amazonaws.com" },
    "Action": "sts:AssumeRole",
    "Condition": {
      "StringEquals": { "aws:SourceAccount": "123456789012" }
    }
  }]
}
```

---

## 🪪 How the task gets its credentials

Task role creds are served by the ECS credential provider at `169.254.170.2` (or the SDK knows to find it via `AWS_CONTAINER_CREDENTIALS_RELATIVE_URI`). You don't do anything in your code — the SDK picks it up automatically.

**If you see credential errors inside your container:**
1. Is `taskRoleArn` set on the task def?
2. Does your container block the metadata endpoint? (some hardening guides do this)
3. Is your SDK up to date?

---

## 🔐 Secrets patterns

**Inject via task definition (recommended):**

```json
"secrets": [
  { "name": "DB_PASSWORD",
    "valueFrom": "arn:aws:secretsmanager:us-east-1:123:secret:prod/db-AbCdEf" }
]
```

- Read once at task start
- Execution role needs `secretsmanager:GetSecretValue` + `kms:Decrypt`
- Shows up as env var to the container — no app code changes

**Fetch at runtime (when secrets rotate and you need the new value without restart):**
- App calls Secrets Manager via task role
- Task role needs `secretsmanager:GetSecretValue`
- Beware API throttling (see Pitfalls doc)

---

## 🚨 IAM anti-patterns you'll see in the wild

- **Task role = execution role (same role, both slots).** Works, but blows up the blast radius. Don't.
- **`arn:aws:iam::aws:policy/AdministratorAccess` on a task.** Seen in real codebases. No.
- **Trust policy allows EC2 or Lambda.** Wrong principal — the task can't assume it.
- **Hardcoded IAM user keys in env vars.** You have IAM roles for a reason. Use them.

---

## 🧪 Lab

1. Deploy a task with task role granting `s3:ListAllMyBuckets` on `*`
2. Verify from inside the container (`aws s3 ls`)
3. Remove the perm, redeploy, observe AccessDenied
4. Add `aws:SourceAccount` condition, verify still works from the right account

→ Next: **[Module 5: First Auto Scaling](../05-first-autoscaling/)**
