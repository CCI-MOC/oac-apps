# Workload Cluster Deployment

## Infrastructure Configuration

A workload cluster only needs nodes for additional worker nodes (since its control plane runs on its associated infra cluster). The number of needed worker nodes is not fixed, and is dependent on the desired capacity of the workload cluster.

* **Networking**
   * A workload cluster requires a cluster network and a storage network
      * [Add cluster and storage networks to the MOC inventory](network-inventory-and-configuration.md#network-inventory)
      * [Attach these networks to each node](hardware-inventory-and-configuration.md#network-configuration)
   * Perform the [appropriate firewall configurations](network-inventory-and-configuration.md#firewall) for the cluster and storage networks
* **`open-accelerator-infra` inventory**
   * Modify [`inventory/00hosts.yaml`](https://github.com/CCI-MOC/open-accelerator-infra/blob/main/infra/inventory/00hosts.yaml) to add the new workload cluster and its associated nodes (see the [example entry](hardware-inventory-and-configuration.md#boot-configuration))
   * For each node whose `bm_management` is **not** `openstack` (for example `bm_management: bmc`), also set:
      * `mac_addr`: a MAC address of the node. Any one of the node's NICs will do: the playbook only checks that the address matches one of the interfaces reported by the node's agent. The agent's interfaces are visible once the node has booted the discovery image (`oc get agent -n hardware-inventory <agent> -o jsonpath='{.status.inventory.interfaces[*].macAddress}'`)
      * `resource_class`: the node's hardware type (for example `fc830`, `fc430`, `r440`); see the [hardware inventory](hardware-inventory-and-configuration.md#hardware-inventory)
   * Nodes managed through `openstack` (ESI) don't need these fields, since they are looked up from ESI
* **Add nodes as agents to the infra cluster**
   * Agent discovery image
      * Obtain the agent discovery image from the infra cluster: `oc get infraenv -n hardware-inventory hardware-inventory -o jsonpath='{.status.isoDownloadURL}'`
      * Rename the agent discovery image to `<cluster>-agent-discovery.iso` and copy it to the `/srv/boot/` directory of the bastion host
   * [Boot the nodes](hardware-inventory-and-configuration.md#boot-configuration) with the discovery image `http://10.2.0.82/boot/<cluster>-agent-discovery.iso`
   * These nodes should eventually appear as agents in the infra cluster: `oc get agents -n hardware-inventory`
   * Label these agents with additional metadata: `ansible-playbook update-agents.yaml -l <cluster>`
      * This step requires `mac_addr` and `resource_class` in `00hosts.yaml` for non-`openstack` nodes (see above). If you only learned the MAC addresses after booting, add them now and re-run the playbook.

## Cluster Deployment and Configuration

Workload cluster configuration and deployment is managed through an ArgoCD instance running on the infra cluster, and the [`oac-apps` repository](https://github.com/CCI-MOC/oac-apps).

* `hosted-clusters/<infra-cluster>/<cluster>/values.yaml`: workload cluster configuration
* `values/<infra-cluster>/`: workload cluster component configuration
   * `<component>.yaml`: component configurations applicable hub-wide
   * `<cluster>/<component>.yaml`: component configurations applicable to workload cluster
* `apps/<infra-cluster>/`:  additional changes to be applied to the ArgoCD instance running on the infra cluster (which also manages workload clusters)

Changes are submitted as PRs. Once a PR is merged, the ArgoCD instance running on the infra cluster picks up the changes and deploys/configures the workload cluster.

Deployment happens in **phases**, because some shared services can only be configured after the cluster exists (or the information needed to configure them only becomes available after an earlier `oac-apps` change has been applied). Don't try to configure everything in a single PR.

### Phase 1: Stand up the cluster

Prerequisite: the nodes have booted the discovery image and their agents are labeled (see [Infrastructure Configuration](#infrastructure-configuration)).

The only file needed to bring up the workload cluster is:

* `hosted-clusters/<infra-cluster>/<cluster>/values.yaml`

No extra services need to be configured yet. Submit this file as a PR; after it merges, wait for the hosted cluster to become available on the infra cluster (`oc get hostedcluster -A`) and for its agents to be bound as workers.

### Phase 2: DNS for the cluster's ingress

In the [`moc-aws` repository](https://github.com/CCI-MOC/moc-aws/), add a wildcard DNS record for the cluster. Use the same IP address and domain chosen for the infra cluster's hosted-cluster ingress in `values/<infra-cluster>/local-cluster/hcp-config.yaml`, for example in [`values/bu-ist-demo-infra/local-cluster/hcp-config.yaml`](../values/bu-ist-demo-infra/local-cluster/hcp-config.yaml):

```
ingressController:
  enabled: true
  domain: hcp.bu-ist-demo.int.massopen.cloud
  addresses:
    - 10.20.27.10/32
```

See [External DNS](network-inventory-and-configuration.md#external-dns) for where DNS records live in `moc-aws`.

### Phase 3: Shared services

Once the cluster is running, configure the shared services it needs by adding files under `values/<infra-cluster>/<cluster>/`. Several of these need work outside `oac-apps` first, detailed in the linked docs.

| Component | File | Purpose | Prerequisite work |
| --- | --- | --- | --- |
| `cert-manager` | `cert-manager.yaml` | Installs cert-manager and the Let's Encrypt cluster issuers, using an AWS IAM role to answer DNS-01 challenges in Route 53 | [Cluster certificates](network-inventory-and-configuration.md#cluster-certificates) (OIDC setup and the `moc-aws` IAM role) |
| `cluster-certificates` | `cluster-certificates.yaml` | Requests the cluster's ingress (`*.apps`) certificate from the cert-manager issuer and makes it the default ingress certificate (the API certificate is normally disabled) | `cert-manager` configured; [External DNS](network-inventory-and-configuration.md#external-dns) |
| `portworx` | `portworx.yaml` | Storage for the cluster, including object storage backed by Pure | [Pure storage configuration](pure-storage-configuration.md) |

Other shared services:

* [IDP configuration](idp-configuration.md)
* [Public IPs](network-inventory-and-configuration.md#public-ips)
* observability (*TBD*)

See [`values/oac-prod-infra/oac-prod-workload0/`](../values/oac-prod-infra/oac-prod-workload0) for a complete set of component configurations (`external-secrets`, `metallb`, `object-storage-proxy`, `rhoai`, `user-projects`, ...).

After the workload cluster is deployed, you may optionally want to [acquire a public IP](network-inventory-and-configuration.md#public-ips) and [expose the cluster's ingress and API IPs to the public internet](network-inventory-and-configuration.md#firewall).

## Example: OAC Prod Workload0 Cluster

* **Infrastructure Configuration**
   * VLANs
      * [Cluster network](https://github.com/CCI-MOC/ansible-switches/blob/main/group_vars/all/vlans.yaml#L99-L104)
      * [Storage network](https://github.com/CCI-MOC/ansible-switches/blob/main/group_vars/all/vlans.yaml#L2052-L2058)
   * Network configuration
      * [`MOC-R4PAC10-SW-TORS-A`](https://github.com/CCI-MOC/ansible-switches/blob/main/host_vars/MOC-R4PAC10-SW-TORS-A/interfaces.yaml) (search for `OAC Prod`)
      * [`MOC-R4PAC10-SW-TORS-B`](https://github.com/CCI-MOC/ansible-switches/blob/main/host_vars/MOC-R4PAC10-SW-TORS-B/interfaces.yaml) (search for `OAC Prod`)
      * Additional nodes are either manually configured, or managed through ESI
   * `open-accelerator-infra` hosts inventory
      * [`00hosts.yaml`](https://github.com/CCI-MOC/open-accelerator-infra/blob/main/infra/inventory/00hosts.yaml#L107-L146)
* **Cluster Deployment and Configuration**
   * `moc-keycloak` IDP configuration
      * [`main.tf`](https://github.com/CCI-MOC/moc-keycloak/blob/main/main.tf) (search for `oac_prod_workload0`)
   * `everpure-moc` Pure storage configuration
      * [`ansible/group_vars/all/realms.yaml`](https://github.com/CCI-MOC/everpure-moc/blob/main/ansible/group_vars/all/realms.yaml) (search for `oac-prod-workload0`)
   * `documentation` Public IP reservation
      * [`kaizen-networks.md`](https://github.com/CCI-MOC/documentation/blob/master/docs/source/networking/kaizen-networks.md#public-neu-vlan-127) (search for `oac_prod_workload0`)
   * `moc-aws` cluster certificates and external DNS configuration
      * [`main.tf`](https://github.com/CCI-MOC/moc-aws/blob/main/main.tf) (search for `oac_prod_workload0`)
      * [`cert-manager-policies.tf`](https://github.com/CCI-MOC/moc-aws/blob/main/cert-manager-policies.tf) (search for `oac_prod_workload0`)
   * `oac-apps` cluster configuration
      * `hosted-clusters/oac-prod-infra/`
         * [`values.yaml`](https://github.com/CCI-MOC/oac-apps/blob/main/hosted-clusters/oac-prod-workload0/values.yaml)
         * [`oac-prod-workload0/values.yaml`](https://github.com/CCI-MOC/oac-apps/blob/main/hosted-clusters/oac-prod-infra/oac-prod-workload0/values.yaml)
      * `values/oac-prod-infra/`
         * [`hcp-config.yaml`](https://github.com/CCI-MOC/oac-apps/blob/main/values/oac-prod-infra/hcp-config.yaml)
         * [`oac-prod-workload0/`](https://github.com/CCI-MOC/oac-apps/blob/main/values/oac-prod-infra/oac-prod-workload0)
            * [`portworx.yaml`](https://github.com/CCI-MOC/oac-apps/blob/main/values/oac-prod-infra/oac-prod-workload0/portworx.yaml)
            * [`cluster-certificates.yaml`](https://github.com/CCI-MOC/oac-apps/blob/main/values/oac-prod-infra/oac-prod-workload0/cluster-certificates.yaml)
            * additional component configuration
