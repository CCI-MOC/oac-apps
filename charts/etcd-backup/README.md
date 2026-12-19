<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# etcd-backup

Nightly etcd backup of a hub and its hosted clusters to PVCs

Nightly etcd backup (800-53 CP-9) for a hub: its own etcd, and the etcd of
each hosted cluster it runs (`hostedClusters`). A hosted cluster's etcd runs
as pods in the hub's HCP namespace, so its backup is a CronJob that execs
into a ready etcd pod through the API server, with its own volume.
A backup contains the etcd encryption key (static_kuberesources includes
encryption-config), so it can decrypt every Secret in it. The volume is
Secret-grade: nothing else in the namespace, files 0600 root.
Runs the operator-installed /usr/local/bin/cluster-backup.sh on a control
plane node, as `oc debug node` does. OpenShift's own backup API needs the
AutomatedEtcdBackup feature gate (TechPreviewNoUpgrade) on 4.22.

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"etcd-backup"` | Namespace where the etcd-backup resources are created. |

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| schedule | string | `"30 2 * * *"` | 02:30 UTC: clear of the compliance-operator chart's 01:00 scans. |
| retain | int | `14` | Whether to retain etcd backup resources after deletion. |
| image | string | `""` | The release payload's cli image, by digest: it is covered by the built-in `openshift` ClusterImagePolicy, so CRI-O verifies its signature. It only supplies bash and coreutils, so an older release's image keeps working after an upgrade. To find the current one:   oc adm release info --image-for=cli The in-cluster imagestream would follow upgrades by itself (image-registry.openshift-image-registry.svc:5000/openshift/cli), but it is not the default: on bare metal the image registry starts Removed (oac-dev-infra's is), and a pull through the registry is not signature-verified. A cluster whose registry is Managed can set it here. Check with: oc get configs.imageregistry cluster |
| hostedClusters | list | `[]` | Hosted clusters whose etcd this hub runs (pods etcd-0..2 in the namespace clusters-<name>), each backed up by its own CronJob, etcd-backup-<name>, to its own volume. The job runs etcdctl snapshot save inside a ready etcd pod and streams the file out, so it needs no privileges, only exec in that namespace, and API access (the namespace's egress policy must allow it). A hosted cluster's Secrets are encrypted with a key kept on the hub (<name>-etcd-encryption-key in the HostedCluster's namespace), which the hub's own backup holds: a restore needs both.   hostedClusters:     - name: compliant-dev-workload0 |
| hostedSchedule | string | `"0 3 * * *"` | 30 minutes after the hub's own backup. |

### Storage

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| storage | object | See the individual settings below. | ~170 MB per backup x 14 retained = ~2.4 GB. 10Gi leaves room for etcd to grow several-fold.  The volume is provisioned dynamically, so its name on the storage is generated (on Portworx FlashBlade, px_<cluster id>-pvc-<claim uid>) and only the cluster knows it. To find the backups when the cluster is gone, do this once after the first sync, and again if the claim is ever recreated:  1. Keep the volume when the claim goes. Set storageClassName to a class    with reclaimPolicy Retain (the portworx chart's pure-fb-nfsv4-retain,    from retain_storage_class) before the claim is created, and there is    nothing to do. A claim made on the default class (Delete) needs its    volume patched:      PV=$(oc get pvc etcd-backup -n etcd-backup -o jsonpath='{.spec.volumeName}')      oc patch pv "$PV" -p '{"spec":{"persistentVolumeReclaimPolicy":"Retain"}}'    A claim's class cannot be changed in place; to move one, recreate it. 2. Look up its name on the FlashBlade (Portworx keeps it in a PureVolume    named after the PV's volume handle):      VH=$(oc get pv "$PV" -o jsonpath='{.spec.csi.volumeHandle}')      oc get purevolume "$VH" -n portworx -o jsonpath='{.spec.volumeName}' 3. Record that name off the cluster, in AWS Secrets Manager as    cluster/<hub>/etcd-backup-volume. |
| storage.storageClassName | string | `""` | StorageClass used for storage persistent storage. |
| storage.size | string | `"10Gi"` | Requested storage size for storage. |

### Stale alert

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| staleAlert | object | See the individual settings below. | Alert when a backup CronJob stops succeeding. Without this a failed run is silent: the Job gives up after its backoffLimit and the next is a day away (MOC-issues #833). Note that firing is not the same as reaching anybody — Alertmanager carries only the default empty receivers today, so this shows in the console and in ACM observability until a destination exists (P9). |
| staleAlert.enabled | bool | `true` | Whether stale alert is enabled. |
| staleAlert.hours | int | `26` | Hours without a successful Job before firing. The CronJobs run daily, so this allows one missed run plus some slack, and matches verify.sh T-14. |
