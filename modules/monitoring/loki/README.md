<img src="https://opsd.io/favicon.svg" width="16" height="18" alt=""> [OPSd](https://opsd.io/) / [Kubernetes modules](../../../README.md)

# Loki

The Loki chart runs a single monolithic instance with a 10 GiB
`ReadWriteOnce` volume and seven days of retention. Use it for clusters where
one instance is sufficient. Loki serves the Kubernetes cluster through a
`ClusterIP` Service and expects a trusted internal network for ingestion and
query access.

Use the cluster's default storage class or set an existing class in
`singleBinary.persistence.storageClass`. Adjust
`singleBinary.persistence.size` and `loki.limits_config.retention_period` for the
expected log volume. Monitor volume usage separately because time-based
retention does not enforce a disk size limit.

## Render with Helm

```sh
helm template loki loki \
  --repo https://grafana-community.github.io/helm-charts \
  --version 21.4.3 \
  --namespace monitoring \
  --values modules/monitoring/loki/defaults.yaml
```

Use the [Alloy module](../alloy/README.md) for Kubernetes ingestion and
verification queries. The modules assume release names `loki` and `alloy` in
the same namespace.
