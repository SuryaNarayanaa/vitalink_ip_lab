# 0018. Private Android test releases

- Status: Accepted
- Date: 2026-12-19

## Context

Testers need a permanent phone download URL with GitHub authentication. The application repository is public and its Actions artifacts are available to signed-in readers.

## Decision

Publish signed APKs from a private builds repository using its own release access and the existing signing identity. Check main on a schedule and support manual builds. Keep public compile checks without uploading packages.

## Consequences

Access follows private repository membership. Each release has a unique version code and a stable asset name. Polling consumes runner minutes and adds delay. A failed build leaves the previous release available. See [Android test downloads](../architecture/ci-cd.md#android-test-downloads).
