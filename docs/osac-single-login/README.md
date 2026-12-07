# OSAC single-login (hub federation + BFF hub OAuth)

Owns the **deploy-time** half of [OSAC-8173](https://redhat.atlassian.net/browse/OSAC-8173):
hub OAuth federation and the OAuthClient / secret the **AI Grid provider-console BFF**
uses for silent hub login.

Hub OAuth runtime (PKCE, `/api/v1/hub-auth`, `/oauth/callback`, Perses hub token) lives in
[ai-grid-provider-console](https://github.com/ai-grid-cloud/ai-grid-provider-console).
The OSAC UI proxy stays plugin-agnostic (forwards the Keycloak token only); see
[osac#2765](https://github.com/osac-project/osac/pull/2765) and
[rawagner’s review](https://github.com/osac-project/osac/pull/2765#issuecomment-7377517234).

```text
AI Grid hub (.46 / ACM)              Console namespace (often OSAC mgmt)
─────────────────────────            ──────────────────────────────────
IdP osac + OAuthClient               Secret ai-grid-hub-oauth
ai-grid-proxy                        (key: clientSecret)
redirect: …/oauth/callback             ↑
        │                              │
        └──── bff-hub-oauth-config ────┘ bff-hub-oauth-secret
                     │
              Helm: console.hubOAuth.* / HUB_OAUTH_*
```

## Scripts

All under `scripts/osac-single-login/`. Hub access: `HUB_KUBECONFIG` (or `KUBECONFIG`).
Keycloak namespace: `KEYCLOAK_NS` (default `keycloak`; labs often `maas-db`).

| Script | Purpose |
|--------|---------|
| `hub-federation.sh` | Hub IdP, CRB, optional `ai-grid-proxy` OAuthClient |
| `verify-hub-federation.sh` | Checks IdP / binding / BFF callback on OAuthClient |
| `bff-hub-oauth-config.sh` | Emit `HUB_OAUTH_*` env from live hub state |
| `bff-hub-oauth-secret.sh` | Apply Secret for `console.hubOAuth.existingSecret` |
| `grids-config.sh` / `grids-secret.sh` | Deprecated wrappers → BFF scripts (no `osac-ui-grids`) |

### Lab (stand-in realm on the hub)

1. Enable `apps/keycloak/components/osac-federation` on the hub Keycloak overlay (or apply
   `realm-osac.yaml` once `Secret/ai-grid-hub-federation` exists).
2. Deploy the provider console (needs `ClusterRole/ai-grid-provider-admin`).
3. Federate with the **BFF** callback host:

```bash
export HUB_KUBECONFIG=/path/to/hub.kubeconfig
export KEYCLOAK_NS=keycloak   # or maas-db
export OSAC_PROXY_REDIRECTS="https://ai-grid-provider-console-ai-grid.apps.example.com/oauth/callback"
./scripts/osac-single-login/hub-federation.sh
./scripts/osac-single-login/verify-hub-federation.sh
```

### Production (real OSAC realm)

Hand off trust into the hub `openshift-config` namespace, then:

```bash
export OSAC_ISSUER=https://keycloak.example.com/realms/osac
# Secret osac-federation (clientSecret) + ConfigMap osac-federation-ca (ca.crt) already on hub
OSAC_ISSUER=$OSAC_ISSUER \
OSAC_PROXY_REDIRECTS="https://ai-grid-provider-console-ai-grid.apps.example.com/oauth/callback" \
  ./scripts/osac-single-login/hub-federation.sh
```

### Hand hub OAuth secret to the BFF

```bash
BFF_OUT=/tmp/bff-hub-oauth.env ./scripts/osac-single-login/bff-hub-oauth-config.sh

BFF_OUT=/tmp/bff-hub-oauth.env \
CONSOLE_KUBECONFIG=/path/to/console.kubeconfig \
CONSOLE_NAMESPACE=ai-grid \
  ./scripts/osac-single-login/bff-hub-oauth-secret.sh
```

Never commit `/tmp/bff-hub-oauth.env` (contains the OAuthClient secret).

### Provider-console Helm values

```yaml
console:
  hubOAuth:
    url: https://oauth-openshift.apps.example.com
    clientId: ai-grid-proxy
    existingSecret: ai-grid-hub-oauth
    existingSecretKey: clientSecret
    idp: osac
    redirectUrl: https://ai-grid-provider-console-ai-grid.apps.example.com/oauth/callback
    returnDefault: https://osac-ui.example.com/ai-grid   # OSAC plugin path after login
```

kube-auth-proxy must `skip-auth` `/oauth/callback` (chart default). The OSAC plugin proxy
reaches authenticated APIs on Service `:8080`; the browser hits the Route for the callback.

## Related

- BFF hubauth: ai-grid-provider-console (`bff/internal/hubauth`)
- OSAC proxy: forwards Keycloak only (osac#2765; no `/api/grids`)
- Realm import: `apps/keycloak/components/osac-federation/`
