#!/usr/bin/env bash
# Applies the OSAC UI proxy's grids.json (from ./grids-config.sh / bootstrap/38) as Secret
# osac-ui-grids on the OSAC management cluster. OSAC-8173's osac-ui chart mounts that Secret when
# ui.grids.existingSecret=osac-ui-grids — the osac-installer does not own grid inventory.
#
#   GRIDS_OUT=/tmp/grids.json \
#   OSAC_KUBECONFIG=/path/to/osac.kubeconfig \
#   OSAC_NAMESPACE=osac-devel \
#   ./grids-secret.sh
#
# Optional: OSAC_GRIDS_SECRET (default osac-ui-grids). The Secret key must be grids.json.
# Never commit GRIDS_OUT; it carries the hub OAuthClient clientSecret.
source "$(dirname "$0")/lib.sh"
[[ -n ${GRIDS_OUT:-} ]] || die "GRIDS_OUT is required: path to grids.json from ./grids-config.sh"
[[ -s $GRIDS_OUT ]] || die "$GRIDS_OUT missing or empty: run GRID_ID=... GRIDS_OUT=$GRIDS_OUT ./grids-config.sh first"
[[ -n ${OSAC_KUBECONFIG:-} ]] || die "OSAC_KUBECONFIG is required: kubeconfig for the OSAC management cluster (not the AI Grid hub)"
[[ -n ${OSAC_NAMESPACE:-} ]] || die "OSAC_NAMESPACE is required: namespace where osac-ui runs (e.g. osac-devel)"
secret=${OSAC_GRIDS_SECRET:-osac-ui-grids}
jq -e '.grids | type == "array" and length >= 1' "$GRIDS_OUT" >/dev/null \
  || die "$GRIDS_OUT must be a JSON object with a non-empty grids array"
# Validate each entry the OSAC UI proxy requires (id + idp non-empty); do not print secrets.
jq -e '
  .grids
  | all(
      (.id | type == "string" and length > 0)
      and (.hubURL | type == "string" and startswith("https://"))
      and (.oauthURL | type == "string" and startswith("https://"))
      and (.clientID | type == "string" and length > 0)
      and (.clientSecret | type == "string" and length > 0)
      and (.idp | type == "string" and length > 0)
    )
' "$GRIDS_OUT" >/dev/null \
  || die "$GRIDS_OUT: every grid needs id, hubURL, oauthURL, clientID, clientSecret, and idp"
oc --kubeconfig "$OSAC_KUBECONFIG" -n "$OSAC_NAMESPACE" create secret generic "$secret" \
  --from-file=grids.json="$GRIDS_OUT" \
  --dry-run=client -o yaml | oc --kubeconfig "$OSAC_KUBECONFIG" apply -f - >/dev/null
n=$(jq '.grids | length' "$GRIDS_OUT")
log "Secret $secret applied in $OSAC_NAMESPACE ($n grid(s))"
log "Point OSAC UI at it: ui.grids.existingSecret=$secret (and leave ui.grids.config.grids empty)"
log "Callback URIs on each hub OAuthClient must match https://<osac-ui-host>/api/grids/<id>/callback"
