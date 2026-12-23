<img src="https://opsd.io/favicon.svg" width="16" height="18" alt=""> [OPSd](https://opsd.io/) / [Kubernetes modules](../../../README.md)

# Web application

For a local preview, use Helm from this checkout. For CLI integration,
check that `opsd init --help` lists `opsd init application` and select a
[compatible module revision](../../../README.md#kubernetes-modules).

Run a prebuilt image with a Deployment and a ClusterIP Service. The release
name identifies the workload and stays stable across image changes. Use a
lowercase Service name starting with a letter, up to 53 characters. Helm
reads the chart from this Git checkout.

```bash
cd modules/applications/web-app
helm lint chart -f examples/internal-values.yaml
helm template demo chart -n default -f examples/internal-values.yaml
```

Set `image.repository` to an image path including any registry host and port.
Supply exactly one of `image.tag` (except latest) or `image.digest` (SHA-256).
Use a digest when an immutable image is required. Set `containerPort` to
the listening port. `servicePort` defaults to 80 and `replicaCount` to 1.
Both ports use TCP. The default readiness check opens a TCP connection.
Set `probes.readiness` or `probes.liveness` to an HTTP path for application checks.

```yaml
image:
  repository: registry.example.org/team/api
  tag: "1.2.3"
imagePullSecrets: [registry-pull]
containerPort: 3000
servicePort: 8080
replicaCount: 2
probes:
  readiness: /ready
env:
  LOG_LEVEL: info
  REGION:
    configMapKeyRef: {name: settings, key: region}
  DB_URL:
    secretKeyRef: {name: database, key: url}
resources:
  requests: {cpu: "100m", memory: "128Mi"}
```

Create named references in the release namespace before rollout. Quote
numeric and boolean environment strings. Never put credential values in
plain variables. Pods do not mount a service account token by default.
An optional `storage` mapping takes `existingClaim` and `mountPath`.
It mounts the claim's `data` subdirectory and requires a single replica with
Recreate updates. Volume provisioning and backups belong to the operator.

For HTTPS, supply a Gateway with an HTTPS listener named `https` that
accepts routes from the release namespace and serves the indicated hostname.

```yaml
route:
  gateway: edge
  namespace: default
  hostname: app.example.org
```

The HTTPRoute targets this Service. Manage Gateway provisioning, DNS, TLS
and network policy outside the chart. OPSd maps the chosen Gateway profile
into this route when rendering application workloads. Use one deployment
owner per workload. Avoid running Helm install alongside an Argo CD
Application managing the rendered manifests.
