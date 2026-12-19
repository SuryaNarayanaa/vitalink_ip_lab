# 0019. Trigger private Android builds on main pushes

- Status: Accepted
- Date: 2026-12-19
- Supersedes the scheduling decision in [0018](0018-private-android-downloads.md)

## Context

Scheduled checks delay testing and consume private runner minutes even when no source changes.

## Decision

Forward the main commit ID through a push to the private repository. Restrict the environment to main and use a dedicated repository deploy key. Keep signing and publication in the private workflow.

## Consequences

No scheduled checks run. The key grants write access to the builds repository, so protect changes to main and revoke the key if compromised. For recovery, dispatch the private workflow manually.
