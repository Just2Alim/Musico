alter table public.tracks
  add column if not exists owner_id uuid references public.profiles(id) on delete cascade;

drop policy if exists "Tracks are visible to everyone" on public.tracks;
create policy "Public tracks and owner tracks are visible"
  on public.tracks for select to anon, authenticated
  using (owner_id is null or owner_id = (select auth.uid()));

drop policy if exists "Users manage own tracks" on public.tracks;
create policy "Users manage own tracks"
  on public.tracks for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

grant select, insert, update, delete on public.tracks to authenticated;

insert into storage.buckets (id, name, public)
values ('personal-track-audio', 'personal-track-audio', false)
on conflict (id) do update set public = false;

drop policy if exists "Owners read personal tracks" on storage.objects;
create policy "Owners read personal tracks" on storage.objects
  for select to authenticated
  using (
    bucket_id = 'personal-track-audio'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "Owners upload personal tracks" on storage.objects;
create policy "Owners upload personal tracks" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'personal-track-audio'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "Owners update personal tracks" on storage.objects;
create policy "Owners update personal tracks" on storage.objects
  for update to authenticated
  using (
    bucket_id = 'personal-track-audio'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  )
  with check (
    bucket_id = 'personal-track-audio'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "Owners delete personal tracks" on storage.objects;
create policy "Owners delete personal tracks" on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'personal-track-audio'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
