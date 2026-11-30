# kube-prometheus-stack

This module packages the upstream chart for Prometheus Operator, Prometheus,
Grafana, Alertmanager, and Kubernetes exporters. Services are internal by
default. Use the same chart and values across Kubernetes providers.

Prometheus requests a 10 GiB volume and retains up to seven days or 8 GB of
data, whichever limit is reached first. Grafana requests a 5 GiB volume for its
local data. Its single replica uses the `Recreate` strategy so successive pods
can mount the same volume. The default values use the cluster's default
`StorageClass`.

## Storage class override

If your cluster uses a different storage class for monitoring, supply the name
of an existing class in both claim settings. Size and retention can be set per
environment.

```yaml
prometheus:
  prometheusSpec:
    storageSpec:
      volumeClaimTemplate:
        spec:
          storageClassName: monitoring-storage
grafana:
  persistence:
    storageClassName: monitoring-storage
```

## Render with Helm

```sh
helm template kube-prometheus-stack kube-prometheus-stack \
  --repo https://prometheus-community.github.io/helm-charts \
  --version 94.3.0 \
  --namespace monitoring \
  --include-crds \
  --values modules/monitoring/kube-prometheus-stack/defaults.yaml
```

For a live DOKS check, verify that the two volume claims bind and the data in
Prometheus and Grafana remains accessible across a pod restart. The render
check verifies the claim definitions and cannot verify disk provisioning.
