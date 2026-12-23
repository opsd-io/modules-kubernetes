<a href="https://opsd.io/">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://opsd.io/logo_white.svg">
    <img src="https://opsd.io/logo_dark.svg" alt="OPSd" width="136" height="44">
  </picture>
</a>

# Kubernetes modules

Choose the platform services that run alongside your application. OPSd
reads chart versions, digests, defaults and schemas from the catalog.
For a direct Helm deployment, supply the chart and values yourself.
Helm does not interpret `module.yaml`.

[Explore the CLI](https://github.com/opsd-io/opsd-cli) · [Check cloud support](https://opsd.io/docs/digitalocean/cloud-providers#capabilities) · [Preview a web app](modules/applications/web-app/README.md)

**Cloud support.** The CLI provisions infrastructure on DigitalOcean.
The compatibility notes below describe where each Kubernetes chart can run.
A compatible chart does not imply that OPSd can provision the underlying cloud.

**Application preview.** The `web-app` chart is available in this checkout.
It is absent from modules-kubernetes v1.1.0, and OPSd CLI v0.5.1 does not
include `opsd init application`. For a local preview, [render the chart with Helm](modules/applications/web-app/README.md)
or use [compatible source revisions](https://github.com/opsd-io/opsd-cli/tree/main/examples/applications).

## Component catalog

| Module | What it installs | What it does | Chart compatibility and requirements |
| --- | --- | --- | --- |
| [`argocd`](modules/bootstrap/argocd/README.md) | Upstream Argo CD Helm chart | Provides the cluster's GitOps control plane. Defaults keep its service internal and disable ingress. | DigitalOcean, AWS, Azure, GCP |
| [`cert-manager`](modules/infrastructure/cert-manager/README.md) | cert-manager Helm chart and CRDs | Automates certificate issuance and renewal. Issuers, Certificates, and DNS credentials are configured separately. | DigitalOcean, AWS, Azure, GCP |
| [`external-dns`](modules/infrastructure/external-dns/README.md) | ExternalDNS chart with a DigitalOcean webhook sidecar | Publishes DNS records for annotated Gateway API HTTPRoutes and Services. | DigitalOcean only; requires a separately created DNS token Secret. |
| [`external-secrets`](modules/infrastructure/external-secrets/README.md) | External Secrets Operator and CRDs | Syncs configured external secret stores into Kubernetes Secrets. The chart does not create credentials or stores. | OPSd integration currently lists DigitalOcean; the Secrets Manager webhook path is experimental. |
| [`kube-prometheus-stack`](modules/monitoring/kube-prometheus-stack/README.md) | Prometheus Operator, Prometheus, Grafana, and Alertmanager | Collects Kubernetes metrics and keeps Prometheus and Grafana data on persistent volumes. | Initial target: DigitalOcean. The chart and values use standard Kubernetes storage settings. |
| [`loki`](modules/monitoring/loki/README.md) | Grafana Loki | Stores Kubernetes logs on a persistent volume and serves LogQL queries. | Initial target: DigitalOcean. The cluster supplies the storage class. |
| [`alloy`](modules/monitoring/alloy/README.md) | Grafana Alloy | Collects pod logs and Kubernetes events through the Kubernetes API and sends them to Loki. | Initial target: DigitalOcean. The collector uses standard Kubernetes API permissions. |
| [`web-app`](modules/applications/web-app/README.md) | Bundled Helm chart | Runs a prebuilt image with a Service, optional HTTPS route and existing configuration references. | Standard Kubernetes resources. HTTPS requires Gateway API. |

The web-app chart ships as source in this repository. It is listed under
`bundled_charts` in the catalog. Its version comes from Chart.yaml. OPSd
pins the source revision and chart tree digest without a separate Helm
registry. Check it offline with `ruby scripts/validate-web-app.rb`.

## DOKS-managed Gateway API

DigitalOcean Kubernetes provides Gateway API through its managed Cilium
implementation. It is available on VPC-native clusters running Kubernetes
1.33 or later, and its `GatewayClass` is named `cilium`. DOKS also manages the
Gateway API CRDs. Do not install a Gateway API or Cilium chart, or sync Gateway
API CRDs from this repository, for this integration. Modules in this repository
may create Gateway API resources after OPSd validates the cluster prerequisites;
they must leave the controller and CRD lifecycle to DOKS. See DigitalOcean's
[Gateway API guide](https://docs.digitalocean.com/products/kubernetes/how-to/use-gateway-api/)
and [Gateway API feature notes](https://docs.digitalocean.com/products/kubernetes/details/features/).

## Use with OPSd or directly with Helm

OPSd reads the module metadata, applies the module defaults, resolves the
versioned chart source, and records its digest in `opsd.lock.yaml`. OPSd also
adds manifest-derived settings for supported components.

For the bundled application chart, follow the
[local chart instructions](modules/applications/web-app/README.md).

For an upstream chart, read its module README and combine the pinned source
and defaults with your own values. The following command installs or updates
the release in your current Kubernetes context.

```sh
helm upgrade --install <release> <chart> \
  --repo <repository> \
  --version <version> \
  --namespace <namespace> \
  --create-namespace \
  --values modules/<layer>/<module-id>/defaults.yaml \
  --values ./values.yaml
```

Replace the placeholders with the `spec.source` fields in `module.yaml` and
choose a namespace appropriate for the chart. Supply any required settings in
your own `values.yaml`; chart values and Kubernetes resources that OPSd normally
derives from the environment manifest, such as ExternalDNS domain filters and
TXT ownership ID, must be configured explicitly for a standalone install.
`schema.yaml` describes the module-values contract for OPSd and is not applied
automatically by Helm. To verify the exact archive in `module.yaml`, compare
its SHA-256 digest with `spec.source.digest` after downloading the pinned
chart version.

Module support metadata describes the combinations OPSd maintains, not an
upstream chart restriction. Check each module README for provider-specific
prerequisites, credentials, and resources that must be managed separately.

## Validate Helm modules without a cluster

Pull requests run `scripts/validate-helm-modules.rb`. The validator downloads
each pinned chart, checks its SHA-256 digest, runs `helm lint`, and renders its
manifests with `helm template`. These checks do not install charts or contact a
Kubernetes cluster. They catch chart packaging, value, and template errors;
only a live API server can confirm that the target cluster accepts every
rendered resource.

Run the same validation locally with Ruby 3.4.10 (in `.ruby-version`) and Helm
4.3.0 (in `.tool-versions`). It requires network access to download the pinned
chart archives; the script does not currently support offline validation. The
lint and template checks use Kubernetes version `1.25.0` and namespace
`argocd` for every chart, regardless of the module's target namespace:

```sh
ruby scripts/validate-helm-modules.rb
```

## Adding a module

1. Add `module.yaml`, `defaults.yaml`, `schema.yaml`, and a README under the
   directory for its canonical layer.
2. Add the module ID and metadata path to `catalog.yaml`.
3. For Helm sources, pin both the chart version and the SHA-256 digest of the
   downloaded chart archive. Keep only OPSd-supported values in defaults and
   schema; upstream defaults remain upstream-owned.
4. Run the Helm module validator and update this README when appropriate. The
   validator requires network access to pull chart archives.
