<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# acm-observability

ACM Observability metrics for hosted clusters

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| namespace | string | `"open-cluster-management-observability"` | Namespace where ACM Observability resources are installed. |

### Metrics

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| customAllowlist | object | See the individual settings below. | Metrics MCO does not collect by default. The DCGM exporter already runs, charts/nvidia-gpu-operator starts it on the gpu-clusters placement. |
| customAllowlist.enabled | bool | `true` | Whether to add the MOC metrics allowlist on top of MCO's defaults. |
| customAllowlist.names | list | `["DCGM_FI_DEV_GPU_UTIL","DCGM_FI_DEV_FB_USED","DCGM_FI_DEV_GPU_TEMP","gpu_operator_node_device_plugin_devices_total","gpu_operator_nvidia_pci_devices_total","gpu_operator_gpu_nodes_total","kube_pod_container_status_restarts_total","kube_pod_init_container_status_restarts_total","kube_namespace_status_phase","kube_pod_deletion_timestamp","kubelet_volume_stats_used_bytes","node_boot_time_seconds","node_edac_correctable_errors_total","node_edac_uncorrectable_errors_total","autopilot_health_checks","ceph_pool_quota_max_bytes","ceph_pool_raw_used_bytes","ceph_pool_used_bytes","ipmi_chassis_power_state","ipmi_fan_speed_state","ipmi_power_state","ipmi_sensor_state","kube_cronjob_next_schedule_time","kube_cronjob_spec_suspend","kube_cronjob_status_last_schedule_time","kube_cronjob_status_last_successful_time","kube_job_owner","kube_job_status_failed","kube_job_status_succeeded","kube_persistentvolumeclaim_status_phase","kube_pod_container_status_waiting","kube_pod_spec_volumes_persistentvolumeclaims_info","mco_degraded_machine_count","mco_unavailable_machine_count","mco_updated_machine_count","node_network_transmit_errs_total"]` | Metric names MCO should collect in addition to its default allowlist. |
| customAllowlist.uwlNames | list | `["certmanager_certificate_ready_status","certmanager_certificate_expiration_timestamp_seconds","apiserver_audit_error_total","px_csi_attachments_per_node","px_csi_fafb_all_apis_requests_total","px_csi_fafb_apis_array_requests_total","px_csi_nodepublishvolume_latency_ms_bucket","px_csi_nodepublishvolume_latency_ms_count","px_csi_nodepublishvolume_latency_ms_sum","px_csi_nodestagevolume_latency_ms_bucket","px_csi_nodestagevolume_latency_ms_count","px_csi_nodestagevolume_latency_ms_sum","px_csi_nodeunpublishvolume_latency_ms_bucket","px_csi_nodeunpublishvolume_latency_ms_count","px_csi_nodeunpublishvolume_latency_ms_sum","px_csi_nodeunstagevolume_latency_ms_bucket","px_csi_nodeunstagevolume_latency_ms_count","px_csi_nodeunstagevolume_latency_ms_sum","storage_device_space_bytes"]` | Scraped by user workload monitoring, so they need the uwl key. |
| customAllowlist.matches | list | `["__name__=~\"^vllm:.*\"","__name__=~\"^node_hwmon_temp_(crit_)?celsius$\",sensor=\"temp1\"","__name__=~\"^node_filesystem_(readonly|device_error)$\",fstype=~\"ext4|xfs\"","__name__=~\"^DCGM_.*\""]` | vllm names its metrics per model, so a list would go stale with the next deployment. |

### Dashboards

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| hardwareDashboard | object | See the individual settings below. | Node state and reboots of the hub's fleet, in the MCO Grafana. |
| hardwareDashboard.enabled | bool | `true` | Whether to deploy the hub hardware dashboard. |
| gpuDashboard | object | See the individual settings below. | GPU hours in the MCO Grafana, port of NERC's gpu-trio-v9. |
| gpuDashboard.enabled | bool | `true` | Whether to deploy the GPU dashboard. |

### Alerting

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| alertmanager | object | See the individual settings below. | Slack receivers for the ACM Alertmanager. Opt-in: default receiver drops all alerts. alerts1 = broad, alerts2 = filtered subset, to compare routing during test phase. alerts4 = catch-all for alerts that match no route. |
| alertmanager.enabled | bool | `false` | Whether to configure Slack receivers in the ACM Alertmanager; the default receiver drops alerts. |
| alertmanager.clusterNames | object | `{}` | Slack names for `cluster` or `managed_cluster` values, mainly `local-cluster`. |
| alertmanager.alerts1.awsKey | string | `"cluster/common/alertmanager/slack-test-alerts1"` | Secrets Manager key holding the Slack webhook for the broad alerts1 receiver. |
| alertmanager.alerts1.channel | string | `"#moc_2_0_test_alerts1"` | Slack channel for the broad alerts1 receiver. |
| alertmanager.alerts2.awsKey | string | `"cluster/common/alertmanager/slack-test-alerts2"` | Secrets Manager key holding the Slack webhook for the filtered alerts2 test receiver. |
| alertmanager.alerts2.channel | string | `"#moc_2_0_test_alerts2"` | Slack channel for the filtered alerts2 test receiver. |
| alertmanager.alerts4.awsKey | string | `"cluster/common/alertmanager/slack-test-alerts4"` | Secrets Manager key holding the Slack webhook for the catch-all alerts4 receiver. |
| alertmanager.alerts4.channel | string | `"#moc_2_0_test_alerts4"` | Slack channel for the catch-all alerts4 receiver. |
| customRules | object | See the individual settings below. | Custom alert rules for Thanos Ruler (ported from MOC 1.0). Excludes OPE/RHODS-specific groups. |
| customRules.enabled | bool | `false` | Whether to deploy the MOC custom Thanos Ruler alert rules. |
