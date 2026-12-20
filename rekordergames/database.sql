
create table if not exists public.moderators (
    user_id uuid primary key references auth.users(id) on delete cascade
);

create table if not exists public.records (
    id bigint generated always as identity primary key,
    user_id uuid not null references auth.users(id) on delete cascade,
    player_name text not null,
    game text not null,
    score bigint not null check (score >= 0),
    video_path text not null,
    status text not null default 'pending'
        check (status in ('pending', 'approved', 'rejected')),
    created_at timestamptz not null default now()
);

alter table public.moderators enable row level security;
alter table public.records enable row level security;

drop policy if exists "Users can check their moderator status"
on public.moderators;

create policy "Users can check their moderator status"
on public.moderators
for select to authenticated
using (user_id = auth.uid());

drop policy if exists "View approved own or moderator records"
on public.records;

drop policy if exists "Public can view approved records"
on public.records;

create policy "Public can view approved records"
on public.records
for select to anon, authenticated
using (status = 'approved');

drop policy if exists "Users can view own records"
on public.records;

create policy "Users can view own records"
on public.records
for select to authenticated
using (user_id = auth.uid());

drop policy if exists "Moderators can view all records"
on public.records;

create policy "Moderators can view all records"
on public.records
for select to authenticated
using (
    exists (
        select 1 from public.moderators
        where moderators.user_id = auth.uid()
    )
);

drop policy if exists "Users can submit their own records"
on public.records;

create policy "Users can submit their own records"
on public.records
for insert to authenticated
with check (
    user_id = auth.uid()
    and status = 'pending'
);

drop policy if exists "Moderators can update records"
on public.records;

create policy "Moderators can update records"
on public.records
for update to authenticated
using (
    exists (
        select 1 from public.moderators
        where moderators.user_id = auth.uid()
    )
)
with check (
    exists (
        select 1 from public.moderators
        where moderators.user_id = auth.uid()
    )
);

insert into storage.buckets (id, name, public)
values ('proof-videos', 'proof-videos', true)
on conflict (id) do nothing;

drop policy if exists "Upload own proof videos"
on storage.objects;

create policy "Upload own proof videos"
on storage.objects
for insert to authenticated
with check (
    bucket_id = 'proof-videos'
    and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "View proof videos"
on storage.objects;

create policy "View proof videos"
on storage.objects
for select to public
using (bucket_id = 'proof-videos');
