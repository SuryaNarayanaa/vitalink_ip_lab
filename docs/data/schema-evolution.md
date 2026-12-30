# Schema evolution and migrations

Mongoose schema declarations are the current model source of truth. Existing MongoDB documents are not automatically rewritten when a TypeScript default changes, so compatibility and explicit migrations matter.

The tested backend uses Mongoose 9.13.5. Atlas retains its standard model definitions and migration commands below.

## Fresh Firestore demo

The [GCP demo decision](../decisions/0023-firestore-demo.md) applies only to the named `vitalink` Enterprise database in `eur3`. No Atlas export, sync or backfill is part of this procedure. Operator tools set the reviewed URI and ignore local dotenv configuration. Use the developer identity with data and index management permissions. Never paste access tokens into logs. Run from the repository root in Bash after installing backend dependencies.

```bash
npm run build --prefix backend
gcloud auth print-access-token | node scripts/gcp/firestore-indexes.cjs --create
gcloud auth print-access-token | node scripts/gcp/firestore-indexes.cjs
```

Create missing indexes with one request per index, then check the result. Empty collections without indexes may be absent from the collection listing. On a fresh database run these steps once before serving traffic. Choose a private credentials path outside the repository. The seed refuses existing data and never overwrites a file.

```bash
umask 077
demo="$HOME/vitalink-firestore-demo.json"
gcloud auth print-access-token | node scripts/gcp/firestore-constraints.cjs
gcloud auth print-access-token | node scripts/gcp/firestore-demo.cjs "$demo"
gcloud auth print-access-token | node scripts/gcp/firestore-smoke.cjs "$demo"
```

The rehearsal creates temporary synthetic records and removes its own IDs. The seed transaction creates a demo hospital, configuration, three administrator policies and three users with profiles. The doctor and assigned patient have fictional numbers with preverified fixture state. The administrator must enroll an authenticator and change the temporary password. Never reuse these fixtures in a clinical environment.

Store the exact URI from `backend/src/config/firestore.ts` in a new `vitalink-MONGO_URI` version. Change only the GCP deployment pin. Runtime OIDC uses the Cloud Run identity with index auto-creation disabled. Check the serving revision, startup log `firestore.indexes_verified` and public web probes before running `node scripts/gcp/firestore-smoke.cjs "$demo" --live`. The smoke check exercises doctor and patient read paths, rotates tokens and logs out, creating session and audit history. Use the legacy auth backfills only on MongoDB deployments. Startup checks index definitions, not imported field values.

## Tracked migration commands

| Command | Script | Purpose/notes from source |
| --- | --- | --- |
| `migrate:assigned-doctor-ids` | `migrateAssignedDoctorIds.ts` | Normalize patient assignments to doctor `User._id` |
| `migrate:patient-hospital-ids` | `backfillPatientHospitalIds.ts` | Backfill tenant ownership; supports dry run and `--execute` |
| `migrate:inr-critical-flags` | `migrateInrCriticalFlags.ts` | Materialize INR critical flags |
| `migrate:auth-schema-defaults` | `migrateAuthSchemaDefaults.ts` | Required exact-match security generations and auth indexes; documented as idempotent |
| `migrate:doctor-update-notifications` | `migrateDoctorChangeEventsToNotifications.ts` | Convert legacy doctor change events into notifications |
| `migrate:file-assets` | `backfillFileAssets.ts` | Build/attach tenant file metadata; dry-run by default, `--execute` writes |
| `migrate:device-tokens` | `migrateDeviceTokenOwnership.ts` | Enforce one current owner per physical FCM token |
| `migrate:admin-rbac-v2` | `migrateAdminRbacV2.ts` | Seed fixed V2 policies and translate legacy permissions transactionally |

Production variants use the compiled `:prod` npm scripts. `purge:patient-files` is an irreversible, separately authorized operational workflow, not a normal migration.

## Safe change workflow

1. Back up or establish a verified restore point; the repository cannot perform or prove this step.
2. Deploy code compatible with both old and new shapes where rolling deployment requires it.
3. Run the migration in dry-run mode when supported and retain its summary.
4. Apply against the intended environment once, from the active application image or a controlled job.
5. Verify matched/modified/skipped/failed counts, uniqueness/index state, tenant ownership, and representative records.
6. Run authentication, clinical, file, notification, and administrator smoke checks affected by the migration.
7. Remove legacy compatibility only in a later release after every environment is verified.

## Required deployment ordering

- Run `migrateAuthSchemaDefaults` before relying on login, OTP, administrator MFA, or exact security-generation predicates after upgrading legacy data.
- Complete patient hospital and assigned-doctor backfills before relying on strict tenant/assignment enforcement for legacy records.
- Complete file-asset and device-token migrations before enabling their stricter ownership paths for an existing deployment.
- Complete the RBAC V2 migration before depending on persisted administrator capability policy.

The exact per-environment sequence depends on existing schema state and is an operator decision. No deployment workflow automatically runs these scripts.

## Rollback posture

Application rollback does not automatically reverse a data migration. A migration that adds compatible fields can usually remain in place while code rolls back; destructive or semantic rewrites require a separately designed reverse/restore plan. The checked-in scripts do not collectively provide a universal database rollback mechanism.

## Event-scoped audit rollout

New audit rows carry immutable scope where the writer has reliable event context. Tenant queries require an exact `event_hospital_id` match, including when filtering by actor. Actor transfers cannot move older events between tenants. Platform readers retain access to unscoped rows. Successful tenant administrative mutations use their authorized request scope; hospital management uses the affected hospital. Administrator transfers retain the source hospital as event scope and record the resulting resource hospital separately. New tenant administrator creation uses the server-returned hospital identity. Authentication writers snapshot the actor's persisted profile when writing the event. Failed administrative attempts without verified resource scope remain platform-only.

Deploy all audit writers and readers together and ensure the new `{ event_hospital_id: 1, createdAt: -1, _id: -1 }` index exists. Do not infer historical scope from current profiles. This change deliberately leaves old rows unscoped; a future evidence-backed migration needs independent historical records and separate review. Rolling back to membership-based readers would restore the original disclosure risk.


## Runtime presentation properties

AppProperties and BrandAsset are additive collections with string primary keys and MongoDB's built-in unique `_id` index. No existing hospital, user or clinical records are rewritten. Public reads are read-only; first management access lazily creates `_id=global`. Publish operations use a version-conditioned update and retain at most 20 history entries; a 256 KiB override-map limit bounds the embedded history below MongoDB's document limit. Deploy the backend/catalogue before the first supporting Flutter release. Reverting the client does not delete properties or public images. Published-property rollback is an explicit new revision, separate from application rollback.

## Localization persistence

`User.preferred_locale`, embedded `HealthLog.symptom_codes`, and `Notification.data.template_key` (with template arguments) are additive optional fields requiring no database backfill or new indexes. Accounts without `preferred_locale` default to English (`en`). Legacy side-effect logs without `symptom_codes` and older notifications without `template_key` continue to display their stored descriptions/text verbatim. Deploy the backend before releasing Flutter clients that call `PUT /api/v1/auth/me/language` or submit `symptom_codes`; rolling back the frontend leaves stored fields compatible and intact.
