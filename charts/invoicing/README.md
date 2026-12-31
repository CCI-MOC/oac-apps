<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# invoicing

Cronjobs to run daily and monthly invoicing for OAC projects

Each entry in `invoiceProcessors` renders one CronJob, `invoicing-<name>`,
running the image on the entry's `schedule`, interpreted in `timeZone`. With
`uploadToS3` the processor also writes its results to the bucket. By default
the invoicing app processes the previous month; with `currentMonth: true` the
job processes the month it runs in.

The jobs read a GitHub deploy key and Backblaze bucket credentials, which
the `externalsecrets.yaml` template creates from AWS Secrets Manager keys
`ghRemoteKey` and `s3RemoteKey`.
Those keys are required by the templates and have no defaults in
`values.yaml`; every hub that configures processors sets them, e.g.
`test/workload0/invoicing/bucket`.

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"invoicing"` | Namespace where the invoicing resources are created. |

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| invoiceProcessors | list | `[]` | Invoice CronJobs to create. Empty by default, so no jobs are rendered until processors are configured:  invoiceProcessors:   - name: daily-check        # required; appended to "invoicing-" for the CronJob name     uploadToS3: false        # required boolean; sets the UPLOAD_TO_S3 environment variable     schedule: "0 7 * * *"   # required cron schedule, interpreted in timeZone below   - name: ... |
| image | string | `"ghcr.io/cci-moc/invoicing:main"` | Image the invoicing CronJobs run. |
| timeZone | string | `"Etc/UTC"` | Time zone the cron schedules are interpreted in. |
