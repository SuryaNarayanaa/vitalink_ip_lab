# ADR-0023: Firestore Enterprise for the GCP demo

## Status

Accepted on 2026-12-30 for a fresh demonstration database. The [rollout log](../operations/gcp-setup-and-troubleshooting-log.md) records deployment evidence. Existing Atlas deployments retain their current database and indexes.

## Context

The GCP API needs a separate data set without copying any Atlas records. The named Firestore database supports the MongoDB protocol but rejected three partial unique indexes. Checks before an insert alone cannot prevent races between API instances.

## Options considered

- Keep both deployments on Atlas.
- Store each exclusive claim in a second collection and coordinate it with the resource in a transaction.
- Store an optional derived field on the resource and enforce uniqueness with a sparse index.

## Decision

Choose sparse unique indexes for the Firestore demo. Use the exact reviewed Firestore URI to select the schema and Google Cloud runtime OIDC. The regional host is explicitly allowlisted. Operator scripts use a short-lived developer access token via stdin against that host only. The runtime verifies declared indexes before listening. Provision them separately with the developer identity.

An active configuration stores a true marker. An invoice stores a composite hospital and month string. A pending MFA challenge stores its user ObjectId. Other records omit the corresponding field. A conditional challenge update derives its field from the resulting status in the same atomic pipeline. These internal fields are excluded from normal query projections.

## Consequences

The existing Atlas branch retains its original indexes. Firestore does not derive these fields itself. Raw writes, imports, bulk updates and new mutation paths must enforce the same rules. Directly loading historical records could bypass uniqueness. No in-place import or automatic synchronization is supported. The operator rehearsal and seed target an empty database only.

Rolling traffic back to an Atlas revision would expose a different dataset and invalidate Firestore sessions. Never split writes between these revisions. Treat rollback as a service and data decision. See [the fresh database runbook](../data/schema-evolution.md#fresh-firestore-demo).
