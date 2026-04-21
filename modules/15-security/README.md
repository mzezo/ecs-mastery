# Module 15: Security Automation

**Time:** 5 hours
**Output:** You can design an ECS workload that passes a security audit cold.

---

## 🛡️ The defense-in-depth model

Layer your controls:

1. **Image** — scanned, signed, minimal base
2. **Runtime** — read-only root FS, non-root user, no privileged mode
3. **Identity** — least-privilege task roles, OIDC where possible
4. **Network** — per-task SGs, egress controls, VPC endpoints
5. **Secrets** — Secrets Manager/SSM, not env vars, rotate
6. **Audit** — CloudTrail, Flow Logs, Config rules

---

## 🏗️ Image hardening

- **Minimal base:** `distroless`, `alpine`, `ubi-minimal` — drop from 300MB to 30MB, fewer CVEs
- **Non-root user:** `USER 1001` in Dockerfile; task def `user: "1001"`
- **Multi-stage builds:** compile in fat image, copy artifact to thin runtime image
- **Pin versions:** `FROM alpine:3.19.1` not `FROM alpine`
- **No package managers in runtime:** remove `apt`, `apk`, etc. Reduces exploit surface.
- **Signed images:** ECR image signing + verification at deploy time (sigstore/cosign)

---

## 🔐 Runtime hardening (task def settings)

```json
{
  "readonlyRootFilesystem": true,
  "privileged": false,
  "user": "1001:1001",
  "linuxParameters": {
    "capabilities": {
      "drop": ["ALL"]
    },
    "initProcessEnabled": true
  }
}
```

If your app writes temp files, mount an `ephemeralStorage` volume at `/tmp` instead of allowing writable root.

---

## 🗝️ Secrets management

### Patterns

1. **Inject at start** (most common):
```json
"secrets": [
  { "name": "DB_PASSWORD", "valueFrom": "arn:aws:secretsmanager:...:secret:prod/db-AbCdEf" }
]
```
Execution role pulls it, sets as env var. App sees it normally.

2. **Fetch at runtime** (for rotating secrets without restart):
App calls Secrets Manager GetSecretValue periodically. Task role needs permissions. Handle caching + rotation detection.

3. **Parameter Store SecureString** (cheaper than Secrets Manager for config-like values):
```json
"secrets": [
  { "name": "API_KEY", "valueFrom": "arn:aws:ssm:...:parameter/prod/api-key" }
]
```

### Rotation
- Secrets Manager: native rotation for RDS, Redshift, DocumentDB
- For app secrets: rotation Lambda + versioned secret references
- Deploy rotation requires either app-level cache expiration or task restart

### Never
- Secrets in env vars directly in task def (stored in CloudTrail forever)
- Secrets in the Docker image
- Secrets in git (even "temporarily")

---

## 🕸️ Network isolation patterns

- **Per-service security group** (one per service, no shared "app-sg")
- **Egress filtering** — deny 0.0.0.0/0 by default; allow specific destinations
- **VPC endpoints** — keep AWS API traffic off the internet
- **Transit Gateway + route policy** — cross-VPC communication controlled centrally

---

## 🔍 Continuous security

### Tools

- **ECR Enhanced Scanning** — continuous CVE scan post-push
- **GuardDuty ECS runtime monitoring** — behavioral anomaly detection
- **Inspector** — host + image vulnerability assessment
- **AWS Config rules** — detect drift (privileged containers, missing task roles)
- **IAM Access Analyzer** — unused permissions flagged
- **Security Hub** — aggregates findings, PCI/HIPAA benchmarks

### Automation

- Config rule: `ecs-task-definition-no-privileged` → auto-remediation Lambda
- GuardDuty finding → EventBridge → SOAR pipeline / notification
- Scan findings in ECR → build pipeline failure

---

## 🧪 Lab

1. Harden a task def: read-only root, non-root user, drop all capabilities
2. Verify app still works (or fix what breaks)
3. Set up ECR enhanced scanning; deploy an intentionally-CVE'd image; see findings
4. Implement a Config rule that detects `privileged: true` and notifies SNS
5. Rotate a database password via Secrets Manager rotation Lambda; verify app picks it up

→ Next: **[Module 16: Cost](../16-cost/)**
