# Module 11: CI/CD for ECS

**Time:** 3 hours
**Output:** An automated pipeline from git push to deployed service, with safety rails.

---

## 🧠 The pipeline, conceptually

```
git push → build image → scan → push to ECR → register new task def → update service → verify → (rollback if needed)
```

Every stage has failure modes. Design for each.

---

## 🏷️ Image tagging: never use `:latest`

Your image tags should be **immutable** and **traceable**. Best options:

- **Git SHA:** `myapp:a1b2c3d` — traces back to exact commit
- **Git SHA + date:** `myapp:20250420-a1b2c3d` — human-readable ordering
- **Semver + build:** `myapp:1.4.2-build.891` — for versioned releases

Enable **ECR immutable tags** so the same tag can never be overwritten:

```bash
aws ecr put-image-tag-mutability --repository-name myapp --image-tag-mutability IMMUTABLE
```

---

## 🔍 Image scanning

Enable **ECR Enhanced Scanning** (Inspector-based, continuous):

```bash
aws ecr put-registry-scanning-configuration \
  --scan-type ENHANCED \
  --rules '[{"scanFrequency":"CONTINUOUS_SCAN","repositoryFilters":[{"filter":"*","filterType":"WILDCARD"}]}]'
```

Fail the pipeline on CRITICAL findings. Allow HIGH with ticket. Track MEDIUM/LOW for cleanup.

**Don't deploy CVE-ridden images to prod.** Ever. Blocking builds on CVEs is annoying until it saves you.

---

## 🚀 GitHub Actions pipeline (canonical)

```yaml
name: deploy
on:
  push:
    branches: [main]

permissions:
  id-token: write        # for OIDC
  contents: read

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Configure AWS credentials (OIDC)
        uses: aws-actions/configure-aws-credentials@v4
        with:
          role-to-assume: arn:aws:iam::123456789012:role/gh-actions-deploy
          aws-region: us-east-1

      - name: Login to ECR
        uses: aws-actions/amazon-ecr-login@v2
        id: ecr

      - name: Build, tag, push
        env:
          REGISTRY: ${{ steps.ecr.outputs.registry }}
          REPO: myapp
          TAG: ${{ github.sha }}
        run: |
          docker build -t $REGISTRY/$REPO:$TAG .
          docker push $REGISTRY/$REPO:$TAG

      - name: Wait for scan results
        run: |
          aws ecr wait image-scan-complete \
            --repository-name myapp \
            --image-id imageTag=${{ github.sha }}
          RESULTS=$(aws ecr describe-image-scan-findings \
            --repository-name myapp \
            --image-id imageTag=${{ github.sha }})
          CRITICAL=$(echo $RESULTS | jq -r '.imageScanFindings.findingSeverityCounts.CRITICAL // 0')
          if [ "$CRITICAL" -gt 0 ]; then
            echo "CRITICAL CVEs found; failing build"; exit 1
          fi

      - name: Render new task def
        id: render
        uses: aws-actions/amazon-ecs-render-task-definition@v1
        with:
          task-definition: task-definition.json
          container-name: app
          image: ${{ steps.ecr.outputs.registry }}/myapp:${{ github.sha }}

      - name: Deploy
        uses: aws-actions/amazon-ecs-deploy-task-definition@v2
        with:
          task-definition: ${{ steps.render.outputs.task-definition }}
          service: webapp
          cluster: production
          wait-for-service-stability: true
          wait-for-minutes: 10
```

### Key points

- **OIDC, not IAM user keys.** GitHub Actions → AWS via OIDC federation. No long-lived secrets.
- **`wait-for-service-stability`** blocks until rolling deploy completes. Pair with circuit breaker — if it fails, you know.
- **Scan gating** fails the build on CVEs before deploy.

---

## 🔐 The OIDC trust policy for GitHub

```json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": { "Federated": "arn:aws:iam::123:oidc-provider/token.actions.githubusercontent.com" },
    "Action": "sts:AssumeRoleWithWebIdentity",
    "Condition": {
      "StringEquals": { "token.actions.githubusercontent.com:aud": "sts.amazonaws.com" },
      "StringLike":   { "token.actions.githubusercontent.com:sub": "repo:myorg/myrepo:ref:refs/heads/main" }
    }
  }]
}
```

The `sub` condition scopes to a specific repo + branch. Critical — without it, any GitHub repo could assume this role.

---

## 🛡️ Safety rails

Add these before your pipeline goes near prod:

1. **Manual approval gate** between staging and prod deploys (GitHub Environments)
2. **Deploy windows** — no Friday afternoon deploys unless necessary
3. **Freeze flag** — a parameter in SSM that pipelines check; on-call can set it to block all deploys
4. **Smoke tests** after deploy — hit critical endpoints, fail pipeline if they fail
5. **Automatic rollback** on deploy failure (circuit breaker handles most of this)
6. **Deploy notifications** to Slack with diff, deployer, rollback command

---

## 🎭 CodePipeline alternative

GitHub Actions is the right answer for most teams. CodePipeline makes sense when:
- You're all-AWS and want no external dependencies
- Pipeline needs tight integration with CodeDeploy blue/green
- Compliance requires everything inside your AWS account

---

## 🧪 Lab

1. Set up GitHub OIDC → IAM role
2. Build the pipeline above in your repo
3. Add ECR scanning gate
4. Add a smoke-test job post-deploy
5. Deliberately push a broken image; observe circuit breaker rollback
6. Add Slack notification for deploy success/failure

→ **Phase 1 complete.** Move to **[Phase 2](../../phase-2-expert/)**.
