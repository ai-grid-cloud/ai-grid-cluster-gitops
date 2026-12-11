# Contrib

This directory holds the components a supported install does not need, because the environment provides their services itself: `keycloak`, `maas-db`, `limitador-redis`, `external-secrets` and `external-services`.

Each of them is a demo stand-in: a component that works, but only replaces a service a production environment must provide on its own. Keycloak stands in for the identity provider, `maas-db` for the database, `limitador-redis` for Redis. `external-secrets` generates the secrets they need. `external-services` bundles the four for a site-hosted install, the second option in "Two ways to install the MaaS state" below. See `docs/external-services/README.md` for the full mapping between stand-ins and the requirements they fulfill.

## Layout

* `contrib/apps/` holds the Applications (the Argo CD install units) and, for components without a Helm chart, the manifest directories those Applications install. `contrib/apps/cluster-admins` is the opt-in admin-grants app: excluded from root discovery, applied by hand.
* `contrib/charts/` holds the components converted to Helm charts.

Each component also has a wrapper Application at `contrib/apps/<name>/application.yaml`. A wrapper is a small Application that only points Argo CD at the component's real payload. Every wrapper keeps its Application's original name, so other repositories can keep selecting components by file path.

## Two ways to install the MaaS state

MaaS, the model-serving stack, keeps its shared state in Keycloak, the database and Redis. A fleet must pick exactly one of two places for that state, on the hub or on one site:

1. Hub-side: run `contrib/bootstrap.sh` after `bootstrap.sh`. The `contrib-apps` root ApplicationSet then installs the four components on the hub, plus the `limitador` app. That app's Policy creates the Redis objects on every remote gateway site, meaning a site labelled `ai-grid/role=ingress` or `ai-grid/role=combined`.
2. Site-hosted: apply `contrib/apps/external-services/application.yaml` by hand on the hub. `external-services` then installs the four components on the site labelled `ai-grid/external-services=true` instead.

Do not combine the two. Both install the same components, so a fleet that runs both gets two databases, two identity providers and two Redis instances.

## Profiles

`contrib/bootstrap.sh` honors `BOOTSTRAP_PROFILE`, like `bootstrap.sh`:

* With the default profile, `contrib/bootstrap.sh` applies `contrib/applicationset.yaml`. The `limitador-redis` chart renders the Redis Secret, the Limitador storage and the ServiceExport.
* With the `dedicated-hub` profile, `contrib/bootstrap.sh` applies `contrib/applicationset-dedicated-hub.yaml`. No site workloads run on the hub, so the Redis Secret and the Limitador storage do not render. Only the ServiceExport does.
