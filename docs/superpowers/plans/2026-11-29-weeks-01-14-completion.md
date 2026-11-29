# Musico Weeks 1–14 Completion Plan

> **For agentic workers:** Execute each task in order. Leave weeks 15–16 to the student as requested. Commit each independently verified deliverable.

**Goal:** Finish or accurately verify every technical requirement through week 14, using Supabase in place of Firebase and excluding the presentation, defense, Play Console upload, and store submission.

**Architecture:** Preserve the current Flutter presentation/domain/data boundaries and Supabase backend. Complete keyless and local requirements in code; keep owner-controlled credentials and physical-device evidence explicit instead of fabricating completion.

**Tech Stack:** Flutter/Dart, Supabase Auth/Postgres/Realtime/Edge Functions, Android Kotlin MethodChannel, GitHub Actions, Flutter DevTools.

**Spec:** `/Users/justalim/Downloads/individual_project_flutter_ru.docx`, weeks 1–14.

## Global Constraints

- Do not add Firebase; Supabase is the user-approved backend substitute.
- Do not put OAuth, Maps, service-role, push, or keystore secrets in source control or chat.
- Do not publish to Play Console or perform weeks 15–16.
- Distinguish a local/emulator check from real-device evidence.
- Preserve `main` history and commit/push verified changes frequently to `origin`.
- Maintain at least the current 80% coverage gate; the course threshold is greater than 40%.

## Review Focus

- Local builds must fail clearly when required production Supabase configuration is absent; debug preview and tests may remain offline-safe.
- Google and Maps entry points must show clear setup/error states when owner credentials are absent.
- A failed/malformed venue or crash-report request must not expose secrets or crash the main app.
- CI must not claim a green run or uploaded artifact until GitHub Actions confirms it.
- Performance results must use the same build/device/scenario before and after; software-rendered emulator numbers are labeled as emulator-only.

## Task Plan

### Task 1: Reconcile the course matrix and developer environment

Files: `README.md`, `docs/DEVELOPMENT_STATUS.md`, `docs/PERFORMANCE_PROFILE.md`.

- Correct stale claims about venue seeding and GitHub Actions.
- Record current `flutter doctor` output, coverage, CI run, and the completed mobile web viewport preview.
- Separate completed implementation from evidence that needs Google credentials, Android SDK license acceptance, full Xcode, a physical phone, or store access.
- Verify edits with `git diff --check` and review the full diff.

### Task 2: Stabilize the Android CI build and artifact

Files: `.github/workflows/flutter.yml`, `tool/` only if a reproducible build wrapper is needed, `docs/DEVELOPMENT_STATUS.md`.

- Inspect an authenticated GitHub Actions build log if the local Git credential can safely authorize a read-only API request without printing credentials.
- Reproduce the failing build locally with the same public define behavior; add no guessed fixes.
- Apply one cause-based CI change, push it, and verify the resulting workflow, debug APK artifact, and integration-job outcome.
- If logs require owner login, document the exact failing step and leave a concrete `gh auth login` follow-up rather than claiming success.

### Task 3: Finish the Supabase-backed week 8 behavior

Files: `lib/screens/login_screen.dart`, `lib/data/crash_report_service.dart`, relevant tests, Supabase functions/docs as needed.

- Verify email auth, Google OAuth fallback, RLS-backed user data, realtime inbox, and crash reporter behavior.
- Add tests before any code change for missing provider/configuration and crash-report network failure behavior.
- Keep Google OAuth activation pending owner-managed client credentials; do not create credentials or enable a half-configured provider.
- Use Supabase Edge Function for crash reporting; do not add Crashlytics SDK.
- Do not claim closed-app push without a configured transport and credentials.

### Task 4: Complete week 9 venue and location behavior

Files: `lib/features/venues/venues_screen.dart`, venue use cases/repository, focused tests, Supabase seed docs.

- Verify the already-applied venue seed and idempotent migration state.
- Add tests for denied location permission, location-service-disabled state, and empty/error venue results if coverage is missing.
- Verify map marker detail and keyless fallback. Keep Google tiles contingent on a restricted owner-provided Maps key.

### Task 5: Produce valid week 10 profiling evidence

Files: `docs/PERFORMANCE_PROFILE.md`, `docs/evidence/` only for real generated evidence, code only after identifying a measurable bottleneck.

- Establish a repeatable profile-mode scenario and baseline on the available Android emulator.
- Choose a code optimization only from observed evidence, test it first, then repeat the identical scenario.
- Save DevTools evidence and report device, build, frame timing, jank, and memory with emulator/software-renderer limitations.
- Leave the physical-device comparison open if no real phone is connected.

### Task 6: Verify week 11 native features

Files: `integration_test/app_flow_test.dart`, Android Kotlin MethodChannel implementation/tests, device evidence docs.

- Keep the emulator battery MethodChannel assertion and verify the sensor interaction path in automated/widget coverage.
- Re-run Android integration flow after any changes.
- State that physical-device verification requires an attached phone; do not represent a web viewport or emulator as a physical-device run.

### Task 7: Lock down week 13 and week 14 technical artifacts

Files: tests, `tool/check_coverage.sh`, `.github/workflows/android-release.yml`, `docs/DEVELOPMENT_STATUS.md`.

- Keep unit/widget/integration coverage above the course threshold and existing project gate.
- Verify local signed obfuscated AAB and signature without uploading it to a store.
- Exercise Supabase crash-report code safely with an authenticated test path if credentials already available; otherwise document the missing live event evidence.
- Leave Play Console/internal testing/store metadata and distribution untouched per request.

### Task 8: Final evidence and commits

- Run formatter, analyzer, unit/widget suite, Android integration, debug APK build, release AAB verification, and web smoke test where dependencies permit.
- Review `git diff`, ensure no generated settings or secrets are staged, update status docs, commit and push each verified batch.
- Confirm GitHub Actions status separately from local checks; do not mark weeks 1–14 complete while required external/device evidence remains missing.
