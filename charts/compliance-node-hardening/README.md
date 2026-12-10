<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# compliance-node-hardening

RHCOS hardening from Compliance Operator remediations, delivered from git

Node OS hardening, rendered from Compliance Operator remediations that were
exported to files/ by scripts/export-remediations.py. The scanner keeps
running (charts/compliance-operator) but never applies anything; this chart
is the only writer of node configuration.
Two outputs, independently switched; a HyperShift hub wants both.
machineConfigs: for a cluster with a Machine Config Operator (the hub
  itself). One MachineConfig per rule and role, named the way the
  Compliance Operator names them (75-<scan>-<rule>), so each one traces
  back to the scan result that asked for it.
nodePool: for hosted clusters. They have no MachineConfig API; node
  configuration is NodePool.spec.config, a list of ConfigMaps in the
  NodePool's namespace on the hub. This renders ONE ConfigMap holding ONE
  merged worker MachineConfig for every NodePool to reference by name.
  Rules that write the same path must have identical content or rendering
  fails.

## Values

### Machine configs

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| machineConfigs | object | See the individual settings below. | Settings for machine configs. |
| machineConfigs.enabled | bool | `true` | Whether machine configs is enabled. |

### Profiles

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| profiles | list | See the individual settings below. | Directories under files/. namePrefix and role make the MachineConfig name:   roleInName: true   <namePrefix>-<role>-<rule>   (75-rhcos4-moderate-worker-...)   roleInName: false  <namePrefix>-<rule>          (master-only scans) |

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| excludeRules | list | `[]` | Rule names (file name without .yaml) to leave out, each with a reason in a comment. Leaving a rule out here is the GitOps equivalent of not applying its remediation; record the exception in the SSP as well. |

### Sshd allow users

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| sshdAllowUsers | object | See the individual settings below. | sshd AllowUsers (rhcos4-moderate-*-sshd-limit-user-access). The rule has no automatic remediation because user names are site-specific. |
| sshdAllowUsers.enabled | bool | `true` | Whether sshd allow users is enabled. |
| sshdAllowUsers.users | list | See the individual settings below. | Settings for users. |
| sshdAllowUsers.fileName | string | `"10-allowusers.conf"` | Name of the generated configuration file. |
| sshdAllowUsers.namePrefix | string | `"76"` | Prefix added to generated resource names. |
| sshdAllowUsers.header | string | `"# Managed by the compliance-node-hardening chart"` | First line of the generated `/etc/ssh/sshd_config.d/<fileName>` drop-in, followed by the `AllowUsers` line. Defaults to a "Managed by" comment. |

### Node disruption policy

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| nodeDisruptionPolicy | object | See the individual settings below. | machineConfigs only. Makes the MCO restart sshd instead of rebooting when the AllowUsers drop-in changes. Applied to the MachineConfiguration singleton with server-side apply, so other fields are left alone. |
| nodeDisruptionPolicy.enabled | bool | `true` | Whether node disruption policy is enabled. |

### Node pool

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| nodePool | object | See the individual settings below. | Settings for node pool. |
| nodePool.enabled | bool | `false` | Whether node pool is enabled. |
| nodePool.configMapName | string | `"compliance-node-hardening"` | Name of the ConfigMap used by node pool. |
| nodePool.namespace | string | `"clusters"` | Namespace where the compliance-node-hardening resources are created. |
| nodePool.ignitionVersion | string | `"3.4.0"` | Highest Ignition spec version among the inputs; the merged config uses this one. |
| nodePool.usbguardEnable | bool | `true` | rhcos4-moderate-*-service-usbguard-enabled. The usbguard remediation installs the package as an extension and enables the service in the same update, before the unit exists, so the service stays disabled. A oneshot unit enables it at boot instead. |
| nodePool.fioStaticPodResourcesDir | bool | `false` | File Integrity Operator on hosted workers. Red Hat does not support FIO on hosted control planes: its AIDE pods' init container exits unless /etc/kubernetes/static-pod-resources exists, and hosted workers have no static pods. This creates the empty directory. Unsupported; off unless a hub chooses it. |
