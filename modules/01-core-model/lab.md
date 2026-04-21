# Lab 1: Launch nginx manually (and break it on purpose)

**Time:** 30–45 min
**Cost:** < $0.05 (clean up at the end)
**You'll need:** AWS CLI configured, a default VPC (or know your VPC + subnet IDs)

---

## 🎯 Goals

1. Touch every primitive: cluster, task def, task (not a service yet)
2. See `CannotPullContainerError` — the single most common ECS failure
3. Inspect the ENI that gets attached to an `awsvpc` task
4. Read the CloudWatch logs from a running task

---

## Step 1 — Pick a region and set vars

```bash
export AWS_REGION=us-east-1
export CLUSTER=ecs-mastery-lab
```

## Step 2 — Create a cluster

```bash
aws ecs create-cluster --cluster-name $CLUSTER
```

> **Reflection:** What did this actually *do*? Did it provision any compute?
>
> <details><summary>Answer</summary>Nothing compute-wise. A cluster is a logical namespace. It costs $0 until you run tasks.</details>

## Step 3 — Create the execution role (the right way)

```bash
cat > trust.json <<'EOF'
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": { "Service": "ecs-tasks.amazonaws.com" },
    "Action": "sts:AssumeRole"
  }]
}
EOF

aws iam create-role \
  --role-name ecsLabExecutionRole \
  --assume-role-policy-document file://trust.json

aws iam attach-role-policy \
  --role-name ecsLabExecutionRole \
  --policy-arn arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy
```

> **Reflection:** The trust policy says `ecs-tasks.amazonaws.com` can assume this role. What happens if you change it to `ec2.amazonaws.com`?
>
> <details><summary>Answer</summary>Task launch fails. The ECS agent (or Fargate's equivalent) can't assume the role, so it can't pull the image or write logs.</details>

## Step 4 — Create a CloudWatch log group

```bash
aws logs create-log-group --log-group-name /ecs/lab-nginx
```

## Step 5 — Register a task definition

```bash
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

cat > taskdef.json <<EOF
{
  "family": "lab-nginx",
  "networkMode": "awsvpc",
  "requiresCompatibilities": ["FARGATE"],
  "cpu": "256",
  "memory": "512",
  "executionRoleArn": "arn:aws:iam::${ACCOUNT_ID}:role/ecsLabExecutionRole",
  "containerDefinitions": [{
    "name": "nginx",
    "image": "nginx:alpine",
    "essential": true,
    "portMappings": [{"containerPort": 80, "protocol": "tcp"}],
    "logConfiguration": {
      "logDriver": "awslogs",
      "options": {
        "awslogs-group": "/ecs/lab-nginx",
        "awslogs-region": "${AWS_REGION}",
        "awslogs-stream-prefix": "ecs"
      }
    }
  }]
}
EOF

aws ecs register-task-definition --cli-input-json file://taskdef.json
```

> **Reflection:** Note there's no `taskRoleArn`. Why is that OK for nginx?
>
> <details><summary>Answer</summary>The task role is for the *application's* AWS API calls. Nginx doesn't call AWS APIs, so it doesn't need one. The execution role is still required for image pull + log writing.</details>

## Step 6 — Get a subnet and security group

```bash
# Grab default VPC's first public subnet
SUBNET=$(aws ec2 describe-subnets \
  --filters "Name=default-for-az,Values=true" \
  --query "Subnets[0].SubnetId" --output text)

# Create a security group that allows port 80
VPC=$(aws ec2 describe-vpcs --filters "Name=isDefault,Values=true" \
  --query "Vpcs[0].VpcId" --output text)

SG=$(aws ec2 create-security-group \
  --group-name ecs-lab-sg \
  --description "ECS lab SG" \
  --vpc-id $VPC \
  --query GroupId --output text)

aws ec2 authorize-security-group-ingress \
  --group-id $SG --protocol tcp --port 80 --cidr 0.0.0.0/0
```

## Step 7 — 🔥 Break it first: run without a subnet

```bash
aws ecs run-task \
  --cluster $CLUSTER \
  --launch-type FARGATE \
  --task-definition lab-nginx
```

> **What happens?** You get an `InvalidParameterException` about missing `networkConfiguration`.
> **Why?** `awsvpc` mode requires network configuration at run time — it's how the ENI gets placed.

## Step 8 — Run it correctly

```bash
TASK_ARN=$(aws ecs run-task \
  --cluster $CLUSTER \
  --launch-type FARGATE \
  --task-definition lab-nginx \
  --network-configuration "awsvpcConfiguration={subnets=[$SUBNET],securityGroups=[$SG],assignPublicIp=ENABLED}" \
  --query "tasks[0].taskArn" --output text)

echo "Task: $TASK_ARN"
```

Watch it progress:

```bash
watch -n 3 "aws ecs describe-tasks --cluster $CLUSTER --tasks $TASK_ARN \
  --query 'tasks[0].[lastStatus,healthStatus,stoppedReason]' --output table"
```

> **Reflection:** Trace the lifecycle states as they appear. Where does it spend the most time?

## Step 9 — Find the ENI

```bash
aws ecs describe-tasks --cluster $CLUSTER --tasks $TASK_ARN \
  --query "tasks[0].attachments[0].details" --output table
```

You'll see `networkInterfaceId` and a `privateIPv4Address`. **Your task has its own ENI in your VPC.** That's `awsvpc` mode.

```bash
# Get the public IP via the ENI
ENI_ID=$(aws ecs describe-tasks --cluster $CLUSTER --tasks $TASK_ARN \
  --query "tasks[0].attachments[0].details[?name=='networkInterfaceId'].value" --output text)

PUBLIC_IP=$(aws ec2 describe-network-interfaces --network-interface-ids $ENI_ID \
  --query "NetworkInterfaces[0].Association.PublicIp" --output text)

curl http://$PUBLIC_IP
# → Welcome to nginx!
```

## Step 10 — 🔥 Now break the execution role

Detach the policy and launch another task:

```bash
aws iam detach-role-policy \
  --role-name ecsLabExecutionRole \
  --policy-arn arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy

aws ecs run-task \
  --cluster $CLUSTER \
  --launch-type FARGATE \
  --task-definition lab-nginx \
  --network-configuration "awsvpcConfiguration={subnets=[$SUBNET],securityGroups=[$SG],assignPublicIp=ENABLED}"
```

Watch it fail:

```bash
aws ecs describe-tasks --cluster $CLUSTER --tasks <new task arn> \
  --query "tasks[0].[lastStatus,stoppedReason]"
```

You'll see:
```
STOPPED   CannotPullContainerError: ... pull access denied ... or execution role doesn't have permission
```

**This is the #1 ECS error.** When you see it in production, 95% of the time the cause is the execution role missing `ecr:*` read perms or `logs:CreateLogStream`.

Reattach:

```bash
aws iam attach-role-policy \
  --role-name ecsLabExecutionRole \
  --policy-arn arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy
```

## Step 11 — Read the logs

```bash
aws logs tail /ecs/lab-nginx --follow
```

## Step 12 — Clean up (don't skip)

```bash
aws ecs stop-task --cluster $CLUSTER --task $TASK_ARN
aws ecs delete-cluster --cluster $CLUSTER
aws ec2 delete-security-group --group-id $SG
aws iam detach-role-policy --role-name ecsLabExecutionRole \
  --policy-arn arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy
aws iam delete-role --role-name ecsLabExecutionRole
aws logs delete-log-group --log-group-name /ecs/lab-nginx
```

---

## 📝 Post-lab reflection

Write in your notes file:

1. What's the difference between what `create-cluster` did and what `run-task` did, in terms of AWS resources?
2. Why does the execution role need ECR read permissions but the task role doesn't?
3. In `awsvpc` mode, what's the upper bound on how many tasks you can run per EC2 instance? Why? *(Hint: ENI limits.)*
4. If I wanted this same task behind an ALB with a stable endpoint, what would I change?

→ Next module: **[02: Fargate vs EC2](../02-launch-types/)**
