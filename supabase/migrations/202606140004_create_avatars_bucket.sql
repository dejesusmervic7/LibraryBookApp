-- Create avatars bucket if it doesn't exist
insert into storage.buckets (id, name, public)
values ('avatars', 'avatars', true)
on conflict (id) do nothing;

-- Allow public viewing of avatar images
drop policy if exists "Avatar images are publicly accessible"
on storage.objects;

create policy "Avatar images are publicly accessible"
on storage.objects
for select
using (bucket_id = 'avatars');

-- Allow authenticated users to upload avatars
drop policy if exists "Authenticated users can upload avatars"
on storage.objects;

create policy "Authenticated users can upload avatars"
on storage.objects
for insert
to authenticated
with check (bucket_id = 'avatars');

-- Allow users to update their own avatars
drop policy if exists "Users can update own avatars"
on storage.objects;

create policy "Users can update own avatars"
on storage.objects
for update
to authenticated
using (bucket_id = 'avatars')
with check (bucket_id = 'avatars');

-- Allow users to delete their own avatars
drop policy if exists "Users can delete own avatars"
on storage.objects;

create policy "Users can delete own avatars"
on storage.objects
for delete
to authenticated
using (bucket_id = 'avatars');