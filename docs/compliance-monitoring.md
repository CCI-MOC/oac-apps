# Compliance Monitoring

Compliance monitoring is an on-going process. These are the key workflows to be aware of.

## Compliance Artifacts

Some of the described workflows produce compliance artifacts; these are stored in
Amazon S3 buckets with Object Lock.

## Compliance Mechanisms

### Compliance Scans

Compliance scans are run nightly at 0100 (TZ?). Results can be viewed with the following commands:

```
   $ oc -n openshift-compliance get compliancescans
   $ oc -n openshift-compliance get compliancecheckresults
```

The compliance scans can also be run manually:

```
   $ for s in $(oc -n openshift-compliance get compliancescans -o name); do
       oc -n openshift-compliance annotate $s compliance.openshift.io/rescan= --overwrite
     done
```

A baseline should be recorded and placed among the compliance artifacts.

### `verify.sh`

[`verify.sh`](https://github.com/EldritchJS/oac-eldritch-things/blob/main/compliance/tests/verify.sh) is
a custom script that produces an overall compliance report that encompasses the compliance scans while
performing additional checks. Running it with `--save-baseline` produces a baseline report.

It is recommended that a baseline be stored among the compliance artifacts; afterwards, cluster
administrators should periodically run `verify.sh`.

### `etcd` Backup

`etcd` for a hub cluster and its hosted clusters are all backed up nightly on the hub cluster; the PV
name for the hub cluster etcd backup is `etcd-backup/etcd-backup`, while the PV name for a hosted
cluster's etcd backup is `etcd-backup/etcd-backup-<hosted_cluster>`.

The hub cluster's etcd back up PV is set to `Retain`, and its FlashBlade's volume name is stored in AWS
Secrets Manager at `cluster/<hub_cluster>/etcd-backup-volume`. A hosted cluster's etcd backup PV
is currently set to `Delete`.

### Audit Logs

Hosted clusters forward their logs to a Loki instance running on the hub cluster.

### Alert Receivers

Need to be configured?

## Expected Compliance Failures

We currently expect the following failures:

* Hub cluster
   * `kubeadmin-removed`
   * `configure-network-policies-namespaces`
   * `cluster-wide-proxy-set`
* Hosted cluster
   * `configure-network-policies-namespaces`
   * `cluster-wide-proxy-set`

## Common Compliance Remediations

### Namespace Guardrails

Namespaces should limit their ingress, egress, and specify a quota. This configuration
is performed in `oac-apps/values/<hub>/<cluster>/namespace-guardrails-app.yaml`. When new
namespaces are created for users or through operators, a cluster admin should add a guardrail
here; otherwise, a run of `verify.sh` will highlight the issue.
