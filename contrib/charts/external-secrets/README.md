# External Secrets Operator

This chart renders the Red Hat build of External Secrets Operator, installed
cluster-wide in the `external-secrets-operator` namespace. The Application in
`contrib/apps/external-secrets/application.yaml` installs it on the hub.
The operator generates and synchronizes Secrets from GitOps-managed
definitions, without storing plaintext Secret values in Git.

Consumers can use `ExternalSecret` resources with generator references. The
Keycloak app uses the Password generator to create its database and application
Secrets once.
