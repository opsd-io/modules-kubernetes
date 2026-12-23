<img src="https://opsd.io/favicon.svg" width="16" height="18" alt=""> [OPSd](https://opsd.io/) / [Kubernetes modules](../../../README.md)

# Grafana Alloy

Alloy streams pod logs and Kubernetes events through the Kubernetes API and
sends them to [Loki](../loki/README.md). The module uses one Deployment replica
and an internal Loki Service in the same namespace. It uses API access and
keeps pod logs identifiable by namespace, pod, container, and app label when
the pod supplies one.

Install Loki with release name `loki` in the same namespace. For a different
endpoint, set the `LOKI_URL` value in `alloy.extraEnv` to the URL of Loki's
`/loki/api/v1/push` endpoint.

## Render with Helm

```sh
helm template alloy alloy \
  --repo https://grafana.github.io/helm-charts \
  --version 1.16.0 \
  --namespace monitoring \
  --values modules/monitoring/alloy/defaults.yaml
```

## Verify log ingestion after deployment

Generate a known log line from a test workload and a Kubernetes event in that
workload's namespace. In Grafana Explore or Loki's `query_range` endpoint, query
these streams and confirm that both entries are visible. Replace `demo` with
the test namespace.

```logql
{job="kubernetes-pods", namespace="demo"}
{job="kubernetes-events", namespace="demo"}
```
