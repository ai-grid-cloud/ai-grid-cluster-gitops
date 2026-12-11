# Cluster config

Cluster-level configuration managed separately from the workload apps under
`apps/`. The `apps` ApplicationSet discovers `cluster-config/application.yaml`,
which deploys the fleet-wide `cluster-config` ApplicationSet.

## Deployment

> **Warning:** Audit
> [00-group.yaml](../contrib/apps/cluster-admins/manifests/00-group.yaml) in
> your fork before applying the cluster-admins Application. Every listed
> username receives OpenShift cluster-admin and Argo CD administrator access
> on the hub. The supplied manifest carries the maintainers' working list.
> Keep only your intended administrators.

Commit and push the reviewed list before applying the Application by hand:
its sync grants access as soon as the revision is pushed. Bootstrap itself
deploys no admin group on either profile, so you make this audit only when
you opt in through the cluster-admins Application. The OCM-managed
`cluster-admins` Group has separate membership.

Both bootstrap profiles include `cluster-config/application.yaml`: the standard
root discovers it and the dedicated-hub root lists it explicitly. After the
tracked Git revision is updated, the root creates the `cluster-config`
Application, which deploys the ApplicationSet in `cluster-config/hub`.

On an existing hub with OpenShift GitOps installed, you can also bootstrap the
tracked Application directly, without adding it to the root generator:

```sh
HUB_CONTEXT='<hub-context>'
oc --context "$HUB_CONTEXT" apply -f cluster-config/application.yaml
```

Argo CD then reconciles the ApplicationSet from Git. It generates chart
Applications once ACM cluster registration supplies Argo cluster Secrets with
`apps.open-cluster-management.io/acm-cluster=true`.

`hubResources.enabled` controls the resources rendered by the chart; it does
not create or deploy an Application. The ApplicationSet sets this Helm
parameter to `true` for a cluster whose registration has `local-cluster=true`
and `false` for other selected clusters. This parameter overrides the shared
value in `values.yaml`, so no manual value change is needed for a dedicated hub.
The `helm template ... --set hubResources.enabled=true` example below previews
the hub resources locally; it does not deploy them.

## Cluster admins

Two owners, two groups:

- The `cluster-admins` Group is managed by OCM on the hub. Git no longer
  declares it, so Argo CD self-healing never overwrites OCM's member list.
  Its members hold Argo CD admin through the OpenShift GitOps operator's
  default RBAC policy.
- The `ai-grid-admins` Group and its
  `cluster-admin-ai-grid-admins` ClusterRoleBinding are deployment
  configuration, not grid infrastructure, and live in the opt-in
  [contrib/apps/cluster-admins](../contrib/apps/cluster-admins) application:
  excluded from contrib discovery, applied by hand, carrying the maintainers'
  working member list. Members still hold Argo CD admin through
  `spec.rbac.policy` in `apps/gitops-config/manifests/argocd.yaml`, which
  stays core.

The hub uses Argo CD's in-cluster destination so the controller's
ServiceAccount, rather than the ACM addon ServiceAccount, applies the
hub-only ACM resources.

## Submariner gateway nodes

The `submariner-gateway-nodes` policy is distributed to every cluster in the
global cluster set. On each cluster, it discovers Nodes whose only role is
`worker` and enforces the `submariner.io/gateway` label. New and replacement
worker Nodes are therefore labeled without cluster-specific Node names in Git.
The policy lives in its own namespace so its `ManagedClusterSetBinding` can be
named `global`, as required by ACM, without colliding with the existing binding
in `openshift-gitops`.
Submariner is configured for two gateways because cross-cluster connectivity
is required by the shared database and model-serving topology. Each managed
cluster therefore needs at least two pure worker Nodes.
The `acm-submariner` ApplicationSet deploys the add-on and configuration on
every managed cluster. On ROSA, the gateways use a load-balancer Service
instead of node ports.

### Adding or removing an admin

Edit `contrib/apps/cluster-admins/manifests/00-group.yaml` in your fork and
commit. The application is hand-applied and syncs automatically (prune and
self-heal are enabled), so membership follows the commit on the next sync:

- Adding a username to the Group grants cluster-admin and Argo CD admin.
- Removing a username revokes both. OCM administrators on `cluster-admins`
  are unaffected either way.

For the pruning-safe hand-over from the previous in-chart rendering, see the
[contrib app's README](../contrib/apps/cluster-admins/README.md#hand-over-from-cluster-config).

The chart is stored in this repository at [`chart/`](chart/); the Application
uses the same multi-source pattern as the OSAC apps (chart path plus a
`values` ref for the value file).

### Migration and pruning

The bootstrap `apps` ApplicationSet discovers `application.yaml` by file path.
When its generated Application is renamed from `cluster-admins` to
`cluster-config`, `cluster-admins` no longer matches any generator output.
The ApplicationSet uses `applicationsSync: sync` and
`preserveResourcesOnDeletion: false`, so its controller prunes the stale
Application. The fleet-wide `cluster-config` ApplicationSet uses the same
pruning policy for Applications that no longer match an ACM managed cluster.

Generated Application names include the cluster name and a short hash. Each
selected cluster therefore receives exactly one generated Application, with
no duplicate names.

The chart's Submariner gateway policy is hub-only ACM state. The
`hubResources.enabled` parameter is true only for the hub. All current chart
templates are gated by this parameter, so spokes render no resources.

### Constraints

- The rendered resources live in a namespace the chart creates itself
  (`submariner-gateway-nodes`). `spec.destination.namespace` is only there
  to satisfy the ApplicationSet template, so nothing renders into
  `openshift-gitops`.

### Validation

Local:

```sh
helm lint cluster-config/chart -f cluster-config/values.yaml
helm template cluster-config/chart -f cluster-config/values.yaml
helm template cluster-config/chart -f cluster-config/values.yaml \
  --set hubResources.enabled=true
```

Live: after pushing, the `apps` ApplicationSet updates the `cluster-config`
Application, and the fleet ApplicationSet creates one Application for each
ACM managed cluster. Confirm the generated Applications:

```sh
kubectl -n openshift-gitops get applications \
  -l argocd.argoproj.io/application-set-name=cluster-config
oc -n openshift-gitops get application cluster-config
```

The admin Group and its binding belong to the contrib application. Verify
them with the commands in
[contrib/apps/cluster-admins/README.md](../contrib/apps/cluster-admins/README.md#verify).
