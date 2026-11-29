-- Demo catalog for the Week 9 map. Coordinates and addresses are sourced from
-- the linked public references in docs/VENUE_SOURCES.md.
insert into public.venues (name, address, description, latitude, longitude, website_url)
values
  (
    'Almaty Arena',
    '7, Norkent Microdistrict, Almaty',
    'Многофункциональная арена, где проходят концерты и другие события.',
    43.26375,
    76.81758,
    'https://almatyarena.kz/'
  ),
  (
    'Abay Kazakh State Opera and Ballet Theatre',
    '110 Kabanbay Batyr Street, Almaty',
    'Театр оперы и балета имени Абая.',
    43.24890,
    76.94580,
    null
  ),
  (
    'Palace of the Republic',
    '56 Dostyk Avenue, Almaty',
    'Концертный зал в центре Алматы.',
    43.24320,
    76.95960,
    null
  )
on conflict (lower(name), lower(address)) do update
set description = excluded.description,
    latitude = excluded.latitude,
    longitude = excluded.longitude,
    website_url = excluded.website_url;
