# Hardware Inventory and Configuration

## Hardware Inventory

The MOC is currently in a transitional state when it comes to its hardware inventory. Previously, the bulk of the hardware was inventoried in ESI. ESI is now in the process of being decommissioned - *without* a new hardware inventory in place. As a temporary workaround, we manually maintain an [inventory file of hardware  in `oac-infra`](https://github.com/CCI-MOC/oac-infra/blob/main/docs/hardware-and-network-configuration.md). The current recommendation is to avoid the use of ESI nodes.

|    Inventory    |  Resource Class  |                                                               |
| --------------- | ---------------- | ------------------------------------------------------------- |
| Manual          | `R4PAC10` Nodes  | `FC430s` and `FC830s` taken out of ESI                        |
| Manual          | `R440s`          | new hardware currently unused due to initial misconfiguration |
| Manual          | `H100s`          |                                                               |
| ESI             | `A100s`          |                                                               |
| ESI             | `FC430s`         | used by OAC dev environment                                   |
| ESI             | `FC830s`         | used by OAC dev environment                                   |

## Hardware Configuration (non-ESI nodes)

### Network Configuration

This section assumes that a [network has already been reserved](network-inventory-and-configuration.md#network-inventory).

Currently network configuration is accomplished through a combination of `CCI-MOC` repositories (which record configurations and applies them through playbooks) and direct sysadmin requests. The `CCI-MOC` repository used is  [`ansible-switches`](https://github.com/CCI-MOC/ansible-switches/) repository. Configure the networking for node ports by modifying the appropriate interface within [`host_vars`](https://github.com/CCI-MOC/ansible-switches/tree/main/host_vars). For example [`MOC-R4PAC10-SW-TORS-A/interfaces.yaml`](https://github.com/CCI-MOC/ansible-switches/blob/main/host_vars/MOC-R4PAC10-SW-TORS-A/interfaces.yaml) has the following entry:

```
  twentyFiveGigE 1/6/4:
    description: "U25-S3-P1 OAC Prod 1"
    state: "up"
    mtu: 9216
    portmode: "access"
    untagged: 216
    stp:
      edgeport: true
      bpduguard: true
```

Once changes are merged to the `ansible-switches` repository, a sysadmin runs a playbook to apply these changes.

### Boot Configuration

We currently boot our hardware through the [`boot-image.yaml`](https://github.com/CCI-MOC/open-accelerator-infra/blob/main/infra/boot-image.yaml) playbook in the [`open-acclerator-infra` repository](https://github.com/CCI-MOC/open-accelerator-infra). This playbook uses the virtual media support of the BMC to attach an http-hosted disk image as a virtual CD-ROM device, and configures the node to perform a one-time boot on that device. Running this playbook requires your hardware to be added to [`inventory/00hosts.yaml`](https://github.com/CCI-MOC/open-accelerator-infra/blob/main/infra/inventory/00hosts.yaml) in the [open-accelerator-infra](https://github.com/CCI-MOC/open-accelerator-infra) repository; the entry for the `prod-workload0` cluster is as follows:

```
        oac_prod_workload0:
          vars:
            cluster: oac-prod-workload0
            bmc_type: idrac
          children:
            oac_prod_workload0_compute:
              vars:
                boot_image_url: "http://10.2.0.82/boot/prod-workload0-agent-discovery.iso"
                bm_management: bmc
              hosts:
                oac-prod-workload0-compute-0:
                  node_name: MOC-R4PAC10U29-S3
                  bmc_addr: 10.2.13.152
                  mac_addr: 24:8a:07:1e:85:f4
                  resource_class: fc830
                oac-prod-workload0-compute-1:
                  node_name: MOC-R4PAC10U27-S3
                  bmc_addr: 10.2.13.142
                  mac_addr: 24:8a:07:1e:85:a4
                  resource_class: fc830
                oac-prod-workload0-compute-2:
                  node_name: MOC-R4PAC10U25-S3
                  bmc_addr: 10.2.13.132
                  mac_addr: 24:8a:07:1e:34:a6
                  resource_class: fc830
            oac_prod_workload0_gpu:
              vars:
                boot_image_url: "http://10.2.0.82/boot/prod-workload0-agent-discovery.iso"
                bm_management: openstack
                bmc_type: lenovo
              hosts:
                oac-prod-workload0-gpu-0:
                  node_name: MOC-R4PCC02U10
                  bmc_addr: 10.2.19.110
                oac-prod-workload0-gpu-1:
                  node_name: MOC-R4PCC04U09
                  bmc_addr: 10.2.20.109
                oac-prod-workload0-gpu-2:
                  node_name: MOC-R4PCC04U11
                  bmc_addr: 10.2.20.111
```

Afterwards, you can boot the desired nodes. For example, the following command boots nodes in the `oac_prod_workload0_gpu` group:

```
  $ ansible-playbook boot-image.yaml -l oac_prod_workload0_gpu
```
