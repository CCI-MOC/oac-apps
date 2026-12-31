<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# Spoke Cluster

Helm chart for deploying a new OpenShift spoke cluster via the Assisted Installer on a hub cluster running multicluster engine (MCE).

## Create a New Cluster

1. Create a values file for the cluster (e.g. `values/oac-dev-infra/spoke-cluster-<cluster-name>.yaml`).
   See the [Values](#values) table below for every key, default, and description.

   Each entry in `nodes` needs:

   | Value | Description |
   |-------|-------------|
   | `name` | Node hostname |
   | `interface` | NIC device name (e.g. `eth0`, `eno1`) |
   | `macAddress` | NIC MAC address |
   | `ip` | Static IP address |
   | `prefixLength` | Subnet prefix length (e.g. `23`) |
   | `gateway` | Default gateway |
   | `dns` | List of DNS server addresses |

2. Create an ArgoCD Application in `apps/<hub>/` that references the chart and values file.

3. Validate the rendered output:

   ```bash
   helm template <cluster-name> charts/spoke-cluster -f values/<hub>/spoke-cluster-<cluster-name>.yaml
   ```

## Deploy

Once the ArgoCD Application is synced, the resources are applied to the hub cluster automatically.

1. Wait for the discovery ISO to be generated:

   ```bash
   oc get infraenv <cluster-name> -n <cluster-namespace> -o jsonpath='{.status.isoDownloadURL}'
   ```

3. [Boot the bare metal nodes](docs/hardware-inventory-and-configuration.md#boot-configuration) from the discovery ISO.

4. As nodes boot the discovery ISO, they register as `Agent` resources on the hub cluster. Monitor their registration:

   ```bash
   oc get agents -n <cluster-namespace> -w
   ```

   For hosts in CCI-MOC/oac-infra's inventory, `infra/update-agents.yaml` does
   steps 5 and 7 for every host: it finds each Agent by its MAC address (or its
   BMC address), sets the hostname, labels the Agent and approves it. It
   approves whatever it matches, so make sure the roles are right first
   (step 6).

5. It is recommended that you set the agent's `spec.hostname` with the hostname of the matching node for easy identification:

   ```bash
   oc patch agent <agent-name> -n <cluster-namespace> --type merge -p '{"spec": {"hostname": "{{<hostname>|lower}}" } }'
   ```

6. Before approving agents, verify that each node has the correct role assigned (`master` or `worker`). The Assisted Installer auto-assigns roles based on `controlPlaneAgents` and `workerAgents` counts, but the assignment may not match your intent:

   ```bash
   oc get agents -n <cluster-namespace> -o custom-columns=NAME:.metadata.name,HOSTNAME:.spec.hostname,ROLE:.status.role
   ```

   If a node has the wrong role, reassign it:

   ```bash
   oc patch agent <agent-name> -n <cluster-namespace> --type merge -p '{"spec":{"role":"worker"}}'
   ```

7. Once roles are correct, approve each agent:

   ```bash
   oc patch agent <agent-name> -n <cluster-namespace> --type merge -p '{"spec":{"approved":true}}'
   ```

8. Once all agents are approved and validations pass, the installation begins automatically. Monitor progress:

   ```bash
   oc get agentclusterinstall <cluster-name> -n <cluster-namespace> -o jsonpath='{.status.conditions}' | python3 -m json.tool
   ```

9. After installation completes, retrieve the kubeconfig:

   ```bash
   oc get secret -n <cluster-namespace> <cluster-name>-admin-kubeconfig -o jsonpath='{.data.kubeconfig}' | base64 -d > kubeconfig-<cluster-name>
   ```

## Values

### Identity

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| clusterName | string | `""` | Name of the spoke cluster; used in resource names, labels, and references. |
| namespace | string | `""` | Namespace where the Assisted Installer resources for this cluster are created. |
| baseDomain | string | `""` | Base DNS domain the cluster and its applications are served under. |

### Release

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| release | object | See the individual settings below. | OpenShift release to install and its ClusterImageSet. |
| release.name | string | `""` | ClusterImageSet name for the OpenShift release to install, for example openshift-v4.22.14. |
| release.image | string | `""` | OpenShift release payload image. |
| fips | bool | `false` | Whether to install the cluster in FIPS mode. |

### Network

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| apiVIP | string | `""` | Virtual IP for the cluster API endpoint; must be free on the machine network. |
| ingressVIP | string | `""` | Virtual IP for the cluster ingress endpoint; must be free on the machine network. |
| networking | object | See the individual settings below. | Cluster, service, and machine network ranges. |
| networking.clusterNetwork.cidr | string | `"10.128.0.0/14"` | Pod network CIDR. |
| networking.clusterNetwork.hostPrefix | int | `23` | Per-node pod subnet prefix length. |
| networking.serviceNetwork.cidr | string | `"172.30.0.0/16"` | Service network CIDR. |
| networking.machineNetwork.cidr | string | `""` | Bare-metal machine network CIDR the nodes are attached to. |

### Provisioning

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| provisionRequirements | object | See the individual settings below. | Number of control-plane and worker nodes to provision. |
| provisionRequirements.controlPlaneAgents | int | `3` | Number of control-plane nodes to provision. |
| provisionRequirements.workerAgents | int | `0` | Number of worker nodes to provision. |
| sshPublicKey | string | `""` | SSH public key installed on cluster nodes. |
| nodes | list | See the individual settings below. | Per-node network configuration for the bare-metal hosts. See the commented example above. |

### Secrets

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| secretStore | object | See the individual settings below. | Secret store that holds the cluster pull secret. |
| secretStore.name | string | `"kubernetes-openshift-config"` | Name of the ClusterSecretStore that holds the pull secret. |
| secretStore.kind | string | `"ClusterSecretStore"` | Kind of the secret store that holds the pull secret. |

### ACM import

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| import | object | See the individual settings below. | Import the cluster into ACM once it is installed, so placements can select it by label. The kubeconfig comes from AWS Secrets Manager: awsSecretKey names a secret whose whole value is the cluster's admin kubeconfig. |
| import.enabled | bool | `false` | Whether to import the cluster into ACM after installation. |
| import.awsSecretKey | string | `""` | Secrets Manager key whose value is the cluster admin kubeconfig. |
| import.secretStore.name | string | `"aws-secrets-manager"` | Name of the ClusterSecretStore that holds the kubeconfig. |
| import.secretStore.kind | string | `"ClusterSecretStore"` | Kind of the secret store that holds the kubeconfig. |
| import.labels | object | `{}` | Labels applied to the imported ManagedCluster for placement selection. |
