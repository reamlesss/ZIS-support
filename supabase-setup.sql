create table if not exists public.schedule_uploads (
  id boolean primary key default true check (id),
  file_name text not null,
  updated_at timestamptz not null default now()
);

alter table public.schedule_uploads enable row level security;
grant select, insert, update on public.schedule_uploads to anon, authenticated;

drop policy if exists "Anyone can read schedule metadata" on public.schedule_uploads;
create policy "Anyone can read schedule metadata"
  on public.schedule_uploads for select to anon, authenticated using (true);

drop policy if exists "Anyone can publish schedule metadata" on public.schedule_uploads;
create policy "Anyone can publish schedule metadata"
  on public.schedule_uploads for insert to anon, authenticated with check (id = true);

drop policy if exists "Anyone can update schedule metadata" on public.schedule_uploads;
create policy "Anyone can update schedule metadata"
  on public.schedule_uploads for update to anon, authenticated using (id = true) with check (id = true);

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('schedule', 'schedule', true, 31457280, array['application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'])
on conflict (id) do update set public = true, file_size_limit = 31457280, allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Anyone can read shared schedule file" on storage.objects;
create policy "Anyone can read shared schedule file"
  on storage.objects for select to anon, authenticated using (bucket_id = 'schedule' and name = 'latest.xlsx');

drop policy if exists "Anyone can upload shared schedule file" on storage.objects;
create policy "Anyone can upload shared schedule file"
  on storage.objects for insert to anon, authenticated with check (bucket_id = 'schedule' and name = 'latest.xlsx');

drop policy if exists "Anyone can replace shared schedule file" on storage.objects;
create policy "Anyone can replace shared schedule file"
  on storage.objects for update to anon, authenticated using (bucket_id = 'schedule' and name = 'latest.xlsx') with check (bucket_id = 'schedule' and name = 'latest.xlsx');

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'schedule_uploads'
  ) then
    alter publication supabase_realtime add table public.schedule_uploads;
  end if;
end
$$;