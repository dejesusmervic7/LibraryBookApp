-- Create books table
create table if not exists public.books (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  author text not null,
  genre text not null,
  description text not null default '',
  status text not null default 'want_to_read',
  rating integer check (rating is null or (rating >= 1 and rating <= 5)),
  cover_image text,
  reminder_time timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Enable RLS
alter table public.books enable row level security;

-- Indexing for search performance
create index if not exists books_user_id_idx on public.books (user_id);
create index if not exists books_title_idx on public.books (title);
create index if not exists books_author_idx on public.books (author);
create index if not exists books_genre_idx on public.books (genre);

-- Policies for books
drop policy if exists "Users can view own books" on public.books;
create policy "Users can view own books"
  on public.books for select
  to authenticated
  using (auth.uid() = user_id);

drop policy if exists "Users can insert own books" on public.books;
create policy "Users can insert own books"
  on public.books for insert
  to authenticated
  with check (auth.uid() = user_id);

drop policy if exists "Users can update own books" on public.books;
create policy "Users can update own books"
  on public.books for update
  to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Users can delete own books" on public.books;
create policy "Users can delete own books"
  on public.books for delete
  to authenticated
  using (auth.uid() = user_id);

-- Create book-covers storage bucket
insert into storage.buckets (id, name, public)
values ('book-covers', 'book-covers', true)
on conflict (id) do nothing;

-- Policies for book-covers bucket
drop policy if exists "Book covers are publicly accessible" on storage.objects;
create policy "Book covers are publicly accessible"
  on storage.objects for select
  using (bucket_id = 'book-covers');

drop policy if exists "Authenticated users can upload book covers" on storage.objects;
create policy "Authenticated users can upload book covers"
  on storage.objects for insert
  to authenticated
  with check (bucket_id = 'book-covers' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "Users can update own book covers" on storage.objects;
create policy "Users can update own book covers"
  on storage.objects for update
  to authenticated
  using (bucket_id = 'book-covers' and (storage.foldername(name))[1] = auth.uid()::text)
  with check (bucket_id = 'book-covers' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "Users can delete own book covers" on storage.objects;
create policy "Users can delete own book covers"
  on storage.objects for delete
  to authenticated
  using (bucket_id = 'book-covers' and (storage.foldername(name))[1] = auth.uid()::text);
