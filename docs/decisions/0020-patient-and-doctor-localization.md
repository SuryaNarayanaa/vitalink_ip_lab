# ADR-0020: Patient and doctor localization in English and five Indian languages

## Status

Accepted for local implementation on 2026-12-20. Bilingual clinical sign-off and production rollout remain pending.

## Context and problem statement

VitaLink previously presented all screens, notifications, and verification prompts only in English. Patients and clinicians at PSG Medical Institute and surrounding regions need support for major Indian languages — Tamil (`ta`), Kannada (`kn`), Malayalam (`ml`), Telugu (`te`), and Hindi (`hi`) — with an architecture extensible to additional languages without code rewrites. Administrators operate the platform console in English only and must remain unaffected by regional UI translations.

Meanwhile, VitaLink already maintains a runtime presentation-property catalogue (`AppProperties`, ADR-0016) for global branding, colors, logos, and English copy overrides, alongside strict clinical-safety rules that prohibit unreviewed runtime machine translation of medical notes or lock-screen PHI disclosure.

## Decision drivers

- Support English, Tamil, Kannada, Malayalam, Telugu, and Hindi across onboarding, login/OTP, patient workflows, doctor workflows, notifications, and push prompts.
- Lock administrator portals, administrator TOTP challenges, and administrator notifications to English.
- Render Indic scripts reliably offline across Android, iOS, and Flutter Web without missing-glyph boxes.
- Prevent clinical misinterpretation by separating canonical stored symptom codes from display labels, keeping ASCII digits for wire dates and clinical values, and never machine-translating clinician or patient free-text notes.
- Make adding a future language declarative (one ARB file, locale registration, font fallback, and generator run).

## Considered options

- **Runtime machine-translation API on every screen/message:** Rejected due to patient-safety risk on clinical wording, latency, recurring API cost, and broken offline startup.
- **Locale-keyed MongoDB `AppProperties` only:** Rejected as sole mechanism because flat JSON lacks Flutter `gen-l10n` compile-time checks, Material/Cupertino widget localization, and standard TMS (`.arb`) compatibility.
- **Flutter `gen-l10n` ARB catalogues bridged into `AppCopy` and synced to backend notification templates:** Chosen.

## Decision outcome

Use standard Flutter Application Resource Bundle (`.arb`) catalogues under `frontend/lib/l10n/` (`app_en.arb`, `app_ta.arb`, `app_kn.arb`, `app_ml.arb`, `app_te.arb`, `app_hi.arb`) with `flutter_localizations`, `flutter: generate: true`, and `frontend/l10n.yaml`.

- **Single generation & validation contract:** `scripts/properties/locales.py` validates key parity, placeholder integrity, numeric tokens, and protected medical/brand terms (`INR`, `OTP`, `VitaLink`, `mg`) across all ARB files, generates the Dart lookup bridge (`frontend/lib/l10n/property_lookup.dart`), and exports backend notification/push templates to `backend/src/config/localized-copy.json`. Frontend CI enforces `locales.py --check` alongside `sync.py --check`.
- **Runtime `AppProperties` coexistence:** Global branding (`branding.*`, `theme.*`, `asset.*`) and English runtime copy overrides remain managed by `AppProperties`. Non-English patient/doctor sessions resolve localized copy from generated ARB catalogues with automatic fallback to English.
- **Administrator English lock-in:** `AppProperties.isAdmin` forces `en` during administrator TOTP challenges and active administrator sessions, hides `LanguagePicker`, and rejects `PUT /api/v1/auth/me/language` for admin roles with HTTP 403. Push payloads for `ADMIN` recipients always render in English.
- **Account preference & SMS OTP locale:** `User.preferred_locale` persists patient/doctor language choices via `PUT /api/v1/auth/me/language`, initialized from pre-login `SharedPreferences` selection. API calls send `Accept-Language` when a non-default or explicit choice is active, and `TwilioVerifyService` passes `Locale` on SMS OTP requests with a single safe fallback omitting `Locale` on provider unsupported-locale errors (`404` or `400` code `60200`).
- **Indic typography and date safety:** Bundle Noto Sans variable/script fonts (`NotoSansTamil`, `NotoSansKannada`, `NotoSansMalayalam`, `NotoSansTelugu`, `NotoSansDevanagari`) in `frontend/pubspec.yaml`, configure `ThemeData.fontFamilyFallback`, and wrap `GoogleFonts.*` text styles with `.withIndicFallback()` so Latin display fonts do not drop Indic fallbacks. Initialize `intl` date symbols for all supported locales at startup while pinning wire-protocol dates (`dd-MM-yyyy`, `yyyy-MM-dd`) to `'en_US'`.
- **Canonical clinical codes:** Side-effect health logs optionally persist `symptom_codes` validated against canonical English prefixes so structured symptoms render in each viewer's language while preserving free-text clinician and patient notes verbatim. Notifications store optional `data.template_key` and parameters so the inbox re-renders when a user switches languages while preserving generic PHI-free lock-screen push prompts.

### Consequences

- Adding a new language requires creating `frontend/lib/l10n/app_<locale>.arb`, registering its native name and Noto font fallback in `AppProperties` / `pubspec.yaml`, and running `scripts/properties/locales.py` + `flutter gen-l10n`.
- Bundling five Noto Sans Indic fonts increases client asset size (~3.0 MiB total across all five scripts) in exchange for guaranteed offline and Flutter Web rendering.
- Initial Indic drafts were machine-generated locally with targeted clinical/UI corrections; bilingual clinical review is required before hospital production rollout.
- Regional-script SMS delivery via Twilio Verify depends on configured Verify templates and Indian TRAI DLT registration; unsupported locales degrade gracefully to English.

## Links

- [ADR-0016: Runtime presentation properties](0016-runtime-presentation-properties.md)
- [Application properties runbook](../operations/application-properties.md)
- [Open questions](../reference/open-questions.md)
- [Validation report](../reference/validation.md)
