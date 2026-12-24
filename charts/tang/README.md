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

## Servers on se-core

| Server | Clients use | Address | Node |
|--------|-------------|---------|------|
| tang-u17 | tang1.se.massopen.cloud | 10.20.35.20 | moc-r440-u17 |
| tang-u21 | tang2.se.massopen.cloud | 10.20.35.21 | moc-r440-u21 |
| tang-u36 | tang3.se.massopen.cloud | 10.20.35.22 | moc-r440-u36 |

The clients are se-prod-hub's own nodes (root and etcd disks on the control
plane, root and LVM Storage disks on the workers) and the Agent nodes of its
hosted clusters. Each needs only one of the three servers to unlock (SSS,
t=1). Their install configuration pins each server's thumbprint in two places:
`tang_servers` in oac-infra's `hub-images/group_vars/se-prod-hub/vars.yml` for
the hub, and `rootDiskEncryption` in `hosted-clusters/se-prod-hub/values.yaml`
for the hosted clusters.

## Key backups

Each server's keys are backed up to AWS Secrets Manager (us-east-1) as
`cluster/se-core/tang/<server>`. The secret is one JSON object that maps file
name to file contents. It covers every `*.jwk` file in `/var/db/tang`, including
the hidden `.*.jwk` keys that a rotation leaves behind.

Tang's protection is that a client's disk unlocks only where it can reach the
servers. Whoever holds these keys can unlock a client's disk anywhere, for
example a disk pulled from a node or one that was retired without being
wiped. Treat read access to the secrets like access to LUKS passphrases.

Nothing backs the keys up automatically. Back up by hand every time a server's
keys change: after a rotation, after pruning old keys, and after a new server
generates its first keys.

### Back up

Make sure you are authenticated to se-core and to AWS.

```bash
for s in tang-u17 tang-u21 tang-u36; do
  keys=$(for f in $(oc exec -n tang deploy/$s -- ls -A /var/db/tang | grep '\.jwk$'); do
      oc exec -n tang deploy/$s -- cat "/var/db/tang/$f" | jq -Rs --arg f "$f" '{($f): .}'
    done | jq -s 'add // {}')
  if [ "$(jq length <<<"$keys")" -gt 0 ]; then
    aws secretsmanager put-secret-value --region us-east-1 \
      --secret-id "cluster/se-core/tang/$s" --secret-string "$keys" >/dev/null \
      && echo "$s: backed up $(jq -r 'keys | join(" ")' <<<"$keys")"
  else
    echo "$s: read no keys, backed up nothing" >&2
  fi
done
unset keys
```

For a new server, whose secret doesn't exist yet, use
`aws secretsmanager create-secret --name ...` in place of `put-secret-value`.

### Check the backup

Each secret must list the same files as its server:

```bash
for s in tang-u17 tang-u21 tang-u36; do
  diff <(oc exec -n tang deploy/$s -- ls -A /var/db/tang | grep '\.jwk$' | sort) \
       <(aws secretsmanager get-secret-value --region us-east-1 \
           --secret-id "cluster/se-core/tang/$s" --query SecretString --output text \
         | jq -r 'keys[]' | sort) \
    && echo "$s: backup matches"
done
```

## Values

### Configuration

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| image | string | `"registry.redhat.io/rhel9/tang@sha256:4c000b9ac6ca17ec3111a6ffd885327ca151b1c93eb93c378bfe8c7011741fca"` | registry.redhat.io/rhel9/tang 9.9-1796244901, by its manifest list digest (catalog.redhat.com lists newer builds). |
| servers | list | `[]` | One entry per server:   name: of its Deployment, Service, claim and volume   node: the node (kubernetes.io/hostname) whose disk holds its keys   ip:   the address MetalLB announces for it; Tang answers on port 80 there.         It must be in one of the cluster's MetalLB pools         (values/<cluster>/metallb.yaml). |
