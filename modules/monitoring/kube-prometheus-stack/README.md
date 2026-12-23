<img src="https://opsd.io/favicon.svg" width="16" height="18" alt=""> [OPSd](https://opsd.io/) / [Kubernetes modules](../../../README.md)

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

## Grafana operator access

Grafana uses a `ClusterIP` Service and requires a login. The
[public access example](examples/grafana-public-access-values.yaml) enables an
`HTTPRoute` only when those values are supplied. The Gateway's `https`
listener terminates TLS and the Grafana session cookie is restricted to
HTTPS.

1. Set up a Gateway whose `https` listener allows routes from the monitoring
   namespace and serves a certificate covering the Grafana hostname. Use the
   same hostname in DNS, in the route, and in `grafana.ini.server.root_url`.
2. Configure a `SecretStore` in the monitoring namespace. Set the store name,
   remote password key and operator username in the
   [ExternalSecret example](examples/grafana-admin-external-secret.yaml).
   Confirm it creates the Secret named in `grafana.admin.existingSecret`,
   containing `admin-user` and `admin-password`.
3. Apply the Grafana values with `grafana.route.main.enabled` temporarily set
   to `false` and verify the operator login over private access. The existing
   Secret supplies startup credentials. For a Grafana database already on a
   persistent volume, change or remove any old administrator account and
   verify the intended credentials before granting public access.
4. Enable the route and verify that the Gateway accepted it, HTTPS presents
   the expected certificate, and the operator can sign in. Check that an
   unauthenticated request reaches the login page.

To render the example, append
`--values modules/monitoring/kube-prometheus-stack/examples/grafana-public-access-values.yaml`
to the Helm command above. The Gateway, TLS certificate, and SecretStore are
managed by the target cluster.

## Dashboards and logs

The `OPSd` folder in Grafana contains two dashboards. **Kubernetes cluster**
shows ready nodes, ready pods, and container CPU and memory by namespace.
**Kubernetes workloads** compares desired and available deployment replicas
and charts container restarts. Both use the chart's `prometheus` datasource.

If [Loki](../loki/README.md) runs in the same namespace, add the
[Loki values](examples/grafana-loki-values.yaml) to make its logs available in
Grafana Explore. With [Alloy](../alloy/README.md), query pod logs and Kubernetes
events by their job and namespace.

## Alert notifications

The module evaluates `OPSdNodeNotReady` and `OPSdDeploymentUnavailable`. Both
wait ten minutes before firing. Alertmanager groups alerts internally by
default. The optional [receiver values](examples/alertmanager-receivers-values.yaml)
route alerts labeled `notification_scope="opsd"` to the configured email and
Slack destinations.

Set the recipient, sender, SMTP server and Slack channel for your team. Use the
[receiver ExternalSecret](examples/alertmanager-receivers-external-secret.yaml)
to supply the SMTP password and Slack webhook URL through a Secret mounted by
Alertmanager. To use only one channel, remove the other receiver configuration
and its corresponding key from the ExternalSecret. Keep credentials in the
secret store.

To confirm delivery, send a test alert with labels
`alertname="OPSdNotificationTest"` and `notification_scope="opsd"` through
Alertmanager's v2 alerts API. Verify receipt in each configured destination.
