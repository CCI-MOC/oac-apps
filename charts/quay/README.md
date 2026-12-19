<!-- Chart values documentation: docs/contributing/chart-values-documentation.md -->

# quay

Install Red Hat Quay as a registry for the compliant clusters

Red Hat Quay runs on compliant hubs as a registry the clusters can pull from
without reaching the Internet (MOC-issues #812). It is off by default: the
ApplicationSet is gated on a compliant hub, and `enabled` gates it again. Quay
is a large install -- an operator, a registry, two PostgreSQL instances and
Clair -- and should not arrive on a hub by accident.

The chart lives in `charts/quay`. It is off unless a hub's values enable it,
and the ApplicationSet that carries it is gated on the hub being marked
compliant, so nothing appears on a hub that has not asked twice.

## What it builds

12 components, but the operator manages eight: the registry itself, its
Postgres, Redis and cache, Clair and Clair's Postgres, the Route and its
TLS. Object storage, monitoring, mirroring and the autoscaler are
unmanaged, each for a reason given in `values.yaml`. Monitoring is the one
to know: managed, the operator blocks the rollout and no registry appears.

Quay on OpenShift is an operator, not an appliance. Everything but the image
blobs runs as pods on the cluster, so it consumes existing capacity rather
than needing its own hardware.

## Enabling it on a new hub

The order matters. Reversed, the registry will not start.

1. **A Keycloak client**, in `CCI-MOC/moc-keycloak`. Follow `client_quay.tf`.
   Its redirect URI must be `https://<hostname>/oauth2/mocsso/callback`.
2. **Its secret in Secrets Manager.** The name has to match
   `cluster/*/keycloak-oidc*`, because that is the only prefix
   moc-keycloak's GitHub Actions role may write (`rw_secret_prefixes` in
   `moc-aws`). A name outside it fails the apply with
   `AccessDeniedException` on `CreateSecret` *after* the Keycloak client has
   already been created, leaving that repo's main red. The plan job does not
   catch this, because the permission only bites on apply.
3. **A guardrails entry** so the namespace can reach object storage; see
   below.
4. **`values/<hub>/local-cluster/quay.yaml`** with `enabled: true` and the
   `oidc` block. Set `oidc.enabled` last, in its own change: turning it on
   before the secret exists renders a config whose client secret cannot be
   resolved.

## Object storage

Deliberately unmanaged. The operator's managed `objectstorage` component
installs ODF/NooBaa, which these clusters do not run. Instead a COSI
`BucketClaim` takes a bucket on the FlashBlade and External Secrets renders
the credentials into Quay's config bundle, the same chain `audit-logging`
and `acm-observability` use for Loki and Thanos.

Quay wants its S3 key inside `config.yaml` rather than in a separate secret,
so the config bundle is what the ExternalSecret writes. No key is committed,
and rotating the `BucketAccess` rewrites the bundle.

**`FEATURE_PROXY_STORAGE` is on and should stay on.** By default Quay answers
a blob download with a redirect to a pre-signed object storage URL, and here
that URL names the object storage proxy Service's pinned ClusterIP, which
only resolves and routes inside a cluster. A client anywhere else follows the
redirect and times out. Pushes are unaffected, because blob uploads go
through `quay-app` already, so the symptom is a registry that accepts images
and cannot serve them. With the flag on, Quay streams blobs itself; the cost
is that the traffic crosses `quay-app` rather than going straight to storage.

## Guardrails

The namespace needs an entry in `namespace-guardrails-app`'s values,
alongside `openshift-logging` and `open-cluster-management-observability` on
the `allow-ingress-object-store-clients` policy. Without it the registry
cannot reach the bucket at all: `quay-app` fails its storage check with
`context deadline exceeded` and crash-loops, having never logged a refusal,
because a default-deny drops the packet rather than rejecting it.

## The hostname

Set `registry.hostname`. Left empty the operator derives one from the
registry name, its own Route suffix and the namespace, which on
compliant-dev-infra produced `moc-quay-quay-quay.apps...`.

Anything under a cluster's `.apps` domain resolves on the wildcard and is
covered by the wildcard certificate, so a short name needs no DNS record and
no certificate work. Choose it before anything pins an image: changing it
later is one line here and invalidates every reference.

## Authentication

`AUTHENTICATION_TYPE: OIDC` against MOC SSO, with `FEATURE_DIRECT_LOGIN:
false` so there is no local login form.

Quay cannot delegate to a cluster's own OAuth the way the ACS console can.
Its `AUTHENTICATION_TYPE` enum is `Database, LDAP, JWT, Keystone, OIDC,
AppToken`, with no OpenShift mode, which is why a Keycloak client is needed
rather than a redirect annotation on a ServiceAccount. It does ship a named
`rhsso` OIDC service, so Keycloak is a first-class target.

The block name is fixed at `MOCSSO_LOGIN_CONFIG` rather than made
configurable. Quay derives its callback path from it, so it has to agree with
the redirect URI registered in Keycloak, and a value would let the two drift
and fail only at login with nothing obviously wrong in either repo.

**There are no superusers, and that is the decision.** Settled on MOC-issues
#846. Everyone who logs in gets their own namespace and can push to it,
organizations are managed by their owners, and nobody can act registry-wide.
Superuser in Quay is all-or-nothing, so on a registry inside a compliance
boundary such an account would be worth more than anything it protects; a
registry that has no such account cannot have it taken. The cost is real and
accepted: no global view of usage, no deleting another user's content, no
superuser-only maintenance. A unit test pins the absence, so adding one later
is a visible decision rather than a drift. The `groups` claim is emitted by the
client regardless, so group-driven team membership inside an organization
stays available without anyone being an administrator.

**Who may have an account is not settled here, and not with
`FEATURE_INVITE_ONLY_USER_CREATION`.** Authenticating someone is not the same
as giving them a namespace: today every member of the realm who reaches the
registry gets an account on first login, which inside a compliance boundary
means arbitrary realm members storing arbitrary images in it.

Quay's invite-only flag cannot close that gap on this deployment, as schwesig
established on #364. `can_create_user` requires an invite keyed on the e-mail
address; first-time OIDC login calls that same function and refuses when it
returns false; and the only endpoint that creates an e-mail invite,
`InviteTeamMember`, is `@show_if(features.MAILING)`. This chart configures no
mail, and declares no superusers, so turning the flag on would admit nobody
ever again -- including anyone with a valid MOC SSO login.

The gate belongs at Keycloak instead: restrict the Quay OIDC client to an
authorized group, so SSO says both who you are and that you belong, as is
already done for ACS with `open-accelerator-admins`. That leaves Quay's
ordinary user creation alone and needs no mail server. Tracked separately.

## When MOC SSO is unreachable

Pulls and pushes keep working. The registry issues its own tokens, verified on
compliant-dev-infra 2026-12-06:

```
$ curl -sI https://registry.apps.<hub>/v2/
HTTP/1.1 401 UNAUTHORIZED
www-authenticate: Bearer realm="https://registry.apps.<hub>/v2/auth", ...
```

That realm is Quay's own, not Keycloak's, and robot credentials live in Quay's
database. So a Keycloak outage stops people signing in to the web UI and the
API, and stops nothing that a cluster does. Image pulls by workloads, pushes
by CI robots and Clair all carry on.

This is why there is no break-glass local account, and why removing the
bootstrap `quayadmin` cost nothing. The failure that would need one -- a
registry that cannot serve images because the identity provider is down -- is
not a failure this topology has. If an SSO outage ever does need to be waited
out with administrative access, the honest fix is to restore Keycloak, not to
keep a standing local superuser on a compliance registry for the purpose.

Worth knowing: robot credentials are *not* reproduced by a rebuild (see what
the chart cannot create, below), so the thing that survives an SSO outage is
the thing a rebuild destroys.

## Clair

On, because #812 names container scanning as part of what makes Quay useful
for compliance. Worth questioning on any hub that also runs ACS: Scanner V4
already indexes every image those clusters run, centrally, so this is a
second scanner rather than the first.

## What the chart cannot create

Organizations, teams, robot accounts and repository visibility all live in
Quay's own database, not in the `QuayRegistry` CR. None of them is
reproduced by a rebuild, so they have to be done by hand and written down.
What compliant-dev-infra has, as a worked example:

- An organization, `compliant-moc`. Named for the boundary, so a production
  registry cannot be mistaken for it.
- A team in it, `pushers`, with the **Creator** role. Creator matters: a
  `member` team cannot create repositories, so a push to a repository that
  does not exist yet fails with a 401 that is really a permissions problem.
  Creator lets the robot create on first push and become admin of what it
  creates, which avoids hand-making a repository for every image.
- A robot in that team, `compliant-moc+pusher`. Its token is what
  `oc image mirror` authenticates with.

A human account cannot be used for this. Quay's "Generate Encrypted
Password", which is how a person would normally get CLI credentials,
re-authenticates against a local password, and an OIDC-only account does not
have one. Robots are the only way in for a client that cannot do a browser
redirect, which is also why they are the right shape for CI.

Mirror with `oc image mirror` rather than pulling and pushing: it goes
registry to registry, and `--filter-by-os='.*' --keep-manifest-list` is
required or it silently copies nothing and reports success. Preserving the
manifest list matters because images here are pinned by digest elsewhere;
flattening to one architecture changes the digest and breaks the pins.

## Tearing it down

Deleting the Argo Application without the `resources-finalizer` annotation
orphans everything, and a later Application adopts it — which hides whether
the chart can build from nothing. Add the finalizer first if a clean rebuild
is what you want.

Expect one deadlock. If the `BucketClaim` is removed before the
`BucketAccess`, COSI cannot revoke access against a claim that no longer
exists, and the `BucketAccess` sits in Terminating on
`cosi.objectstorage.k8s.io/bucketaccess-protection` indefinitely. Nothing
else proceeds: no credentials secret is written, so the config bundle never
builds and Argo waits on a resource that will not become healthy. Clearing
the finalizer by hand releases it. Note that doing so skips the revoke, so
the old access grant may linger on the array against a bucket that no longer
exists.

## Where the pieces live

| What | Where |
| --- | --- |
| This chart | `charts/quay` |
| Hub values | `values/<hub>/local-cluster/quay.yaml` |
| ApplicationSet | `applicationsets/templates/hub/hub-components-compliance.yaml` |
| Guardrails entry | `values/<hub>/local-cluster/namespace-guardrails-app.yaml` |
| Keycloak client | `CCI-MOC/moc-keycloak`, `client_quay.tf` |
| Secret prefix policy | `CCI-MOC/moc-aws`, `rw_secret_prefixes` in `main.tf` |

Related: MOC-issues #812 (the registry), #846 (SSO), #780 (the images we
build and where they live).

## Values

### Installation

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| enabled | bool | `false` | Whether to deploy Quay on this hub. Off by default because Quay is a large install and the ApplicationSet is gated separately. |
| namespace | string | `"quay"` | Namespace where the Quay operator and registry are installed. |
| namespaceLabels | object | See the individual settings below. | Quay ships ServiceMonitors written for platform monitoring, so the platform Prometheus must be allowed to read this namespace or the metrics are collected nowhere (MOC-issues #834). |
| namespaceLabels."openshift.io/cluster-monitoring" | string | `"true"` | Allow the platform Prometheus to read this namespace so Quay's ServiceMonitors are scraped. |
| operatorgroup.targetNamespaces | bool | `true` | Whether the OperatorGroup targets only its own namespace, matching Quay's namespace-scoped install. |
| subscription | object | See the individual settings below. | quay-operator 5.0.0 on the stable-5.0 channel declares features.operators.openshift.io/fips-compliant=true, which is what MOC-issues #812 asks for. It also declares disconnected and proxy-aware. |
| subscription.channel | string | `"stable-5.0"` | OLM channel for the Quay operator; stable-5.0 is the FIPS-compliant 5.0 line. |
| subscription.name | string | `"quay-operator"` | Name of the Quay operator Subscription. |
| subscription.source | string | `"redhat-operators"` | OLM catalog source that provides the Quay operator. |
| subscription.sourceNamespace | string | `"openshift-marketplace"` | Namespace containing the catalog source. |
| subscription.installPlanApproval | string | `"Automatic"` | Whether OLM installs operator upgrades automatically or waits for approval. |

### Registry

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| registry | object | See the individual settings below. | The Quay registry instance, its storage, identity provider, and operator-managed components. |
| registry.name | string | `"moc-quay"` | Name of the Quay registry and prefix for the resources the operator creates. |
| registry.storage | object | See the individual settings below. | Object storage is deliberately unmanaged. The operator's managed objectstorage component wants ODF/NooBaa, which this cluster does not run; instead Quay is pointed at the FlashBlade through the in-cluster object-storage-proxy, the same S3 endpoint LokiStack and ACM observability already use. |
| registry.storage.bucketClassName | string | `"fb-bucket"` | COSI BucketClass used to provision the registry's object-storage bucket. |
| registry.storage.bucketAccessClassName | string | `"fb-access-rw"` | COSI BucketAccessClass used to request access to that bucket. |
| registry.storage.configBundleSecret | string | `"quay-config-bundle"` | The config bundle the operator reads. Built by External Secrets from the credentials COSI writes, so no key is ever committed. |
| registry.storage.port | int | `443` | Quay's RadosGWStorage driver speaks plain S3 against a named host, which is what the proxy serves. The endpoint's certificate comes from letsencrypt-prod-dns01, so it is publicly trusted and Quay needs no extra CA. |
| registry.storage.isSecure | bool | `true` | Whether Quay connects to object storage over TLS. |
| registry.storage.storagePath | string | `"/quay"` | Object-storage path prefix where Quay stores registry blobs. |
| registry.hostname | string | `""` | The hostname Quay serves on, and the host the operator gives its Route. Empty means the operator derives one, which is how you end up with moc-quay-quay-quay.apps...: the registry name, the component suffix the operator appends, and the namespace, all of which happen to contain "quay". Setting this is cosmetic but it is a name people type for years. Anything under the cluster's .apps domain resolves on the wildcard and is covered by the wildcard certificate, so a short name needs no DNS or TLS work. |
| registry.createPrivateRepoOnPush | bool | `true` | Whether a repository created by a push starts private. Quay's default is true; left unset this chart keeps it, so nothing changes for a registry that has not asked.  Setting it false suits a registry whose whole job is letting clusters pull without reaching the Internet: no pull secret has to be wired into every consuming chart, and repinning an image at this registry becomes a one-line change rather than a credential to distribute and rotate. What it gives up is that anything pushed is readable by anyone who can reach the registry, so the network boundary is doing the access control -- here that is the management VPN and an internal address. A registry on a different footing should leave this alone and wire up read-only robots. |
| registry.featureProxyStorage | bool | `true` | Serve blob downloads through Quay instead of redirecting clients to a pre-signed object-storage URL. On by default here because the redirect cannot work in this topology: the S3 endpoint is the object-storage-proxy Service's pinned ClusterIP, which only resolves and routes inside a cluster. A client outside one follows the redirect and times out against 172.30.0.53. Pushes are unaffected -- those go through Quay already -- so the symptom is a registry that accepts images and cannot serve them. The cost is that blob traffic crosses quay-app rather than going straight to storage, so it is CPU and bandwidth on those pods. |
| registry.oidc | object | See the individual settings below. | Log in through MOC SSO instead of local accounts (MOC-issues #846).  Off by default: it needs a Keycloak client to exist first, and a cluster that has not got one would render a config Quay refuses to start with.  No SUPER_USERS is declared, and as of MOC-issues #846 that is the decision rather than an open question. Everyone who logs in gets their own namespace and can push to it, organizations are managed by their owners, and nobody can act registry-wide. On a registry inside a compliance boundary that is the stronger position: superuser in Quay is all-or-nothing, so the account would be worth more than anything it protects, and a registry with no such account cannot have it taken. The cost is real and accepted -- no global view of usage, no deleting another user's content, no superuser-only maintenance. Adding superusers later changes this file and nothing else, and a unit test pins the absence so that stays a visible choice. |
| registry.oidc.enabled | bool | `false` | Whether Quay authenticates through MOC SSO (Keycloak) instead of local accounts. |
| registry.oidc.issuer | string | `""` | The realm's issuer URL, with the trailing slash Quay expects. |
| registry.oidc.clientSecretRemoteKey | string | `""` | Secrets Manager key holding {client_id, client_secret}, written by the client in CCI-MOC/moc-keycloak. |
| registry.oidc.clientSecretStore | string | `"aws-secrets-manager"` | The ClusterSecretStore that reads Secrets Manager. |
| registry.featureUserInitialize | bool | `false` | Bootstrap only, and off. With no users in the database Quay's /api/v1/user/initialize creates the first account and hands back a token, which is the only way in without a browser. It refuses as soon as any user exists, so it cannot be used twice, but it has no business being on in a steady state. Turn it on to make the first account, then turn it off in the same values file. The end state for a registry these clusters depend on is Keycloak, not local accounts. |
| registry.components | object | See the individual settings below. | Every component is listed, including the ones left managed. The operator does not fill in what the list omits -- an absent component is reported "not managed by the operator" and nothing is deployed for it -- so a short list silently produces a registry with no database and no route. |
| registry.components.quay | bool | `true` | The registry, its database, its cache and its route. Managed means the operator sizes and upgrades them; taking any over means owning a Postgres major-version upgrade by hand. |
| registry.components.postgres | bool | `true` | Whether the operator manages the registry's PostgreSQL database. |
| registry.components.redis | bool | `true` | Whether the operator manages the registry's Redis cache. |
| registry.components.route | bool | `true` | Whether the operator creates and manages the registry's OpenShift Route. |
| registry.components.cache | bool | `true` | The operator adds this one itself if the list omits it, which shows up as permanent Argo drift on a resource nobody has touched. Declared so git and the cluster agree. |
| registry.components.tls | bool | `true` | Managed TLS gives the Route the operator's own generated certificate. This cluster has cert-manager and a Let's Encrypt issuer, so a publicly trusted certificate through the config bundle is a sensible follow-up, but it is not what blocks a working registry. |
| registry.components.clair | bool | `true` | Clair is the container scanner MOC-issues #812 calls out. It duplicates some of what ACS Scanner V4 already does centrally, so this is a deliberate choice rather than a default worth keeping unexamined. |
| registry.components.clairpostgres | bool | `true` | Whether the operator manages Clair's PostgreSQL database. |
| registry.components.objectstorage | bool | `false` | Object storage is the FlashBlade's, reached through the in-cluster proxy. Managed would make the operator install ODF/NooBaa. |
| registry.components.mirror | bool | `false` | Nothing mirrors into this registry yet. |
| registry.components.horizontalpodautoscaler | bool | `false` | Load is a handful of pulls, not a reason to autoscale. |
| registry.components.monitoring | bool | `false` | Off, and not by preference. Quay's monitoring component requires the operator to be installed in AllNamespaces mode; this chart gives the operator its own namespace, as every other operator chart here does. With both set the operator refuses the whole rollout with RolloutBlocked, "monitoring is only supported in AllNamespaces mode", and no registry is ever created. Quay's metrics can be scraped later with a ServiceMonitor of our own. |
| registry.overrides | object | `{}` | Overrides for individual operator-managed components, keyed as in components. Each value is that QuayRegistry component's overrides: resources, replicas and so on. The operator leaves its two databases without requests and limits, which fails the compliance rule resource-requests-limits-in-deployment. |
