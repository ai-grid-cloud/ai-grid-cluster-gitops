# Limitador

The `limitador` app points every remote site's Limitador, the rate-limiting service, at the Redis instance that runs on the hub. All sites then count requests against the same rate-limit counters.

The `limitador-redis` component runs Redis and the local Limitador storage configuration on the hub. This app deploys the remote half of that setup to each gateway site, meaning a site labelled `ai-grid/role=ingress` or `ai-grid/role=combined`. The `rhoai-limitador-redis` Policy creates three objects on each selected site:

* The `limitador-redis` namespace, which the Submariner `ServiceImport` (the object that brings the hub's Redis into the site) needs.
* The `kuadrant-system/limitador-redis` Secret, which holds the Redis address.
* The `Limitador/limitador` custom resource, which points the site's Limitador at that address:

```text
redis://limitador-redis-master.limitador-redis.svc.clusterset.local:6379
```

The Placement selects the remote sites with role `ingress` or `combined`, and skips two clusters. It skips the hub, so the `limitador-redis` Application stays the sole owner of the Redis and its local storage. It skips the `external-services` site, the labelled site from `contrib/README.md`, because that site runs its own Redis.

The app is named `limitador` for the component it configures, matching the other contrib apps. The `contrib-apps` root ApplicationSet installs it. The `external-services` bundle does not install this app on its own site.
