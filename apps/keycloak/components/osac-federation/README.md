# OSAC federation realm (stand-in)

`KeycloakRealmImport` for realm `osac` — the hub-side stand-in used when the AI Grid
hub federates OpenShift OAuth to Keycloak for [OSAC-8173](https://redhat.atlassian.net/browse/OSAC-8173)
single-login.

**Lab:** enable this component on the hub Keycloak overlay, then run
`scripts/osac-single-login/hub-federation.sh` (creates `Secret/ai-grid-hub-federation`
placeholders the import needs).

**Production:** skip this component; point the hub IdP at the real OSAC realm with
`OSAC_ISSUER=...` (see `docs/osac-single-login/README.md`).

Grid inventory for the OSAC UI (`Secret/osac-ui-grids`) is owned by
`scripts/osac-single-login/grids-*.sh`, not by `osac-installer`.
