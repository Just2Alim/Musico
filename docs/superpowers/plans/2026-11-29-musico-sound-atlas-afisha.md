# Musico Sound Atlas and Live Afisha Plan

> **Execution:** Native implementation in this task, authorized by the user's request to redesign Musico and make concert discovery work.

**Goal:** Give Musico a recognizable editorial sound-atlas interface, show real venues on a no-key open map, and connect listeners to the current official Freedom Ticketon concert listings.

**Architecture:** Keep catalog and user data in Supabase. Use a bespoke shared theme, asymmetric home layout, and native Flutter venue map. Ticketon does not publish a public event-feed API for this app; link to its official live concert listings instead of copying event metadata or scraping an undocumented endpoint. Keep an integration seam for a future authorized event feed.

**Tech Stack:** Flutter/Dart, Supabase, `flutter_map`, OpenStreetMap raster tiles, URL launcher.

**Spec:** Current user request; official Ticketon listing and operator terms; Flutter map and OSM tile documentation.

## Global Constraints

- Keep Apple Music and Supabase integrations intact.
- Do not change Google OAuth or introduce a Google Maps API-key requirement.
- Do not scrape Ticketon or invent concert dates/prices.
- Show map attribution and identify Musico to the OSM tile service.
- Keep current city/venue coordinates and validate coordinates before creating map markers.
- All new behavior gets tests first; keep commits small and conventional.

## Review Focus

- Empty, failed, or malformed venue results never crash the map.
- Missing tile connection leaves a usable venue list and official-ticket source link.
- Current mobile viewport and larger screens avoid overflow with the asymmetric layout.
- High text scale and reduced-motion settings remain usable.
- Ticketon button opens the correct official concert listing and never claims to contain an event feed.

## Tasks

### Task 1: Distinctive sound-atlas visual system

**Files:** `lib/themes/app_theme.dart`, `lib/screens/home_screen.dart`, `lib/features/navigation/main_navigation_shell.dart`, targeted screen widget tests.

- [ ] Add a failing test for the new home section/navigation semantics.
- [ ] Replace familiar 2x2 shortcut dashboard with an asymmetric, editorial listening map: oversized day marker, staggered listening modules, distinctive color and typography, and an event-map entry point.
- [ ] Apply the bespoke palette and shapes through global theme tokens so search, library, auth, account, and player screens follow the same visual language.
- [ ] Keep semantics, text scaling, and reduced-motion behavior intact.
- [ ] Run the focused tests, formatter, and changed-file analyzer.
- [ ] Commit `feat: create Musico sound atlas interface`.

### Task 2: Concert venue map without Google key

**Files:** `pubspec.yaml`, `lib/features/venues/venues_screen.dart`, venue/map tests, `docs/VENUE_SOURCES.md`.

- [ ] Add a failing widget test for an interactive OSM map, valid venue markers, visible attribution, and map-source action.
- [ ] Add a Flutter-compatible `flutter_map` version and render existing Supabase venue coordinates on OSM tiles with required attribution and a Musico User-Agent identifier.
- [ ] Keep a venue list and selection action usable when map tiles fail; handle invalid coordinates safely.
- [ ] Add an official Freedom Ticketon live concerts link for the selected city; open its own source page without copying or scraping listings.
- [ ] Document that native all-event pins require Ticketon partner feed/widget authorization; do not label venue pins as event listings.
- [ ] Run the focused tests, formatter, changed-file analyzer, and web build.
- [ ] Commit `feat: add open concert venue map and official afisha source`.

### Task 3: Review and delivery

- [ ] Run the full Flutter test suite and coverage check.
- [ ] Verify the unique home and venue map on mobile and web targets.
- [ ] Review final diff, confirm no Google credentials or fabricated event data, update product docs, and create a final conventional commit if needed.

## Execution Notes

Ticketon Freedom Afisha is the authoritative current listing. Search results expose no supported public event feed or universal partner widget credentials; the operator describes embedded widgets in partner contexts, so Musico must not impersonate a partner or depend on private APIs. The app can provide an honest, current route to the official concert inventory now; importing every event into native map pins requires a partner-approved feed that supplies event, venue, schedule, poster and source URL.
