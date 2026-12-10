-- SiLapor Jalan & Fasilitas Publik
-- Jalankan di Supabase > SQL Editor > New query > Run
begin;

create table public.laporan_fasilitas (
  user_id uuid not null references auth.users(id) on delete cascade,
  id uuid not null,
  judul text not null check (char_length(btrim(judul)) between 1 and 100),
  kategori text not null check (kategori in ('Jalan', 'PJU', 'Drainase')),
  tingkat text not null check (tingkat in ('Ringan', 'Sedang', 'Berat')),
  isi text not null check (char_length(btrim(isi)) between 1 and 1000),
  tanggal date not null,
  deleted boolean not null default false,
  primary key (user_id, id)
);

alter table public.laporan_fasilitas enable row level security;

revoke all on public.laporan_fasilitas from public, anon, authenticated;
grant select, insert, update on public.laporan_fasilitas to authenticated;

create policy laporan_baca_milik_sendiri on public.laporan_fasilitas
  for select to authenticated
  using ((select auth.uid()) = user_id);

create policy laporan_tambah_milik_sendiri on public.laporan_fasilitas
  for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy laporan_ubah_milik_sendiri on public.laporan_fasilitas
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

commit;
