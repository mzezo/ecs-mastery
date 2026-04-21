# Module 14: Service Mesh & Service Connect

**Time:** 4 hours
**Output:** You can pick the right service discovery/mesh approach and know where App Mesh fits (and doesn't).

---

## 🧠 The service discovery landscape

| Option | What it does | Complexity |
|---|---|---|
| **ALB** (per service) | Stable DNS + load balancing | Low |
| **Cloud Map** (namespace) | DNS-based service discovery | Medium |
| **Service Connect** | ECS-native mesh + Cloud Map + Envoy proxy | Medium |
| **App Mesh** | Full mesh with mTLS, retries, circuit breaking | High (deprecated Sept 2026) |
| **Istio/Linkerd** | External service mesh | Very high (usually EKS) |

**As of 2026:** App Mesh has been deprecated by AWS — don't start new projects on it. Service Connect is the successor for in-cluster use.

---

## ⚡ Service Connect (the current default)

Service Connect is ECS-native. You declare a service name; ECS runs an Envoy sidecar injected automatically; other services reach you by DNS name.

Key capabilities:
- **Automatic sidecar** — no task def plumbing
- **Traffic metrics per service** — request count, latency, errors via CloudWatch
- **Short-name DNS** — `http://users` from any service in the same namespace
- **Connection draining** for in-flight requests
- **No mTLS natively** — use IAM + SGs or bring your own TLS

Enable per-service:
```json
"serviceConnectConfiguration": {
  "enabled": true,
  "namespace": "prod",
  "services": [{
    "portName": "http",
    "discoveryName": "users",
    "clientAliases": [{ "port": 8080 }]
  }]
}
```

**Use it when:**
- You have > 3 services talking to each other
- You want per-service mesh metrics without app changes
- You don't need mTLS (or you handle it in app layer)

**Don't use it when:**
- You need mTLS (use App Mesh — but it's sunsetting — or external mesh)
- You need fine-grained retry/circuit-breaking policy (Service Connect is basic)
- Your traffic is all east-west through an ALB (Service Connect adds overhead you don't need)

---

## 🗺️ Cloud Map (the older, simpler option)

Creates DNS records per task in a private hosted zone. Services query DNS to find each other.

- `A` records (or `SRV`) per task
- Updates on task lifecycle events
- No sidecar, no proxy, no fancy features
- Use when Service Connect is overkill and ALB per service is wasteful

---

## 🌐 ALB vs Service Connect vs Cloud Map (decision tree)

```
Is the caller external (internet or cross-account)?
├─ Yes → ALB
└─ No (east-west)
   ├─ Small (< 5 services)? → ALB per service works fine
   ├─ Need per-call metrics + retries? → Service Connect
   └─ Want minimal overhead, basic DNS discovery? → Cloud Map
```

---

## 🔒 mTLS options without App Mesh

1. **Application-layer TLS** — mutual TLS in your HTTP client/server (works, more code)
2. **Envoy sidecar managed by you** — bring your own config, use with Service Connect bases
3. **External service mesh** (usually for EKS, overkill for ECS)
4. **Network-layer security** — SGs + VPC isolation often enough for internal traffic

For most ECS workloads, IAM auth at the app layer + SG rules is sufficient. mTLS is great but not always worth the complexity.

---

## 🧪 Lab

1. Deploy 3 services (A → B → C chain) with ALB-per-service
2. Migrate to Service Connect; delete the east-west ALBs
3. Compare latency, cost, and metric visibility
4. Break B; observe what A sees (and recovers from)

→ Next: **[Module 15: Security](../15-security/)**
