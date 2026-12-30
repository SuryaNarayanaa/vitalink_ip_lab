# ADR-0022: Serve Flutter Web separately on Cloud Run

## Status

Accepted on 2026-12-30. Supersedes only the Vercel API-origin choice in [ADR-0014](0014-vercel-github-web-deployments.md). Live verification is recorded in the [rollout log](../operations/gcp-setup-and-troubleshooting-log.md).

## Context

The same main branch must support both Vercel with Render and Google Cloud. The former rewrites same-origin API requests. The latter has a dedicated API service and an independent web runtime identity.

## Options considered

- Change the default Flutter API URL for every platform.
- Add a second reverse proxy for API traffic on Cloud Run.
- Use the existing Flutter build defines for the GCP origin and deploy a static site separately.

## Decision

Choose the separate static deployment. Cloud Build resolves the API origin and compiles it into Flutter. Unprivileged Nginx serves only the web assets on port 8080 as the dedicated web identity. API changes and web changes have independent triggers. Leave Vercel rewrites, Render configuration and mobile defaults intact.

## Consequences

Direct browser requests require publicly reachable Cloud Run services and the exact web origin in the API CORS allowlist. Public invocation does not grant an application session. The API still checks credentials, JWTs, roles and tenant scope. CORS controls browser access and does not replace these checks. API origin changes require rebuilding Flutter. The web image receives no backend secrets. A previous web revision can be restored independently.
