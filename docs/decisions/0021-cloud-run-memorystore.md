# ADR-0021: Cloud Run connectivity to Memorystore

## Status

Accepted on 2026-12-30 for the GCP deployment. See the [rollout log](../operations/gcp-setup-and-troubleshooting-log.md) for live results.

## Context

The API shares rate limits, stream tickets, notification jobs, pub/sub and reminder locks through Redis. A passing HTTP readiness check alone does not prove the Redis route works. Cloud Run instances can start before Direct VPC egress is available.

## Options considered

- Keep the external Redis endpoint on both platforms.
- Provision a Serverless VPC Access connector.
- Use Direct VPC egress for the GCP service and keep Render configurable independently.

## Decision

Use the third option. The Secret Manager deployment pins the Redis version, attaches the regional default subnet and routes private ranges through it. Memorystore uses direct peering. The API must receive a Redis PONG before starting workers, scheduling reminders or accepting requests when `REDIS_REQUIRED_ON_STARTUP=true`. Retry within the existing startup probe window. Other environments keep the optional startup behavior.

## Consequences

The prior revision and secret remain available for rollback. During a switch, old and new Redis stores have independent counters, tickets, pub/sub and locks. Avoid splitting traffic, check outstanding notifications and reconcile against the MongoDB outbox. Render and GCP using different Redis stores do not coordinate schedulers, even if both use the same MongoDB database. Keep only one production scheduler active for shared data.

Basic tier is a single instance. The provisioned instance has no TLS or Redis AUTH enabled. Network reachability therefore matters. Review isolation and encryption before clinical use. A successful startup check does not monitor later outages or prevent eviction.

## References

- [Google Cloud Direct VPC egress](https://docs.cloud.google.com/run/docs/configuring/vpc-direct-vpc)
- [GCP deployment manual](../operations/gcp-deployment-manual.md)
