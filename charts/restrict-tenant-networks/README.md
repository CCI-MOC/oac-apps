<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# restrict-tenant-networks

Create network policies to restrict cross namespace traffic

## Values

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| tenantKey | string | `"massopen.cloud/project"` | Secret key that holds the tenant key for restrict tenant networks. |
| sharedServiceKey | string | `"massopen.cloud/shared-services"` | Secret key that holds the shared service key for restrict tenant networks. |
| tenantMetricsPort | int | `9092` | The tenancy-aware port on thanos-querier. 9091 exists too and shows every namespace, so this must never be widened to the whole service. |
