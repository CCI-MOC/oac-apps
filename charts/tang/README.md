<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# tang

Tang servers for NBDE, one per node, each on a local volume and its own address

Independent Tang servers, one per node. Each keeps its keys on its node's
root disk (a local volume at /var/lib/tang), so it depends on no storage
backend and runs only on that node; a node down takes down one server, and
clients bound to more than one (SSS, t=1) still unlock.

Plain Deployments of Red Hat's tang image, not the NBDE (tang) operator: the
operator in the catalog is alpha, does not claim FIPS, pins images by tag,
and cannot place a server on a node or give it a fixed address.

## Values

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| image | string | `"registry.redhat.io/rhel9/tang@sha256:4c000b9ac6ca17ec3111a6ffd885327ca151b1c93eb93c378bfe8c7011741fca"` | registry.redhat.io/rhel9/tang 9.9-1796244901, by its manifest list digest (catalog.redhat.com lists newer builds). |
| servers | list | `[]` | One entry per server:   name: of its Deployment, Service, claim and volume   node: the node (kubernetes.io/hostname) whose disk holds its keys   ip:   the address MetalLB announces for it; Tang answers on port 80 there.         It must be in one of the cluster's MetalLB pools         (values/<cluster>/metallb.yaml). |
