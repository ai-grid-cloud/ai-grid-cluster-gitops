# Cluster admins

This app owns the `ai-grid-admins` Group and its `cluster-admin-ai-grid-admins` ClusterRoleBinding: the Git-owned half of hub administration. Members of the Group hold cluster-admin through the binding, and Argo CD admin through `spec.rbac.policy` in `apps/gitops-config/manifests/argocd.yaml`, which stays core.

It is excluded from contrib discovery, so `contrib/bootstrap.sh` never applies it. Installing the demo services must not grant anyone cluster-admin. Apply it by hand on a hub that wants it:

```sh
oc apply -f contrib/apps/cluster-admins/application.yaml
```

The Application syncs automatically with prune and self-heal enabled, so committed membership edits reach the hub on the next sync.

## Membership

Each deployment lists its own users in `manifests/00-group.yaml`. Upstream commits the repository maintainers' working list. A fork replaces the list with its own users, and the wrapper as committed reads the upstream repository, so run `scripts/set-tenant-repo.sh <your-fork>` to repoint it, together with every other Argo source, before the fork's commits reach the hub. Entries are Kubernetes usernames, and IdP-qualified names such as `user@domain` are valid. A member that has never authenticated is inert until its first login, but the Group and binding exist regardless.

[example-members.yaml](example-members.yaml) shows the shape. It sits outside the path the Application applies, so nothing it contains reaches a cluster.

## Hand-over from cluster-config

On a hub running an older revision, the Group and its binding are rendered by the core `cluster-config` release, through `hubResources.enabled` on the hub. The updated chart no longer contains them, so the next automated sync prunes both. Two orders work, both from a checkout of the updated revision.

With a short gap, the simple order:

1. The hub syncs the updated `cluster-config` ApplicationSet, which prunes the Group and binding.
2. Apply this Application by hand. The next sync recreates both from Git.

The first sync from this Application also resets the Group to the membership committed to `manifests/00-group.yaml`. A deployment lists its users there before applying, so the binding comes back with its members.

While the binding is absent, members of `ai-grid-admins` have no cluster-admin.

With no gap, strip the old release's tracking metadata first, before the hub syncs the updated revision. Inspect which marking the live objects carry, since Argo 2.10 and newer track by annotation and older installs track by label:

```sh
oc get group ai-grid-admins -o yaml | grep -E 'tracking-id|argoproj.io/instance'
```

Strip the tracking annotation on annotation-tracking installs, or the instance label on label-tracking installs:

```sh
oc annotate group ai-grid-admins argocd.argoproj.io/tracking-id-
oc annotate clusterrolebinding cluster-admin-ai-grid-admins argocd.argoproj.io/tracking-id-
# or, on label-tracking installs:
oc label group ai-grid-admins argocd.argoproj.io/instance-
oc label clusterrolebinding cluster-admin-ai-grid-admins argocd.argoproj.io/instance-
```

The two objects leave the release's tracked set, so the update's prune passes over them. Apply this Application afterwards, and its first sync adopts them.

Both manifests carry `argocd.argoproj.io/sync-options: Delete=false`, so removing this Application later deletes neither object.

## Verify

After the first sync, both objects exist and the Group lists the deployment's users:

```sh
oc get group ai-grid-admins
oc get clusterrolebinding cluster-admin-ai-grid-admins
```
