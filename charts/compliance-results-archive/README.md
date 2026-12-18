<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# compliance-results-archive

Nightly copy of Compliance Operator results to object storage, with a fixed retention (AU-11)

Nightly copy of this cluster's Compliance Operator results to a bucket on its
object storage (800-53 AU-11, MOC-issues #775). The operator itself keeps the
last few raw results per suite on the cluster; this puts a copy outside the
operator's namespace, and enforces a stated retention period.

What is copied each night, under `<cluster>/<UTC date>/` in the bucket:

- `results.tar.gz`: ComplianceCheckResults, ComplianceScans, ComplianceSuites
  and ComplianceRemediations as JSON
- `raw-<pvc>.tar.gz`: the raw ARF results of each PVC in `rawResultClaims`

Objects whose date is older than `retentionDays` are deleted after the copy.

Off unless a hub's values turn it on: the hub-components-compliance list
applies this chart to every compliant hub, and one without a bucket class
and a cli image has nothing to render.

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| enabled | bool | `false` | Whether the nightly copy of the results to the bucket runs. |
| namespace | string | `"openshift-compliance"` | Namespace where the results-archive resources are created. |

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| cluster | string | `""` | The cluster's name, the first path segment in the bucket. |
| retentionDays | int | `13` | Retention period in days, chosen 2026-12-10 (MOC-issues #775). |
| schedule | string | `"30 2 * * *"` | 02:30 UTC: after the 01:00 scans have finished. |
| image | string | `""` | The release payload's cli image, by digest; it supplies oc, curl (with --aws-sigv4), tar and coreutils. Found with oc adm release info --image-for=cli. |
| rawResultClaims | list | `[]` | The PVCs the Compliance Operator keeps raw results in, one per suite scan (oc get pvc -n openshift-compliance). They are mounted read-only. |

### Bucket

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| bucket | object | See the individual settings below. | A bucket on the cluster's object storage (COSI) and a secret with its S3 settings, built from the credentials COSI writes. |
| bucket.name | string | `"compliance-results"` | Name of the BucketClaim and BucketAccess that create the bucket; the credentials COSI writes for them land in bucketclaim-<name>. |
| bucket.bucketClassName | string | `""` | BucketClass the BucketClaim asks for; required when enabled. |
| bucket.bucketAccessClassName | string | `""` | BucketAccessClass the BucketAccess asks for; required when enabled. |
| bucket.secretName | string | `"compliance-results-s3"` | Name of the Secret, converted from the COSI credentials, that the CronJob reads the bucket's S3 settings from. |
