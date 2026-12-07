# quay

Red Hat Quay as a registry the compliant clusters can pull from without
reaching the Internet (MOC-issues #812). It runs on a hub, keeps image
layers on the FlashBlade through the in-cluster object storage proxy, and
authenticates against MOC SSO.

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
