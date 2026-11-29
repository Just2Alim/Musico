# Источники координат площадок

Демо-каталог для карты Musico хранится в `supabase/seeds/almaty_venues.sql`.
Перед коммерческой публикацией владелец должен перепроверить адреса, координаты
и актуальность площадок.

| Площадка | Адрес и координаты | Источник |
|---|---|---|
| Almaty Arena | 7, Norkent Microdistrict; 43.26375, 76.81758 | [Almaty Arena](https://en.wikipedia.org/wiki/Almaty_Arena) |
| Abay Kazakh State Opera and Ballet Theatre | 110 Kabanbay Batyr Street; 43.24890, 76.94580 | [Kazakhstan.travel](https://kazakhstan.travel/en/attractions/414) |
| Palace of the Republic | 56 Dostyk Avenue; 43.24320, 76.95960 | [Palace of the Republic](https://en.wikipedia.org/wiki/Palace_of_the_Republic,_Almaty) |

Записи добавляются отдельно от миграции. Сначала примените миграции Supabase,
затем выполните seed через Supabase SQL Editor или доверенный административный
доступ. Seed обновляет площадки по нормализованной паре имени и адреса и может
выполняться повторно.
