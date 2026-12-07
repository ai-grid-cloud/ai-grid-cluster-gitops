# OSAC single-login (hub federation + grids Secret)

Owns the **deploy-time** half of [OSAC-8173](https://redhat.atlassian.net/browse/OSAC-8173):
hub OAuth federation and the `grids.json` Secret the OSAC UI proxy mounts.

The **runtime** half (proxy routes, PKCE, Helm mount of `existingSecret`) stays in
[osac#2765](https://github.com/osac-project/osac/pull/2765). `osac-installer` does **not**
inline hub grid entries.

```text
AI Grid hub (.46 / ACM)              OSAC management cluster
─────────────────────────            ─────────────────────────
IdP osac + OAuthClient               Secret osac-ui-grids
ai-grid-proxy                        (key: grids.json)
realm-osac (lab) or OSAC_ISSUER        ↑
        │                              │
        └──── grids-config ────────────┘ grids-secret
                     │
              OSAC UI: ui.grids.existingSecret=osac-ui-grids
```

## Scripts

All under `scripts/osac-single-login/`. Hub access: `HUB_KUBECONFIG` (or `KUBECONFIG`).
Keycloak namespace: `KEYCLOAK_NS` (default `keycloak`; labs often `maas-db`).

| Script | Purpose |
|--------|---------|
| `hub-federation.sh` | Hub IdP, CRB, optional `ai-grid-proxy` OAuthClient |
| `verify-hub-federation.sh` | Checks IdP / binding / optional realm user |
| `grids-config.sh` | Emit `grids.json` from live hub state (`GRID_ID`, `GRIDS_OUT`) |
| `grids-secret.sh` | Apply that file as `Secret/osac-ui-grids` on OSAC |

### Lab (stand-in realm on the hub)

1. Enable `apps/keycloak/components/osac-federation` on the hub Keycloak overlay (or apply
   `realm-osac.yaml` once `Secret/ai-grid-hub-federation` exists).
2. Deploy the provider console (needs `ClusterRole/ai-grid-provider-admin`).
3. Federate:

```bash
export HUB_KUBECONFIG=/path/to/hub.kubeconfig
export KEYCLOAK_NS=keycloak   # or maas-db
export OSAC_PROXY_REDIRECTS="https://osac-ui.example.com/api/grids/my-hub/callback"
./scripts/osac-single-login/hub-federation.sh
./scripts/osac-single-login/verify-hub-federation.sh
```

### Production (real OSAC realm)

Hand off trust into the hub `openshift-config` namespace, then:

```bash
export OSAC_ISSUER=https://keycloak.example.com/realms/osac
# Secret osac-federation (clientSecret) + ConfigMap osac-federation-ca (ca.crt) already on hub
OSAC_ISSUER=$OSAC_ISSUER OSAC_PROXY_REDIRECTS="https://osac-ui.example.com/api/grids/my-hub/callback" \
  ./scripts/osac-single-login/hub-federation.sh
```

### Hand grids config to OSAC UI

```bash
GRID_ID=my-hub GRIDS_OUT=/tmp/grids.json ./scripts/osac-single-login/grids-config.sh

GRIDS_OUT=/tmp/grids.json \
OSAC_KUBECONFIG=/path/to/osac.kubeconfig \
OSAC_NAMESPACE=osac-devel \
  ./scripts/osac-single-login/grids-secret.sh
```

Never commit `/tmp/grids.json` (contains the OAuthClient secret).

### OSAC Helm values (osac#2765)

```yaml
ui:
  grids:
    existingSecret: osac-ui-grids
    # leave config.grids empty — this repo owns inventory
```

## Related

- Proxy contract: `osac-ui` README on OSAC-8173 / osac#2765
- Realm import: `apps/keycloak/components/osac-federation/`
