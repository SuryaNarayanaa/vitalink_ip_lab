# CI/CD workflow

```mermaid
flowchart TD
    Change["Push or pull request"] --> Paths{"Changed paths"}
    Paths -->|backend| BackendCI["Backend CI: install, OpenAPI lint, audit, build, Jest coverage"]
    Paths -->|frontend| FlutterCI["Flutter CI: pub get, analyze, test"]
    Paths -->|docs or contract sources| DocsCI["Docs CI: route/entity/link checks, OpenAPI, Mermaid, Structurizr, MkDocs"]
    Change --> APK["Compile APK on other branches"]
    Change --> Web["Main/manual Flutter web build"]
    BackendCI -->|main backend/deploy change| EC2["EC2 CD over SSH"]
    EC2 --> Deploy["Blue-green deploy inactive slot"]
    Deploy --> Ready{"/health/ready = 200?"}
    Ready -- Yes --> Complete["Keep new active slot"]
    Ready -- No --> Rollback["deploy.sh rollback"]
    Web --> WebDocs["Run source parity and strict MkDocs build"]
    WebDocs --> Combined["Publish Flutter site with MkDocs under /docs/"]
    Change --> Private["Main push triggers private Android build"]
    Private --> Download["Signed APK in private GitHub Releases"]
```

## Existing application gates

| Workflow | Trigger | Gates/output |
| --- | --- | --- |
| Backend CI | Backend push/PR | Reject tracked uploads, OpenAPI lint, production and full-tree dependency audits at high/critical severity, TypeScript build, Jest coverage |
| Backend CD | Main backend/deploy changes or manual | Repeats build/tests, SSH deploy, readiness check, automatic rollback attempt |
| Frontend CI | Frontend push/PR/manual | Flutter 3.44.8 dependency restore, analyze, tests |
| Build APK | Every push/manual | Main forwards the source SHA to the private workflow. Other refs compile without uploading |
| Web/Docs Pages | Main/manual | Flutter 3.44.8 web build plus validated MkDocs build, one combined Pages artifact (GitHub Pages `build_type: workflow`) |
| Documentation CI | Docs and source-of-truth changes | Contract parity, links, OpenAPI, Mermaid (Puppeteer no-sandbox config), Structurizr, strict MkDocs build |

## Android test downloads

Sign in to GitHub in the phone browser with access to the [private builds repository](https://github.com/SuryaNarayanaa/vitalink-android-builds), then bookmark [VitaLink.apk](https://github.com/SuryaNarayanaa/vitalink-android-builds/releases/latest/download/VitaLink.apk). Open the downloaded package and confirm installation. Updates require the same signing certificate and a compatible version code.

Each main push updates `source.sha` in the private repository through the `android-trigger` environment. Its `ANDROID_TRIGGER_KEY` is a write deploy key for that repository, available only to main. The private workflow builds when this file changes and verifies the source against public main before building and publishing. Newer builds cancel earlier ones. Use Run workflow in the private repository to rebuild the same commit. The public job confirms the handoff only. Check private Actions for compilation and release status. The five Android secrets below are also configured in the private repository. The three remaining public APK artifacts were deleted on 2026-12-19.

## Required CI secrets

The existing `vitalinkwebapp` Vercel project also builds directly from its GitHub integration, outside these Actions workflows. Production tracks `main`; the dashboard installs Flutter 3.44.8, builds `frontend`, publishes `build/web`, and compiles the Cloud Run API origin. It does not wait for the Actions gates above. No Vercel token was added to GitHub secrets. See the [Vercel runbook](../operations/deployment-runbook.md#vercel-web-deployments-from-github).

| Secret | Used by | Purpose |
| --- | --- | --- |
| `GOOGLE_SERVICES_JSON` | Build APK | Firebase Android `google-services.json` contents |
| `ANDROID_KEYSTORE_BASE64` | Build APK | Base64-encoded upload keystore (`.jks`) |
| `ANDROID_KEYSTORE_PASSWORD` | Build APK | Keystore password written to `key.properties` |
| `ANDROID_KEY_PASSWORD` | Build APK | Key password written to `key.properties` |
| `ANDROID_KEY_ALIAS` | Build APK | Key alias written to `key.properties` |
| `EC2_HOST` | Backend CD (production env) | SSH target host |
| `EC2_USER` | Backend CD (production env) | SSH username |
| `EC2_SSH_KEY` | Backend CD (production env) | SSH private key |

Backend CD skips the SSH deploy steps cleanly when any of `EC2_HOST`, `EC2_USER`, or `EC2_SSH_KEY` is unset, so missing production credentials do not fail the workflow.

Backend CI and CD build/test jobs use Node 24, matching the shared Docker image and the locked Firebase Admin dependency's Node >=22 requirement. The standalone `backend/compose.yaml` path is operated manually through the [Atlas Docker runbook](../operations/backend-docker-runbook.md); backend CD continues to target the EC2 blue-green stack.

## Backend dependency audit policy

Run `npm run audit:dependencies` from `backend/` to reproduce the Backend CI gate. It first runs `npm audit --omit=dev --audit-level=high` without exceptions. A successful production audit is followed by the pinned `audit-ci` full-tree audit with `backend/audit-ci.json`. Registry errors fail the gate. Moderate findings remain visible and do not block, matching the previous high/critical threshold.

The only temporary exception is [GHSA-vfj7-8cjw-p6xm](https://github.com/advisories/GHSA-vfj7-8cjw-p6xm), unpatched stack exhaustion in `braces` as of 2026-10-11. The configuration enumerates the reviewed development-tool paths through Jest, nodemon, and tsc-alias, including their hoisted transitive dependencies. It does not allowlist entire modules or other advisory IDs. Unknown paths, other high/critical advisories, and high/critical production findings still fail. Every exception expires at **2026-11-10 00:00 UTC**; after that instant the advisory blocks CI again. See [ADR-0013](../decisions/0013-time-limited-development-audit-exception.md).

`nodemon` is a development dependency and is absent from the production-only Docker dependency installation. Review upstream patches before the deadline, regenerate the lockfile with compatible fixes, and remove the exception once the full audit passes without it. Extending the exception requires a fresh risk review and an explicit configuration change; there is no automatic renewal.

The 2026-10-28 lockfile refresh addresses the production audit failure in run `40561306997`: body-parser 2.4.0, follow-redirects 1.16.2, multer 2.5.0 and Zod 4.6.7 replace affected versions. It also updates qs to 6.17.0, ip-address to 10.7.5 and development-only undici to 7.30.1. These versions fit the existing dependency ranges; the audit thresholds and temporary development-only exception remain unchanged. Use `npm ci` before reproducing the gate so validation uses the committed lockfile.

## Release limitations

- Backend CD runs `git reset --hard origin/main` on the remote deployment checkout by design; it assumes `/opt/vitalink` is a dedicated deploy clone.
- The deploy preflight validates the JWT secret but readiness is responsible for the broader required-environment inventory.
- Migrations are not automatically executed by backend CD. Operators must follow the migration order in the deployment runbook.
- No source-backed approval gate, canary traffic policy, database backup gate, artifact signing/attestation, or post-deploy authenticated clinical smoke suite is present.


## Runtime property catalogue check

Frontend CI runs both `python3 ../scripts/properties/sync.py --check` and `python3 ../scripts/properties/locales.py --check` after dependency installation. The workflow triggers for frontend code, `backend/src/config/app-properties.defaults.json`, `backend/src/config/localized-copy.json`, and property/localization scripts. These checks verify identical property defaults, generated Dart maps, static property-key references, ARB key/placeholder/glossary parity across all locales, and synchronized server notification templates before Flutter analysis and tests.
