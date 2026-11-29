# Course Requirements Implementation Plan

> Execution method: native implementation in this Codex session, explicitly requested by the user.

**Goal:** Complete all locally implementable technical requirements for Musico across weeks 1–16, using Supabase in place of Firebase and documenting external evidence gates accurately.

**Architecture:** Preserve the existing Flutter layers, Provider/Cubit state, GoRouter navigation, Hive cache, and Supabase backend. Close behavior and evidence gaps with additive migrations, focused tests, platform adapters, CI workflows, and reproducible local verification. Do not claim external deployment, physical-device checks, profiling, or store submission without evidence.

**Tech Stack:** Flutter/Dart, Supabase Auth/Postgres/Realtime/Edge Functions, Hive, SharedPreferences, Google Maps, geolocator, GitHub Actions, Android Kotlin MethodChannel.

**Spec:** `/Users/justalim/Downloads/individual_project_flutter_ru.docx`; existing implementation context in `docs/REMAINING_CRITERIA_PLAN.md`.

## Global constraints

- Week 8 Firebase requirements are fulfilled with Supabase Auth/Postgres/Realtime by user direction.
- Preserve secrets in ignored local config; never display or commit them.
- Keep RLS on user data and validate externally supplied values.
- Aim for course coverage >40%; current project reports 88.9%.
- External account settings, physical-device evidence, profiling, and oral defenses are reported separately.

## Review Focus

- Unauthenticated users cannot read or mutate user-owned data.
- Location denial and missing map key leave a usable venue list.
- Offline startup retains cached catalog and clear loading/error/empty states.
- Crash reporting never masks original exceptions or sends sensitive payloads.
- Release signing never falls back to a debug keystore.

### Work areas

1. Audit requirements 1–16 against current source and tests.
2. Complete Supabase-based auth/profile/notification/crash reporting and venue catalog support without introducing Firebase.
3. Complete native channel and release configuration where the guide specifies Android behavior.
4. Ensure CI runs formatting, analysis, tests, coverage gate, integration checks, and APK artifact upload.
5. Produce reproducible local evidence/checklist for DevTools, release and presentation; update the course matrix to distinguish code from external evidence.
6. Run formatter, analyzer, tests/coverage and supported builds; record actual results.
