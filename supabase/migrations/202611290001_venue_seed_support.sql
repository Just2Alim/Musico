-- Keep venue seeds idempotent when applied through the Supabase SQL editor.
create unique index if not exists venues_name_address_unique_idx
  on public.venues (lower(name), lower(address));
