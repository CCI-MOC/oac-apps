<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# compliance-operator

Install the Compliance Operator and schedule scans; it never remediates

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"openshift-compliance"` | Namespace where the compliance-operator resources are created. |
| operatorgroup | object | See the individual settings below. | Settings for operatorgroup. |
| operatorgroup.targetNamespaces | bool | `true` | Whether the OperatorGroup targets its own namespace or all namespaces. |
| subscription | object | See the individual settings below. | Settings for subscription. |
| subscription.channel | string | `"stable"` | OLM update channel for the operator subscription. |
| subscription.name | string | `"compliance-operator"` | Name of the operator Subscription. |
| subscription.source | string | `"redhat-operators"` | OLM catalog source that provides the operator. |
| subscription.sourceNamespace | string | `"openshift-marketplace"` | Namespace containing the OLM catalog source. |
| subscription.installPlanApproval | string | `"Automatic"` | Whether OLM installs operator upgrades automatically or waits for approval. |

### Scan setting

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| scanSetting | object | See the individual settings below. | The scanner is a sensor, not an actuator. autoApplyRemediations is fixed to false in the template, not a value: node changes come from git through compliance-node-hardening, and a scanner that also writes MachineConfigs would fight ArgoCD's self-heal. New FAILs are turned into manifests by a person (scripts/export-remediations.py) and reviewed like any other change. |
| scanSetting.name | string | `"oac-default"` | Name of scan setting. |
| scanSetting.schedule | string | `"0 1 * * *"` | Cron schedule for scan setting. |
| scanSetting.roles | list | See the individual settings below. | Hosted clusters have no master nodes to scan; set [worker] there. |
| scanSetting.rawResultStorage | object | See the individual settings below. | Settings for raw result storage. |
| scanSetting.rawResultStorage.enabled | bool | `true` | Whether raw result storage is enabled. |
| scanSetting.rawResultStorage.size | string | `"10Gi"` | Requested storage size for raw result storage. |
| scanSetting.rawResultStorage.rotation | int | `10` | Rotation schedule for raw result storage. |
| scanSetting.rawResultStorage.storageClassName | string | `""` | StorageClass used for raw result storage persistent storage. |
| scanSetting.rawResultStorage.pvAccessModes | list | See the individual settings below. | Settings for pv access modes. |
| scanSetting.rawResultStorage.nodeSelector | object | See the individual settings below. | Settings for node selector. |
| scanSetting.rawResultStorage.nodeSelector."node-role.kubernetes.io/master" | string | `""` | Node selector label `node-role.kubernetes.io/master`. |
| scanSetting.rawResultStorage.tolerations | list | See the individual settings below. | Settings for tolerations. |
| scanSetting.scanTolerations | list | See the individual settings below. | Settings for scan tolerations. |
| scanSetting.showNotApplicable | bool | `false` | Whether scan results include checks that do not apply. |
| scanSetting.strictNodeScan | bool | `true` | Whether node scans must complete successfully before reporting. |
| scanSetting.timeout | string | `"30m"` | Timeout for scan setting. |
| scanSetting.maxRetryOnTimeout | int | `3` | Maximum retries after a scan setting timeout. |

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| tailoredProfiles | list | `[]` | Rendered verbatim as TailoredProfile specs. Every exception needs a rationale; the operator rejects a disableRules/setValues entry without one.   - name: oac-ocp4-moderate     spec: {extends: ocp4-moderate, title: ..., description: ..., disableRules: [...], setValues: [...]} |

### Bindings

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| bindings | list | See the individual settings below. | ScanSettingBindings. A profile entry is {name, kind}; kind defaults to Profile, use TailoredProfile for one of the above. |

### Monitoring

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| monitoring | object | See the individual settings below. | The operator's metrics Service, ServiceMonitor and NonCompliant alert (rule compliance-notification-enabled). The operator creates these itself on a standalone cluster; on a hosted cluster (PLATFORM=HyperShift) it does not, so turn this on there only. |
| monitoring.enabled | bool | `false` | Whether monitoring is enabled. |
