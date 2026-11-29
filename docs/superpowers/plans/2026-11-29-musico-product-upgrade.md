# Musico Product Upgrade Implementation Plan

> **Execution:** Native implementation in this task, authorized by the user's request to upgrade Musico and use the user's Apple Music account.

**Goal:** Make Musico a polished discovery and player app, with Apple Music subscriber playback, personalized licensed mixes, and refined animated screens.

**Architecture:** Keep Supabase as Musico's own auth/data backend. Integrate Apple Music separately through official MusicKit: Swift framework for iOS and Apple's hosted MusicKit JS on web. Issue short-lived ES256 developer tokens from a Supabase Edge Function using private credentials stored only as Supabase secrets. Treat Apple Music tracks as MusicKit-managed content; never download, proxy, persist or route them through the existing audio engine.

**Tech Stack:** Flutter/Dart, Supabase Auth and Edge Functions, Swift MusicKit, official MusicKit JS, existing Supabase/ licensed catalog playback.

**Spec:** User request to elevate Musico and use their Apple Music account; Apple Music documentation and program terms.

## Global Constraints

- Full Apple Music catalog playback requires user authorization and an active subscription; no passwords are collected in Musico.
- Apple developer signing keys stay in Supabase Edge Function secrets; never in Flutter, web assets, Git or chat.
- Apple Music content is searched, rendered and played only through MusicKit APIs; keep its controls in an Apple Music-specific screen.
- Do not use the repo's commercial MP3 assets without distribution rights.
- Respect reduced motion, accessibility and responsive layouts.
- Use tests before code changes and frequent conventional commits.

## Review Focus

- Missing/unconfigured token endpoint shows setup guidance instead of crashing.
- Denied MusicKit authorization leaves Supabase login and local catalog working.
- Inactive Apple Music subscription gives a clear membership message; do not fall back to unauthorized audio URLs.
- Apple Music playback never reaches Hive, Supabase history, audioplayers, or the local queue.
- Token signing validates required server secrets, requested origin and short expiry.
- Reduced motion disables nonessential transitions.

## Implementation Tasks

### Task 1: Secure MusicKit token delivery

- [x] Add a Supabase Edge Function that issues a short-lived ES256 developer token from `APPLE_TEAM_ID`, `APPLE_KEY_ID` and `APPLE_PRIVATE_KEY` secrets.
- [ ] Add unit tests for missing secrets, token header/claims, origin restrictions, and expiry.
- [ ] Document owner setup without requesting or storing secrets in Git/chat.

### Task 2: iOS subscriber authorization and playback

- [x] Add an iOS Flutter method-channel bridge using MusicKit authorization, catalog search, subscription status, queue/play/pause/next/previous.
- [x] Add `NSAppleMusicUsageDescription`; document the MusicKit App Service capability requirement.
- [x] Add a focused Apple Music screen with authorization, catalog search, playback controls, and clear failure states.
- [ ] Add Dart boundary tests with a fake platform gateway; native playback must be verified on a physical iPhone with Xcode.

### Task 3: Web MusicKit playback

- [x] Load Apple's official hosted MusicKit JS SDK and create a typed Flutter web bridge.
- [x] Configure from the Supabase developer-token function, invoke Apple authorization on user action, search the catalog, and play through MusicKit.
- [ ] Add mocked Dart tests and browser smoke checks for unavailable SDK, cancellation, unauthorized subscription, play/pause, and track details.

### Task 4: Product design and discovery

- [ ] Finish a full visual redesign of every screen; the current home, search, library, account, Apple Music and player flows have been audited and the main mobile layouts checked, but a unified visual redesign is still follow-up work.
- [x] Add an explainable recommendation score from user favorites, genres and recent listens; exclude duplicates and use only Musico-licensed tracks unless played through MusicKit.
- [ ] Add refined transitions, artwork/like feedback, mini-player motion and reduced-motion behavior.
- [x] Fix inert home navigation/actions, artist search, mini-player next action, and track-name copy action.
- [x] Remove invented account metrics and inactive premium/backup/export/quality controls; calculate account summaries from the actual library, make cache clearing preserve library data, and connect theme/autoplay settings to their providers.
- [x] Add persistent auto-play-next preference, avoid duplicate completion history records, and add a timer that stops playback after a selected interval or at track end.
- [x] Ignore stale Apple Music search responses so earlier slow requests cannot replace newer results.

### Task 5: Verification and delivery

- [x] Run formatter, full test suite, web release build and targeted analyzer checks. Changed-file analysis has no errors/warnings; the existing project still reports info-level lint messages.
- [x] Build the Android debug APK and launch it on the connected Android 15 emulator; verified the home screen opens and fixed the default theme mismatch discovered during the smoke check.
- [ ] Verify iOS native MusicKit on a physical iPhone after Xcode and Apple Developer access are available.
- [ ] Validate MusicKit playback with the user's authorized Apple Music account on supported platforms when credentials and device are available.
- [ ] Update docs with verified platform boundaries; commit and push each independently verified slice.

## Execution Notes

Implement a testable Dart gateway and dedicated Apple Music UI first; build the official web and iOS bridges against that contract. A user-owned Apple developer key and an active Apple Music subscription are external setup requirements. Do not claim native iOS testing while Xcode is unavailable.

The `music-kit-token` Edge Function is deployed and its CORS preflight responds correctly. Its token endpoint returns 503 until the owner stores `APPLE_TEAM_ID`, `APPLE_KEY_ID` and `APPLE_PRIVATE_KEY` as Supabase Edge Function secrets; Apple Developer access is currently unavailable on this account. On iOS, enable MusicKit for the explicit App ID matching the app bundle identifier. The web release build and all 190 Flutter tests pass; mobile web was visually checked at 390 px with reduced-motion emulation and no browser console errors, and the Android debug app launches on an Android 15 emulator. Physical iOS execution remains pending Xcode, Apple Developer access and an iPhone. The personalized home recommendations, query-aware artist search, library deep links, mini-player next action, cache handling, account summary, autoplay and sleep timer are implemented. Broad visual motion polish and a full cross-screen redesign remain follow-up work rather than verified completion.
