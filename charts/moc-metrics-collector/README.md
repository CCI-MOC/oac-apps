<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# moc-metrics-collector

Metrics reader token, usage collection and invoice report jobs for billing

## Values

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| name | string | `"moc-metrics-collector"` | Name of moc metrics collector. |
| collectors | list | `[]` | Daily jobs that pull usage metrics from Prometheus and upload them to S3. Empty by default, so on most clusters this chart only creates the reader service account and its token. Set it per cluster where collection runs:  collectors:   - clusterName: oac-prod-workload0     clusterId: cac066c0-9e64-4421-928b-93b75c4c4d41     clusterType: standalone          # optional, defaults to hypershift     prometheusUrl: https://...       # optional, defaults to .prometheusUrl     bucket: oac-prod-workload0-metrics     s3RemoteKey: b2-key/oac-prod-workload0-rw     tokenSecret:                     # optional, defaults to this cluster's       name: some-other-reader-token  # own reader token       key: token |
| reports | list | `[]` | Daily jobs that build invoices from a cluster's collected metrics and upload them. Empty by default; set it per cluster where reports run:  reports:   - clusterName: oac-prod-workload0     metricsBucket: oac-prod-workload0-metrics     metricsS3RemoteKey: b2-key/oac-prod-workload0-ro     invoiceBucket: oac-invoicing     invoiceS3RemoteKey: b2-key/oac-invoicing-rw     gpuNodeMap:                      # optional, node name -> GPU product;       some-node: NVIDIA-H100-80GB-HBM3  # the only GPU source for hypershift |
| image | string | `"ghcr.io/cci-moc/openshift-usage-scripts:v0.5.0"` | Container image for moc metrics collector. |
| downloaderImage | string | `"amazon/aws-cli:2.38.1"` | Image for the report job's init container that downloads collected metrics from S3; it must provide the `aws` CLI. |
| schedule | string | `"5 6 * * *"` | Cron schedule for moc metrics collector. |
| reportSchedule | string | `"5 9 * * *"` | Leaves the collectors time to upload yesterday's metrics first. |
| timeZone | string | `"Etc/UTC"` | Time zone used for schedules and dashboards. |
| queryIntervalMinutes | int | `1` | Prometheus query step, in minutes, passed to collector jobs as PROM_QUERY_INTERVAL_MINUTES. |
