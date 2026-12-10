<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# hosted-ingress

MetalLB address pool pinning a hosted (guest) cluster's default ingress router.

## Values

### Ingress

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| ingress | object | See the individual settings below. | Settings for ingress. |
| ingress.poolAddress | string | `""` | Internal LoadBalancer IP (or any MetalLB address form: CIDR or range) for the guest's default IngressController router. When empty the chart renders nothing (fail closed). Supplied per-cluster from hosted-clusters/<hub>/<cluster>/values.yaml. |
