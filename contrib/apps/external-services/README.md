# External services

A dedicated hub runs MaaS state itself. This app is the alternative, where one
site holds it instead: the cluster labelled `ai-grid/external-services=true`. These services are demo stand-ins for
ones the user owns in production. See
[external services](../../../docs/external-services/README.md).

```sh
oc label managedcluster site-a ai-grid/external-services=true
oc apply -f contrib/apps/external-services/application.yaml
```

No root ApplicationSet generates this app, so a hub that runs MaaS state itself
carries no external-services Placement.

The `external-services` ApplicationSet installs these on the labelled
cluster, reusing each component's chart or overlay:

| Component | From |
|---|---|
| External Secrets Operator | `contrib/charts/external-secrets` |
| `maas-db` primary | `contrib/charts/maas-db`, `mode=primary`, without its ServiceExport |
| Keycloak | `contrib/apps/external-services/keycloak`, which layers `contrib/apps/keycloak/overlays/site` without the hub's public-URL Policy |
| Limitador's Redis | `contrib/charts/limitador-redis`, without its ServiceExport |

The hub Policies here give this cluster its Keycloak public URL and `maas-api`'s
database connection, both read from this cluster's own Route and Secrets. The
`external-services-ingress-ca-view` ApplicationSet creates a ManagedClusterView
of this cluster's `openshift-config-managed/default-ingress-cert` in its hub
namespace, from which `rhoai-ingress-clusters` delivers the Keycloak CA to every
MaaS site. The
tenant Policy (`apps/rhoai/hub`) finds Keycloak on this cluster through its
console-URL cluster claim.

One gap stays open. The `rhoai-ingress-clusters` Policy also templates the
tenant OIDC client secret from `maas-db/keycloak-secrets` on the hub. In this
topology that Secret lives on the labelled site instead. Until the gap closes,
the sites still receive this cluster's Keycloak CA, but not the tenant OIDC
client secret.

The label selects this cluster through Argo CD's cluster Secret, which ACM never
removes a label from, and the ApplicationSet preserves what it installed, so
removing the label deletes nothing. Moving this cluster means moving its database.

Label one cluster, normally also an AI Grid site with role `ingress` or
`combined`. Other ingress sites don't get a read replica or database
credentials yet: both are copied from Secrets on the hub, where a dedicated
hub has none.
