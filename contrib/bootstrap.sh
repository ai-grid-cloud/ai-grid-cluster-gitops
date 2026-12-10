#!/usr/bin/env bash
# Installs the contrib layer: the demo stand-ins and external services.
# Run after bootstrap.sh, which installs the GitOps operator and the core
# root. external-services is NOT installed here: it is the alternative,
# site-hosted topology, applied by hand on a labelled-site fleet. See
# contrib/README.md.
set -Eeuo pipefail

profile="${BOOTSTRAP_PROFILE:-}"
case "$profile" in
  ""|dedicated-hub) ;;
  *) echo "ERROR: unknown BOOTSTRAP_PROFILE ${profile}." >&2; exit 1 ;;
esac

root="contrib/applicationset.yaml"
if [ "${profile}" = "dedicated-hub" ]; then
  root="contrib/applicationset-dedicated-hub.yaml"
fi

oc apply -f "${root}"
