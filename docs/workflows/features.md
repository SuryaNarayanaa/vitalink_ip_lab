# Individual feature workflows

## Portal navigation and branding

The patient and doctor portals show the institute and hospital logos, page title and notification button at the top. On pages with enough scroll range, the header slides up in proportion to the downward scroll distance and returns as the user scrolls back up. Small direction changes are ignored. Pausing a drag holds the header in place. When scrolling ends, a partially visible header settles open or closed. Changing tabs restores it. Horizontal scrolling leaves the header in place. The bottom navigation stays visible.

Each portal tab retains an isolated primary scroll controller (`PortalTabs`): switching tabs preserves scroll position, and re-tapping the active tab smoothly returns to the top when scrolled (jumping under reduced motion) while keeping the doctor Reports tab refresh behavior intact. Both `PatientBottomNavBar` and `DoctorBottomNavBar` render through the shared `PortalBottomNav` floating dock with an animated sliding active capsule indicator. Unread notification counts morph badge width smoothly and roll digits vertically without blinking via `MotionBadge`, scaling cleanly out at zero.

The VitaLink heart emblem identifies the app on Android, iOS and the web. To regenerate the launcher icons and favicon from the two PNGs in `frontend/assets/icons/`, run `dart run flutter_launcher_icons` from `frontend/`.

Both the patient and doctor profile pages (`PatientProfilePage`, `DoctorProfilePage`, and shared tokens in `frontend/lib/core/widgets/common/profile_surface.dart`) use a neutral slate surface (`#F5F6FA`) paired with a single clinical indigo accent family (`#1E1B4B` monogram ink and `#4F46E5` / `#EEF2FF` accents aligned with the portal bottom-navigation chrome), a three-tier elevation and typographic hierarchy (`ProfileFocalCard` with a `#F8F9FC` inset clinical/roster metric well at top, elevated secondary clinical detail cards, and quieter `#FAFAFC` account utility cards), and an `Account` group (`Edit`/`Update Profile`, `Change password`, and separated `Logout`). On the patient profile, `Doctor updates` sits above personal contact details and account actions.

First-run post-login onboarding (`OnboardingPage` in `frontend/lib/features/onboarding/`) resolves the authenticated role from route arguments (`bool` legacy `isDoctor`, role string, or `OnboardingRole`) or persisted session state and renders a distinct three-step interactive tour for patients (INR target-range trend scrubber, daily dose confirmation with 7-day adherence strip, and report-sharing review pipeline) or doctors (triage filter queue highlighting pending reports, reviews due today, and dose log gaps without claiming proven missed doses, contextual INR sparkline review queue, and follow-up date scheduler). All onboarding visuals use lightweight checked-in clinical SVGs (`frontend/assets/onboarding/*.svg`) and bounded `CustomPainter` vector stroke draw-on / motion-along-path animations rather than raster illustrations, operate solely on synthetic local examples without network reads or writes, honor `AppMotion.reduce` reduced-motion settings, translate live across all six supported locales via `LanguagePicker` and `AppCopy`, and guard completion against double taps while persisting `markOnboardingCompleted()` prior to replacing the route with the authorized role home.

Outbound FCM push deliveries (`buildSafePushPayload` in `backend/src/services/notification-delivery.service.ts`) map each `NotificationType`, `DoctorChangeType`, report review outcome, and recipient role to an event-specific, PHI-free lock-screen title and body (for example, `"A patient uploaded their INR report."` for doctor report alerts, `"Your review date has been set."` when a clinician sets a review date, `"Your doctor added notes to your INR report."` for notes-only report updates, and `"Your doctor reviewed your INR report."` only when review is recorded), keeping `data` restricted to the opaque `notification_id`. Tapping an in-app notification in `NotificationCenterPage` or an Android push notification resolves the destination through `NotificationDestination` after authentication, active-account, and password-policy checks—routing patients directly to today's dose, the INR form, a specific reviewed report, current prescription, updated review date, or care instructions, and routing doctors directly to the relevant patient's Reports screen or patient chart.

## Password, OTP, TOTP, and session issuance

```mermaid
sequenceDiagram
    autonumber
    actor User
    participant App as Flutter app
    participant Auth as Auth controller
    participant DB as MongoDB
    participant Twilio as Twilio Verify

    User->>App: Submit login ID and password
    App->>Auth: POST /auth/login
    Auth->>DB: Load user/profile, check lockout, password, hospital, policy
    alt Doctor or patient phone verification required
        Auth->>Twilio: Start SMS verification
        Auth->>DB: Create OTP challenge bound to user, phone hash, profile and security version
        Auth-->>App: 202 OTP challenge
        App->>Auth: POST /auth/login/otp/verify
        Auth->>Twilio: Check code
        Auth->>DB: Mark phone verified and create AuthSession
    else Admin TOTP enabled
        Auth->>DB: Create TOTP login challenge
        Auth-->>App: 202 TOTP challenge
        App->>Auth: POST /auth/login/totp/verify
        Auth->>DB: Verify code, replay step, factor generation and challenge
        Auth->>DB: Create AuthSession
    else Admin enrollment required
        Auth->>DB: Create password-bound enrollment challenge
        Auth-->>App: 202 enrollment required
        App->>Auth: POST enrollment setup then activate
        Auth->>DB: Encrypt active TOTP secret and create AuthSession
    else No factor required
        Auth->>DB: Create AuthSession
    end
    Auth-->>App: Access token, opaque refresh token and session metadata
```

The Flutter OTP form uses `resend_available_at`, remaining attempts, and max resends from the challenge payload. Resend stays disabled during cooldown or after the resend budget is exhausted; verify is blocked when the challenge is expired or has no attempts left.

When login returns `TOTP_ENROLLMENT_REQUIRED`, the Flutter login page loads password-bound setup material (QR code and setup key) and activates the factor with the six-digit authenticator code before a session is issued. Challenge expiry and lockout return the administrator to the password form; an invalid authenticator code stays on the enrollment form.

## Patient home and dosage reads

Flutter loads the patient identity, care plan, monitoring cards, latest INR, chart, and today's server-calculated dosage status (`today_dose`) from one authenticated `GET /patient/profile?view=home` request. On the backend, `getPatientHome` fetches the tenant-scoped patient profile, patient account identity, single-day filtered today-taken match, and assigned doctor name/hospital in a single MongoDB aggregation after authentication, enforcing same-hospital doctor isolation and hydrating schema defaults without loading profile pictures, file references, or historical `taken_doses` arrays. Patient Home prioritizes daily actions at the top: `TodayDoseCard` lets patients record today's scheduled dose with explicit date/amount confirmation and transitions to a persistent `Recorded today` status without leaving Home, routine unread doctor updates render as an actionable contextual banner on Home (replacing repetitive unread-count modal dialogs while preserving urgent `SYSTEM_ANNOUNCEMENT` dialogs), and a direct `Update INR` shortcut sits beside the next review date and latest INR summary. The shell still refreshes unread counts and doctor update summaries independently. The full profile and report attachment views keep their existing requests. A report submission during a home load causes the repository to discard the old response and fetch the new state. Ending the session discards a pending home result.

Calendar and missed-dose reads select only the therapy start, weekly schedule and recorded doses. The missed-dose list follows the schedule in date order through yesterday in the clinical timezone. The calendar retains the full history from therapy start.

Similarly, `GET /doctors/patients` reuses the request-scoped `hospital_id` validated during authentication and loads assigned active patients, attention-window doses, minimal INR summary fields, and active patient `login_id` values in one MongoDB aggregation. Full patient profile (`GET /patient/profile`), doctor update summary (`GET /patient/doctor-updates/summary`), doctor profile (`GET /doctors/profile`), doctor patient detail and reports (`GET /doctors/patients/{op_num}`, `GET /doctors/patients/{op_num}/reports`), and `GET /auth/me` likewise combine their lookups into a single aggregation after authentication (with optional profile-picture URL signing executed concurrently via `Promise.all`), while global admin dashboard stats (`GET /statistics/admin`) aggregate doctor and patient totals, active counts, and 30-day counts in one `User` pass. Non-`/auth/` JSON `GET` responses of at least 1 KB are gzip-compressed when requested via `Accept-Encoding: gzip` (excluding SSE streams and strong-`ETag` responses).

## Patient INR report upload

The Update INR form auto-focuses the numeric INR field when opened directly (unless deep-linked to inspect a specific previous report), labels today's editable default test date with a `Today` badge, labels document upload as `Attach report (optional)`, supports keyboard `Done` submission, and rejects empty, non-decimal, zero, and values above 20 before `POST /patient/reports`, matching `reportSchema` (which accepts a finite positive number or positive decimal string up to 20, plus optional PDF, PNG, JPEG, or JPG `image/jpg` attachments up to 10 MB). After server confirmation, an inline confirmation banner displays the submitted INR value, test date, and `Awaiting doctor review` status, and Previous Reports cards show server-backed `Awaiting doctor review` or `Reviewed` pills (auto-expanding and scrolling to the matching report when opened from doctor-feedback notifications). Selected attachments display in a unified card with a PDF/image thumbnail preview, file size pill, and full-screen draft viewer; uploads interpolate live transfer progress (`onSendProgress`) alongside a unified submitting button state, and keep the INR value, test date, and attachment intact with an inline retry prompt if submission fails. While the soft keyboard is open, a docked accessory bar pins keyboard dismissal and the submit action above the keyboard. Previous INR report cards expand and collapse in place (`AnimatedSize` + synchronized fade and active border emphasis) without losing scroll position. On the patient dashboard, `InrHistoryTrend` pairs a live therapeutic status HUD (tabular INR readout, in/below/above-target pill, segmented steppers, and `Test details` sheet) with a continuous finger-tracking scrub overlay, magnetic active-point reticle, floating callout, and selection haptics (skipped under reduced motion). `POST /patient/health-logs` appends a new timestamped entry (`$push`) rather than overwriting prior entries, preserving longitudinal patient history and doctor feedback.

```mermaid
flowchart TD
    Select["Patient selects PDF or image and enters INR/test date"] --> Route["POST /patient/reports multipart field file"]
    Route --> Gate{"Active patient, hospital and feature access?"}
    Gate -- No --> Reject["Reject without storage write"]
    Gate -- Yes --> Validate["Validate size, declared MIME, magic bytes and metadata"]
    Validate --> Scan{"Malware scanning enabled?"}
    Scan -- Yes --> Scanner["External scanner must return clean=true"]
    Scanner --> Clean{"Clean?"}
    Clean -- No --> Reject
    Scan -- No --> Lease["Acquire patient file-operation lease"]
    Clean -- Yes --> Lease
    Lease --> Object["Write UUID-keyed object to S3-compatible bucket"]
    Object --> Asset["Create tenant-scoped FileAsset"]
    Asset --> Profile["Append INR history with file_asset_id and compatibility key"]
    Profile --> Success["Return created report"]
    Object -. later persistence failure .-> Compensate["Delete/retire object and asset"]
    Asset -. domain write failure .-> Compensate
```

## Dosage adherence and reminders

```mermaid
stateDiagram-v2
    [*] --> Scheduled
    Scheduled --> ReminderEligible: dosage due and active therapy
    ReminderEligible --> NotificationCreated: unique reminder key inserted
    NotificationCreated --> PushOutbox: delivery intent persisted
    PushOutbox --> Delivered: worker succeeds before validity deadline
    PushOutbox --> Retryable: transient provider or queue failure
    Retryable --> PushOutbox: backoff and recovery enqueue
    Retryable --> DeadLetter: max attempts reached
    ReminderEligible --> Skipped: duplicate, feature disabled, or recipient ineligible
    Scheduled --> Taken: patient records dosage
    Scheduled --> Missed: scheduled date passes without taken dose
    Missed --> Escalated: threshold within configured window reached
    Escalated --> NotificationCreated
```

Scheduled passes in `dosage.scheduler.ts` and `clinical-reminder.scheduler.ts` coordinate across replicas with a best-effort distributed Redis lock (falling back to local execution when Redis is unconfigured or unavailable) and set a 90-day `expires_at` TTL on created reminder notifications. `dosage.scheduler.ts` skips patients who have already recorded today's dose, and `clinical-reminder.scheduler.ts` skips missed-dose escalation when `therapy_start_date` is absent, aligning with the doctor attention overview. The shared `DoseHistoryCard` calendar anchors stationary weekday headers above a horizontally swipeable month `PageView` with bouncing boundary physics, dynamic animated row height, directional month title transitions, animated adherence counters and capsule progress bar, and tactile day selection (instant under reduced motion).

## Doctor review and care-plan update

```mermaid
flowchart LR
    Roster["GET assigned patients"] --> Detail["Open patient detail"]
    Detail --> Authz["Re-check assignment, hospital and account state"]
    Authz --> Reports["View report history and temporary file URL"]
    Authz --> Dosage["Update weekly dosage"]
    Authz --> Instructions["Update care instructions"]
    Authz --> Review["Update next review date"]
    Authz --> Reassign["Reassign to eligible same-hospital doctor"]
    Reports --> Event["Persist doctor update/notification"]
    Dosage --> Event
    Instructions --> Event
    Review --> Event
    Reassign --> Event
    Event --> Patient["Patient reads update through REST, SSE, or optional push"]
```

On the doctor patient overview, a scroll-interpolated `SliverPersistentHeader` condenses into a frosted top toolbar with a compact attention-filter count pill that appears only after the top filter control scrolls offscreen; searching automatically covers all assigned patients regardless of the active attention filter and restores the prior filter when cleared. Opening a patient morphs both the patient avatar (`PatientAvatarHero`) and name (`PatientIdentity`) directly into `ViewPatientPage`'s optimistic detail header card over a shared-axis transition (disabled under reduced motion). In `DoctorReportsPage`, saving a confirmed report review displays an inline queue banner with remaining pending count and an explicit `Next pending` action rather than auto-advancing, and `ReportReviewSheet` presents unambiguous actions (`Save and mark reviewed`, `Save notes only` disabled when notes are unchanged, and `Cancel`) inside a keyboard-aware shadowed sticky footer so notes-only edits never claim review completion.

## Hospital and account lifecycle

```mermaid
stateDiagram-v2
    [*] --> Active
    Active --> Suspending: authorized suspension
    Suspending --> Suspended: membership writes fenced, hospital access blocked, sessions revoked
    Suspending --> Suspending: interrupted transition remains resumable
    Suspended --> Activating: authorized reactivation
    Activating --> Active: hospital access restored, account statuses preserved
    Activating --> Activating: interrupted transition remains resumable
    Active --> Inactive: authorized deactivation path
```

Hospital lifecycle uses a lease and monotonic generation. Doctor lifecycle and patient assignment use related leases/fences so stale workers cannot safely resume after losing ownership.

## Administrator role-policy change

```mermaid
sequenceDiagram
    autonumber
    actor Admin
    participant UI as Admin console
    participant API as Role-policy API
    participant DB as MongoDB transaction

    UI->>API: GET policy and current version
    API-->>UI: Fixed role, allowlist map and policy_version
    Admin->>UI: Change editable capability switches
    UI->>API: POST preview with expected_version
    API->>API: Validate role allowlist, mutation/read rules and protected invariants
    API-->>UI: Added/removed capabilities and affected account count
    UI->>API: PUT update with expected_version and reason
    API->>DB: Atomically compare version, update policy and append immutable revision
    alt Version is stale
        API-->>UI: 409 conflict with current policy
    else Update succeeds
        API-->>UI: New policy and incremented version
    end
```

## Notification delivery

```mermaid
flowchart TD
    Domain["Clinical or administrative event"] --> InApp["Persist Notification"]
    InApp --> Realtime["Publish to eligible SSE streams"]
    InApp --> Intent{"Push required?"}
    Intent -- No --> Done["REST/in-app delivery only"]
    Intent -- Yes --> Outbox["Upsert NotificationDelivery by idempotency key"]
    Outbox --> Queue["Publish delivery ID to BullMQ"]
    Queue --> Claim["Worker claims Mongo lease"]
    Claim --> Valid{"Recipient and clinical validity still valid?"}
    Valid -- No --> Skip["SKIPPED"]
    Valid -- Yes --> FCM["Send generic push through Firebase"]
    FCM --> Result{"Provider outcome"}
    Result -- Success --> Succeeded["SUCCEEDED"]
    Result -- Transient --> Retry["FAILED_RETRYABLE with next_attempt_at"]
    Result -- Permanent or exhausted --> Dead["DEAD_LETTER"]
    Retry --> Recovery["Worker/recovery poller republishes due row"]
    Recovery --> Claim
```

## Billing checkout and settlement

```mermaid
sequenceDiagram
    autonumber
    actor HospitalAdmin
    participant API as Billing API
    participant DB as Invoice collection
    participant Provider as Configured HTTPS payment provider

    HospitalAdmin->>API: POST /admin/billing/checkout/{invoiceId}
    API->>DB: Verify tenant invoice, capability and unpaid state
    API->>DB: Reserve unique checkout session metadata
    API->>Provider: Create checkout with server-owned amount and invoice
    Provider-->>API: checkout_url
    API->>DB: Mark reserved session open and store URL
    API-->>HospitalAdmin: Checkout session details
    Provider->>API: POST /webhooks/payment with event, timestamp and HMAC
    API->>API: Verify skew, signature, amount, currency and session
    API->>DB: Idempotently mark session settled and invoice paid
    API-->>Provider: Settlement acknowledged
```

The provider brand and live endpoint are configuration, not source-backed facts.

## Runtime configuration and feature flags

```mermaid
flowchart LR
    Admin["Authorized Application Admin"] --> API["GET/PUT /admin/config"]
    API --> Active["Single active SystemConfig document"]
    Active --> Cache["Configuration service cache"]
    Cache --> Middleware["Maintenance and registration enforcement"]
    Cache --> Reminders["Notification feature eligibility"]
    Cache --> Sessions["Session timeout calculation"]
    API --> Audit["Audit CONFIG_UPDATE outcome"]
```

### Administrator data loading states

Analytics, personal MFA, platform configuration, and hospital operations health distinguish a first-load failure from an empty result. A failed first load shows an error and an explicit retry. When a refresh fails after data loaded successfully, the page keeps that data visible, labels it as stale with its last successful load time, and shows the refresh error with a retry action. Configuration does not schedule another initial request after a failure; the administrator retries explicitly. Analytics section-level authorization denials remain distinct from request failures, and empty charts are shown only after the aggregate query succeeds.

### Lifecycle commit and recovery

Individual Doctor/Patient status routes, legacy deactivation routes, and batch activation/deactivation share one transition service. A MongoDB transaction commits `User.is_active`, `User.security_version`, patient `account_status`, and conflict-metadata cleanup. Expected account, hospital, assignment, and profile state must still match. Hospital and doctor lease documents participate in the transaction to reject superseded owners. Patient activation also excludes purged/purging profiles and requires an active same-hospital doctor. Deceased patients cannot be restored or discharged.

Transactions require a replica set. These transitions fail closed on standalone MongoDB; there is no independent-write fallback. Physical session cleanup runs after commit. `revocation_cleanup_completed: false` reports cleanup failure while the committed security version rejects old sessions.

Hospital suspension/inactivation blocks hospital access, bumps member security versions to invalidate in-flight login snapshots, and revokes existing sessions while preserving individual account and patient statuses. Reactivation restores access only for individually active accounts; users must sign in again after session revocation. Accounts disabled by earlier releases remain disabled and require explicit review before restoration. No automatic historical restoration is attempted.

### Patient management directory

The patient list API returns only account ID, login ID, active state, optional assigned doctor name, and a projected profile containing profile and hospital IDs, name, age, gender, phone, assigned doctor ID, and lifecycle status. The phone supports the administrator edit form. Clinical configuration, dosage, INR history, health logs, and contact verification data are excluded. Clinical reads use their own authorized patient or doctor workflows.

The administrator patient directory shows login account status separately from clinical lifecycle status and includes the assigned doctor's display name. Its lifecycle filter includes Active, Discharged, Deceased, and AssignmentConflict; the doctor filter selects active doctors by name. Patient onboarding and reassignment use the paginated, searchable `GET /admin/doctors/assignment-options` lookup, which returns only active same-hospital doctor identity and eligibility and is authorized by `tenant.patients.manage` or `tenant.patients.assign`; the general doctor directory remains protected by `tenant.doctors.read`. AssignmentConflict is an operational quarantine: administrators with patient-assignment capability can use **Resolve assignment conflict** to reassign the patient through the guarded same-hospital assignment flow. Successful reassignment clears conflict metadata and returns the lifecycle status to Active. Deceased patients cannot be reassigned, reactivated, or discharged. AssignmentConflict patients cannot be activated until reassignment repairs the assignment.

### Maintenance recovery

The exact `/admin/access/me` bootstrap and `/admin/config` endpoints remain reachable during maintenance along with authentication, password/MFA recovery bootstrap, and health endpoints. Their normal authentication and authorization still apply. An Application Admin can sign in again, reload access, open configuration, and disable maintenance. Tenant application routes remain unavailable.

## Administrator account and one-time credential dialogs

Administrator invite and edit forms validate before submission, disable their controls during the request, and keep the dialog open until the request succeeds or fails. An edit that changes role or hospital scope previews the old and proposed access and warns that the administrator's active sessions will be revoked. After a successful edit, the page confirms completion and refreshes the account list. A successful invite presents any temporary password before refreshing the list, so a refresh failure cannot hide the one-time credential.

Doctor registration, patient onboarding, and administrator invitation show a one-time password in a result dialog when the API returns one. The operator must acknowledge that they recorded it for secure delivery before Done is enabled. Outside taps cannot dismiss these result dialogs. A missing temporary password is reported as successful creation without inventing a credential.

## Doctor attention overview and dose recording history

Shared INR report cards show the test date without a recording-time subtitle. The test date is not evidence of when the report was recorded; converting date-only values to midnight must not produce a Recorded at 12:00 AM claim. This applies to doctor and patient report lists.

When changing a patient's next review date, tapping `Change date` opens an inline `CalendarDatePicker` dialog showing the current review date directly (`Change date` -> choose day -> `Save date`). `Save date` stays disabled until a day is chosen, immediately changes to an `Updating` spinner while saving, and prevents duplicate submissions, calendar edits, and dismissal during the request. Success closes the dialog, shows confirmation, and refreshes patient detail and roster data. Failure leaves the selected date in place, displays an inline error, and re-enables `Save date` for retry.

The roster uses one clinical day for all patients in a request. MongoDB returns only recorded doses in the configured attention window, excluding today. The backend scans each matching patient's report dates, values and review states once to identify the latest result, pending and unknown counts, and earliest pending upload. Search runs before this calculation and pagination still follows attention ordering.

The doctor landing page defaults to responsive patient cards, with a Cards/Table toggle, Needs attention and All patients filters, search across all assigned patients, and refresh. Cards form one to four columns as screen width permits and surface scannable clinical metrics (latest INR relative to target, pending report count and waiting duration, next review date, and dose-recording gaps). Patients with pending or unknown-status reports expose a direct one-tap `Review report` action on both cards and table rows that opens the patient's Reports view immediately alongside `View Details`/`View`. Touching a card or row still selects the patient and enables the bottom Reports icon. Switching views preserves selection, search and attention filters. The table fills the available width on larger screens. Columns are Name, OP number, Action, and Attention. Action opens the patient record with View (plus direct `Review report` when reports await review); it is not a clinical status. Missing or blank OP numbers show OP number missing and cannot be selected or opened. Selecting another row changes report context; returning Home preserves the selection. Successful roster refresh clears selection if the patient is no longer present. Search and attention filtering do not clear an otherwise valid selection. Both cards and table rows enable the same selected-patient Reports workflow.

The roster is scoped to Active patient profiles assigned to the doctor in the same hospital, with active login accounts. `GET /api/v1/doctors/patients` supports optional `page`, `limit`, and `search` (name or OP number) query parameters while remaining backwards-compatible when omitted; `GET /api/v1/doctors/patients/{op_num}/reports` and `GET /api/v1/patient/reports` omit presigned file URLs by default and resolve 15-minute presigned URLs on demand when `include_urls=true` is supplied. Summaries omit full clinical arrays. Workflow ordering is pending reports first, due/overdue reviews second, other follow-up reasons third, and no outstanding work last. Waiting upload time and stable ID break ties. Individual INR targets are shown inside patient records and report review, and do not assign clinical urgency. New INR submissions no longer use global thresholds to set critical status or send urgent/critical INR copy. Legacy/manual critical fields are retained for compatibility and not used by this overview or the shared report cards. Attention labels use a padded vertical list; each row grows to contain every label. Narrow screens scroll horizontally.

Dead legacy navigation surfaces—including the unreachable `/patient-records` route (`PatientRecordsPage`) and superseded legacy doctor report screens/widgets (`doctor_patient_reports_page.dart` and legacy report cards/modals)—have been removed in favor of the active shell and shared report workflows.

Reports persist pending/reviewed status. Doctors open Reports directly from a patient card/row `Review report` action, via row selection + bottom Reports, or from patient detail, then read the report and choose either `Save and mark reviewed` (sending `mark_reviewed: true`, with server-supplied reviewer and timestamp) or `Save notes only` (enabled only when notes changed; report remains pending and patient notifications accurately indicate notes were added without claiming review completion). Unchanged notes without `mark_reviewed: true` are ignored as a no-op with no notification. Older entries without metadata show Review status unknown and remain discoverable through attention labels and the Needs attention view. There is no automatic historical backfill. Report review invalidates roster, detail, and report caches; patient navigation also refreshes roster data.

Patient detail navigation remains a lazy PageView. It prepares the adjacent page layouts and prefetches only the immediately previous and next patient's detail query. Prefetch uses the existing session-scoped DoctorQueryKeys.patientDetail key and QueryClient; opening a warmed page reuses its data or pending request rather than issuing another request. Existing mutation invalidation and refresh behavior remain authoritative. Cached details stay visible during a refresh, with a progress line and retryable error feedback. An uncached or unfinished prefetch can still require a network wait; the first patient and a rapidly skipped-to patient are not guaranteed instant. Attachments and the full roster are not eagerly downloaded.

A read-only Dose history section appears at the bottom of patient detail. Month is the default; the current and two previous months are available, with last-seven/last-fourteen-day views. The server computes calendar days using the configured dosage reminder timezone, preserving UTC date-only records. Taken days have a recorded entry; past scheduled days without one say Not recorded. Today is pending, future dates are upcoming, zero-dose/pre-therapy days are not scheduled, and absent therapy start yields unknown scheduling. Taken records remain visible even on currently unscheduled days. Totals exclude today/future dates. Historical scheduling uses the current weekly plan because prescription versions are not stored, and that limitation is recorded in the API contract and engineering documentation. The calendar ends at its legend; selected-day details and explanatory footer text are not displayed. This is not confirmed non-adherence or a dose recommendation.

## Patient recent doses and recording calendar

Dosage Management places today's server-calculated schedule and recording state (`TodayDoseCard`) first at the top, followed by the last-seven-day `Doses not recorded` list and the secondary `View Dosage Calendar` button below. A pending scheduled dose has a primary confirmation action; already-taken dates display a persistent `Recorded today` confirmation, and unscheduled dates do not offer duplicate or inappropriate recording. The calendar stays read-only. The recent historical list remains limited to seven days, with bounded date controls on wide screens. Calendar notification access uses the same patient notification destination and unread count as the shell.

The calendar keeps the Dosage Management gradient and patient navigation. Its visible back-arrow action labeled Dosage Management returns to the existing dosage page; the bottom Dosage tab does the same. When opened directly without a previous page, the return action replaces the calendar with the dosage route. The return control remains available during calendar loading and errors.

Dosage Management shows only the existing recent missed-dose list from the last seven days. The separate Remaining Missed Doses section and its pagination are removed. Older dates are available read-only through View dosage calendar, which uses the same DoseHistoryCard as the doctor patient record. The patient calendar defaults to the current month, supports month navigation and last-seven/last-fourteen-day views, and includes history back to the therapy-start month with at least the current and previous two months. Its states and totals use the same server clinical timezone and current weekly schedule as the doctor calendar. Missing entries say Not recorded rather than proving a dose was missed. Marking a recent dose as taken refreshes the recent list and invalidates the calendar cache. Historical schedule reconstruction remains limited to the current prescription. The legacy calendar fields and missed-dose API arrays remain available for older clients.

## Patient INR trend periods

After submitting an INR, the patient remains on the INR screen, with the draft cleared and Previous Reports refreshed. The patient dashboard describes the reading relative to the recorded individual target instead of interpreting a false legacy critical flag as a reassuring clinical condition. Missing monitoring entries say Not recorded rather than asserting stable lifestyle or no illness/medications. Profile age validation matches the persisted integer range of 1–120. Chart bounds use spaced ticks to avoid a fractional maximum colliding with its neighbor.

The patient dashboard INR History Trend defaults to the current calendar month through today. Its Period dropdown also offers the current and previous five calendar months, or the current and previous eleven calendar months, both through today. The exact start/end dates and result count are visible below the selector. The client filters the already loaded history, sorts by test date and positions every result by elapsed days, without averaging readings. Axis labels include month context, longer views include the year, and touched points show full dates and INR values. Empty periods show No INR results in this period rather than borrowing older results. Invalid dates/values and future results are excluded. The device's current calendar date selects the window; no new API, clinical target rule or server aggregation is introduced.


## Doctor and administrator QA follow-ups, 2026-11-14

Doctor Add Patient supports independent, removable medical-history rows up to the existing API limit of 50, serializing the existing medical_history array. The administrator analytics page only requests and displays INR compliance for tenant scope with tenant.analytics.read. Personal Security has one content heading in addition to shell navigation context.



## Web workflow and accessibility follow-ups, 2026-11-14

Authenticated startup restores a requested named route only when it belongs to the stored active user role. Bootstrap still enforces temporary/expired-password and inactive-account gates first; unsupported or cross-role routes land at the authorized role home. Login fields retain labels after entry and password visibility exposes Show/Hide password actions; doctor patient detail has a named Back action.

Web startup deliberately uses the query library's in-memory cache without its unsupported native path-provider initializer. Native initialization is unchanged. This does not introduce persistent browser storage for clinical queries.

