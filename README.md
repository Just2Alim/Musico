# Musico — индивидуальный проект Flutter, тема 19

Musico — музыкальный проигрыватель с каталогом треков, поиском, избранным, пользовательскими плейлистами и историей прослушиваний. Основная аудитория — слушатели, которым нужен компактный плеер с синхронизацией библиотеки между устройствами и базовым offline-каталогом.

## Постановка задачи

Приложение позволяет найти и воспроизводить музыку, управлять очередью, создавать плейлисты, отмечать любимые композиции и возвращаться к истории прослушивания. Аналоги для сравнения: Spotify, Apple Music и YouTube Music. Musico в рамках учебного MVP демонстрирует Flutter UI, аудио, REST API Supabase, локальный кэш, авторизацию и публикационный pipeline.

### Экраны

1. Главная — быстрые переходы к библиотеке, Apple Music, недавно прослушанное и персональные рекомендации по жанрам и избранному.
2. Поиск — треки, исполнители и плейлисты; поиск с задержкой ввода.
3. Плеер — обложка, позиция, play/pause, предыдущий/следующий, shuffle/repeat, избранное и таймер сна (по времени или до конца текущего трека).
4. Медиатека — плейлисты, избранное, история.
5. Плейлист — список треков и запуск композиции.
6. Аккаунт — профиль, статистика из реальной библиотеки, настройки темы и воспроизведения, очистка временного кэша и выход.
7. Вход и регистрация — Supabase Auth по email/password.

## Архитектура и выбранные технологии

- **Presentation:** `lib/screens`, `lib/services`, `lib/widgets`; Flutter Material 3, светлая/тёмная темы, адаптивная компоновка и списки `ListView.builder`.
- **Domain/data boundary:** доменные сущности и use case площадок обращаются к абстракции `VenueRepository`; `MusicRepository` реализует её через Supabase. `SupabaseConfig` и `LocalMusicCache` изолируют backend-конфигурацию и Hive.
- **Backend:** Supabase Auth и Realtime используют Supabase Flutter SDK; каталог загружается прямым HTTP-запросом к PostgREST `/rest/v1/tracks`, с publishable key и пользовательским access token при входе. Storage URL находятся в записях треков, пользовательские таблицы защищены RLS. Firebase и старый локальный GraphQL backend не используются приложением. Если запускать legacy сервер отдельно, ему нужен `JWT_SECRET` длиной не менее 32 символов; встроенного пароля по умолчанию нет.
- **Внедрение зависимостей:** `get_it` регистрирует `MusicRepository`, HTTP client, Hive cache и фабрики use case/provider; Provider управляет состояниями и передаёт зависимости виджетам.
- **Состояние:** Provider управляет данными каталога и внедрением зависимостей; `PlaybackCubit` — единственный интерфейсный источник состояния плеера и маршрутизирует команды к аудио-движку.
- **Сеть:** каталог получает REST/JSON через `http`; Track, Playlist и Venue генерируют JSON-сериализацию через `json_serializable`. Запросы ограничены по времени, каталог разбит на страницы, ошибки сохраняются как состояние.
- **Локально:** Hive для кэша каталога, избранного и истории; SharedPreferences для темы и выбранного языка. При сетевой ошибке Provider показывает ранее сохранённый каталог.
- **Маршрутизация:** GoRouter, именованные маршруты, path parameters (`/playlist/:playlistId`, `/player/:trackId`) и redirect для защищённых разделов.
- **Аудио:** `MusicAudioHandler` связывает audioplayers с audio_service, системными метаданными, lock screen, play/pause/seek и кнопками следующего/предыдущего трека. Фоновое воспроизведение реализовано в коде; его нужно подтвердить на физическом Android/iOS.
- **Датчик:** на Android/iOS пользователь может включить «Переключать трек встряхиванием». Accelerometer stream имеет порог и cooldown, настройка хранится в SharedPreferences.
- **Изображения:** удалённые обложки карточек, строк треков и мини-плеера используют `cached_network_image`.

## Дизайн интерфейса

Интерфейс оформлен как спокойная музыкальная среда: графитовый фон в тёмном режиме,
нефритовый акцент, выразительные обложки, ясная типографическая иерархия и короткие
анимации только там, где они подтверждают действие. Общие карточки, поля ввода,
кнопки и панели используют единый набор поверхностей и скруглений. Светлая тема
сохраняет ту же структуру и контраст; на телефоне доступна нижняя навигация, на
широком экране — боковая панель.

## Запуск

1. Для нового Supabase-проекта выполните SQL из `supabase/migrations/202610110001_initial_schema.sql` через CLI или SQL Editor. Для подключённого проекта Musico эта миграция уже применена 12 октября 2026 года; таблицы, RLS и Storage проверены в Supabase Dashboard.
2. Чтобы проверить карту, примените `supabase/migrations/202611290001_venue_seed_support.sql`, затем выполните `supabase/seeds/almaty_venues.sql` в SQL Editor. Демо-источники и координаты перечислены в `docs/VENUE_SOURCES.md`.
3. Включите Email provider в Authentication. Для регистрации без подтверждения почты выключите Confirm email; иначе пользователь подтверждает email и входит отдельно.
4. Публичные параметры локального проекта уже сохранены в игнорируемом `.env.local`. Для другого окружения скопируйте `.env.example` в `.env.local` и задайте свои URL/key. Карта работает на OpenStreetMap и не требует ключа Google. Secret/service-role key и пароль БД в Flutter не помещаются.
5. Живая афиша открывается на официальной странице Freedom Ticketon. На текущем этапе Ticketon не предоставляет приложению подтверждённый публичный feed/API, поэтому приложение не копирует расписание и не выводит выдуманные события на карту. Для нативных карточек событий и event-маркеров нужна партнёрская интеграция Ticketon.

```bash
flutter pub get
./tool/run_local.sh -d emulator-5554
# Полный Android сценарий (переустанавливает тестовую сборку):
./tool/test_android.sh
```

Edge Function `report-crash` развернута в связанном Supabase-проекте. Проверка публичного REST endpoint `tracks` вернула HTTP 200. 15 октября 2026 каталог содержит 6 реальных композиций Kevin MacLeod (CC BY 4.0) и исходный demo-трек. Потоковые URL ведут на сайт автора; источники и атрибуция — в `docs/MUSIC_SOURCES.md`, повторяемый seed — `supabase/seeds/real_tracks.sql`. Не помещайте secret/service-role key в Flutter.

Вставляйте аудиофайлы и обложки в Supabase Storage (или используйте доступные HTTPS URL) и добавляйте метаданные трека в `public.tracks`. Таблица открыта только на чтение через anon/authenticated роли; изменение каталога выполняется владельцем/администратором из Supabase Dashboard. Пользовательские таблицы защищены RLS.

## Supabase таблицы

`profiles` — настройки; `tracks` — каталог; `playlists` и `playlist_tracks` — подборки пользователя; `favorites` — избранное; `listening_history` — история; `venues` — концертные площадки; `notifications` — inbox; `app_crash_reports` — ограниченные отчёты об ошибках через Edge Function. Auth trigger создаёт профиль для нового пользователя. На подключённом проекте проверены все 9 таблиц с RLS, 15 RLS-политик и бакеты `track-audio`/`track-covers`.

## Недельный план и статус по требованиям курса

| Неделя | Требование | Реализация / доказательство в репозитории |
|---|---|---|
| 1 | Dart, null safety, тема и постановка задачи | Ограничение SDK, модели с null safety, описание темы/аудитории/аналогов/экранов; учебные задачи и тесты находятся в `lib/coursework/dart_practice.dart` и `test/coursework/dart_practice_test.dart`. Локальная среда использует Flutter 3.41.6. |
| 2 | Виджеты, статические экраны, Material 3 | Основные пользовательские экраны и Material 3 themes реализованы; обновлённый общий UI-проход охватывает главную, поиск, плеер, медиатеку, плейлисты, профиль, вход/регистрацию и дополнительные экраны. Эскизы Discover/Search/Player/Library находятся в [`docs/wireframes/musico_wireframes.svg`](docs/wireframes/musico_wireframes.svg). |
| 3 | setState, InheritedWidget, Provider | Сравнение одной функции избранного доступно в Настройки → «Примеры управления состоянием» и покрыто widget-тестами; приложение использует Provider для состояния каталога. |
| 4 | BLoC, слои, Repository, DI | `PlaybackCubit` ведёт состояние воспроизведения; `MusicRepository` отделяет Supabase; `get_it` регистрирует общие зависимости, Provider передаёт наблюдаемое состояние в UI. |
| 5 | REST/JSON, loading/error/empty, debounce, refresh | Каталог запрашивается через `http` к Supabase PostgREST; Track, Playlist и Venue используют `json_serializable`. Есть таймаут, поиск с debounce, loading/error/empty, pull-to-refresh и пагинация. Живой `tracks` endpoint отвечает HTTP 200 и возвращает 7 записей, включая 6 реальных лицензированных композиций. Android integration test проверяет поток, паузу, seek, повторное открытие, следующий трек и поиск. |
| 6 | SharedPreferences, Hive, offline-first | Тема и язык (`ru`/`en`/`kk`) сохраняются через SharedPreferences; кэш каталога, избранного и истории хранится в Hive и используется при сетевой ошибке. |
| 7 | GoRouter, параметры, auth redirect, адаптация | Named/path routes, защищённые разделы и индексированный shell вкладок; на телефоне используется нижняя панель, на планшете — NavigationRail. Breakpoints сетки и телефон/планшет в portrait/landscape покрыты тестами. |
| 8 | Backend, профиль, уведомления | По решению автора Supabase Auth/Postgres/RLS заменяют Firebase Auth/Firestore; Supabase Realtime обеспечивает inbox в открытом приложении. Email-вход проверен. Google OAuth ждёт owner-managed credentials; системный push при закрытом приложении не настроен. |
| 9 | Карта/геолокация | Экран площадок, маркеры и запрос геолокации готовы. Seed площадок уже применён в Supabase и проверен REST-запросом. Google map tiles ждут ограниченный Maps API key; разрешения/геолокацию на физическом телефоне ещё не проверяли. |
| 10 | Списки, пагинация, кэш изображений, DevTools | Каталог загружается страницами, обложки кэшируются. Диагностический запуск был на программном эмуляторе; достоверные сравнимые метрики и скриншоты DevTools «до/после» на одном целевом устройстве ещё не готовы. |
| 11 | Сенсор/камера, MethodChannel | Акселерометр переключает трек при встряхивании. Заряд батареи доступен через `MethodChannel` и проверен на Android emulator; физическое устройство и iOS не проверены. |
| 12 | CI/CD | Workflow закреплён на Flutter 3.41.6, Java 17 и NDK 28.2.13676358. В последнем публичном запуске GitHub Actions `verify` прошёл, integration упал из-за выбора перекрытого текста; тест исправлен и локально прошёл на Pixel 5. Обновлённый запуск CI ещё не получен. Workflow публикует debug APK как artifact. |
| 13 | Unit/widget/integration, coverage >40% | 193 unit/widget tests прошли; line coverage — 80.3%, локальный gate 80% проходит. Android integration flow прошёл на Pixel 5 эмуляторе. |
| 14 | Release, подпись, crash reporting | Свежий подписанный obfuscated AAB собран локально; подпись проверена. Supabase Edge Function принимает минимизированные отчёты ошибок, но запись тестового отчёта с пользовательской сессией ещё не подтверждена. Материалы магазина остаются черновыми до заполнения юридических контактов владельца. |
| 15 | Демонстрация и РК2 | Сценарий выступления и архитектурный разбор есть в `docs/PRESENTATION_SCRIPT_RU.md`; DevTools метрики и запись демонстрации ещё не приложены. |
| 16 | Защита и объяснение кода | Структура, запуск и walkthrough описаны; очная защита и вопросы преподавателя не могут быть выполнены из репозитория. |

### Provider и альтернативы

- `setState` подходит локальным состояниям одного виджета (форма, активная вкладка), но передача общих данных через дерево усложняет сопровождение.
- `InheritedWidget` — низкоуровневая передача зависимостей без готового удобного API уведомлений.
- Исполняемое сравнение одной функции избранного через `setState`, собственный `InheritedWidget` и Provider находится по маршруту `/coursework/state-management`.
- `PlaybackCubit` формализует состояние и команды аудио-плеера. `get_it` централизует создание зависимостей; Provider остаётся механизмом наблюдаемого состояния каталога.

## Подготовка публикации

Android package ID выбран как `com.just2alim.musico`; перед публикацией проверь его доступность в Play Console. Локальный upload keystore хранится в `android/app/upload-keystore.jks`, секретная конфигурация — в игнорируемом `android/key.properties`. Перед сборкой загрузи локальные параметры: `set -a; source .env.local; set +a`. Затем собери AAB командой `flutter build appbundle --release --obfuscate --split-debug-info=build/symbols --dart-define=SUPABASE_URL="$SUPABASE_URL" --dart-define=SUPABASE_PUBLISHABLE_KEY="$SUPABASE_PUBLISHABLE_KEY"`. Пароли и сам keystore не вставляй в чат и не коммить; сделай резервную копию в закрытом хранилище. Gradle откажет в release-сборке без полного signing config, чтобы не подписать релиз отладочным ключом. Crash reports идут в Supabase Edge Function `report-crash`; в подключённом проекте функция уже развёрнута; доставка нового события требует отдельной проверки. Заполнение store metadata, политика конфиденциальности и загрузка в Play Console остаются за владельцем аккаунта.

Черновик store listing и политики конфиденциальности находится в [`docs/STORE_LISTING_RU.md`](docs/STORE_LISTING_RU.md); он требует заполнения контактных/юридических данных владельца и проверки перед публикацией.

Для ручной подписанной GitHub Actions сборки добавьте Variables `SUPABASE_URL` и
`SUPABASE_PUBLISHABLE_KEY`, а в Secrets — `ANDROID_KEYSTORE_BASE64`,
`ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`, `ANDROID_STORE_PASSWORD` и при
необходимости ключа карт. Затем запустите workflow
`Android signed release` из вкладки Actions; он сохранит AAB и символы как
artifact, но не загружает приложение в Play Console.

## Демонстрация (7–10 минут)

Полный сценарий выступления, карта экранов и вопросы для подготовки: [`docs/PRESENTATION_SCRIPT_RU.md`](docs/PRESENTATION_SCRIPT_RU.md).

1. Открыть приложение, показать demo-каталог, поиск и сетевое состояние.
2. Войти/зарегистрироваться, показать Supabase Auth сессии и профиль.
3. Найти трек, включить воспроизведение, перемотать, поставить лайк.
4. Создать плейлист, добавить туда трек, открыть плейлист и показать продолжение воспроизведения в фоне.
5. Отключить сеть и показать Hive-кэш каталога и сохранённую тему.
6. Показать маршрут с параметром, RLS policies, unit тест и CI workflow.
7. На Android/iOS-устройстве вызвать MethodChannel и показать батарею; в DevTools сравнить frame time/memory.

## Проверка проекта

```bash
dart format lib test
flutter analyze
flutter test --coverage
./tool/run_local.sh -d emulator-5554
# Полный Android сценарий (переустанавливает тестовую сборку):
./tool/test_android.sh
```

Локально приложение может открыться без ключей, но облачные данные и операции Auth недоступны до настройки Supabase. В релизной сборке обязательные переменные проверяются.

## Apple Music

Musico has an Apple Music screen at `/apple-music`. The iOS client uses MusicKit; the web client loads Apple's hosted MusicKit JS SDK. Users authorize Apple directly inside the platform flow; Musico never receives Apple account passwords. Full catalog playback requires Apple Music access and an active subscription.

На главной и в аккаунте рекомендации и статистика рассчитываются по каталогу Musico и фактической истории/избранному пользователя; искусственные значения не подставляются. Очистка кэша удаляет только временный кэш каталога и изображений, сохраняя медиатеку и историю.

Before enabling the web client, deploy the `music-kit-token` Supabase Edge Function and store these values as Edge Function secrets (never in `.env.local`, Flutter defines, or Git):

```sh
supabase secrets set APPLE_TEAM_ID=<team-id> APPLE_KEY_ID=<media-services-key-id> APPLE_PRIVATE_KEY="$(cat AuthKey_<key-id>.p8)" APPLE_ALLOWED_ORIGINS=http://localhost:55520,https://your-domain.example
supabase functions deploy music-kit-token --no-verify-jwt
```

The configured origins must match the exact browser origin, including the port. If your local Flutter web server uses another port, add that origin before opening Apple Music. The function signs one-hour ES256 developer tokens, and the private key remains in Supabase. Create a MusicKit key for Media Services in Apple Developer. For iOS, enable the MusicKit App Service for the explicit App ID `com.just2alim.musico`; iOS MusicKit can generate its API developer token automatically after this capability is enabled. The user still needs to authorize Musico and have Apple Music catalog playback access.
