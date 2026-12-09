-- ============================================================
-- Aplikasi Rental Alat Pesta & Sound System
-- Skema Supabase (Postgres) multi-usaha (multi-tenant)
--
-- Cara pakai:
-- 1. Buat proyek di supabase.com (paket gratis cukup untuk awal).
-- 2. Buka SQL Editor, tempel seluruh isi file ini, lalu Run.
-- 3. Lanjut jalankan supabase/seed.sql (data contoh 2 usaha + katalog).
-- 4. Buat bucket Storage bernama "rental-media" (lihat catatan di bawah).
-- 5. URL + publishable key proyek sudah terisi di config.js aplikasi.
--
-- Batas paket gratis Supabase (periksa lagi di supabase.com/pricing):
-- database 500 MB, file storage 1 GB, egress 5 GB + 5 GB cached,
-- proyek bisa pause setelah sekitar 1 minggu tidak aktif, maks 2 proyek aktif.
-- Karena itu: satu proyek untuk banyak usaha (kolom tenant_id di semua tabel),
-- foto barang maks 3/barang, WebP < 150 KB; foto checklist < 200 KB,
-- hapus otomatis 60 hari setelah acara; jangan simpan video.
-- ============================================================

create extension if not exists pgcrypto;

-- ---------- USAHA (tenant) ----------
create table if not exists public.usaha (
  id uuid primary key default gen_random_uuid(),
  slug text unique not null,                 -- untuk URL katalog, mis. makassar-event
  nama text not null,
  tagline text default '',
  logo_url text,
  whatsapp text not null,                    -- format 62812xxxx
  alamat text default '',
  dp_persen numeric(5,2) not null default 40 check (dp_persen between 0 and 100),
  deposit_persen numeric(5,2) not null default 10 check (deposit_persen between 0 and 100),
  akhir_pekan_persen numeric(5,2) not null default 0 check (akhir_pekan_persen between 0 and 100),
  musim_nama text default '',
  musim_persen numeric(5,2) not null default 0 check (musim_persen between 0 and 100),
  musim_mulai date,
  musim_selesai date,
  antar_per_km numeric(12,2) not null default 15000 check (antar_per_km >= 0),
  antar_gratis_km numeric(8,2) not null default 5 check (antar_gratis_km >= 0),
  aturan text default '',
  aktif boolean not null default true,
  dibuat_pada timestamptz not null default now()
);

-- Profil admin: terhubung ke Supabase Auth (auth.users).
-- Satu user bisa mengelola satu usaha; peran: pemilik/operator/kasir.
create table if not exists public.admin_usaha (
  user_id uuid primary key references auth.users(id) on delete cascade,
  tenant_id uuid not null references public.usaha(id) on delete cascade,
  nama text not null,
  peran text not null default 'operator' check (peran in ('pemilik','operator','kasir')),
  dibuat_pada timestamptz not null default now()
);
create index if not exists idx_admin_usaha_tenant on public.admin_usaha(tenant_id);

-- ---------- BARANG ----------
create table if not exists public.barang (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.usaha(id) on delete cascade,
  nama text not null,
  kategori text not null default 'Dekorasi & Lainnya',
  deskripsi text default '',
  harga_sewa numeric(14,2) not null check (harga_sewa >= 0),
  harga_modal numeric(14,2) not null default 0 check (harga_modal >= 0), -- untuk laporan laba
  stok int not null default 1 check (stok >= 0),                          -- anti stok negatif
  satuan text not null default 'unit',
  daya_watt int not null default 0 check (daya_watt >= 0),               -- kalkulator genset
  peran_paket text default '',  -- tenda/kursi/meja/sound_kecil/sound_besar/panggung/lighting/genset_20/genset_40/dll
  foto_urls text[] not null default '{}',  -- maks 3 URL, WebP < 150 KB (ditegakkan di aplikasi)
  aktif boolean not null default true,
  dibuat_pada timestamptz not null default now(),
  constraint foto_maks_3 check (coalesce(array_length(foto_urls,1),0) <= 3)
);
create index if not exists idx_barang_tenant on public.barang(tenant_id) where aktif;
create index if not exists idx_barang_kategori on public.barang(tenant_id, kategori);

-- ---------- KRU & KENDARAAN ----------
create table if not exists public.kru (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.usaha(id) on delete cascade,
  nama text not null,
  peran text default 'Kru loading',
  telepon text default '',
  aktif boolean not null default true
);
create table if not exists public.kendaraan (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.usaha(id) on delete cascade,
  nama text not null,
  jenis text default 'Pickup',
  kapasitas text default '',
  aktif boolean not null default true
);
create index if not exists idx_kru_tenant on public.kru(tenant_id);
create index if not exists idx_kendaraan_tenant on public.kendaraan(tenant_id);

-- ---------- PROMO ----------
create table if not exists public.promo (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.usaha(id) on delete cascade,
  kode text not null,
  jenis text not null default 'percent' check (jenis in ('percent','fixed')),
  nilai numeric(14,2) not null check (nilai > 0),
  min_belanja numeric(14,2) not null default 0 check (min_belanja >= 0),
  kedaluwarsa date,
  aktif boolean not null default true,
  unique (tenant_id, kode)
);

-- ---------- PESANAN ----------
create table if not exists public.pesanan (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.usaha(id) on delete cascade,
  kode text unique not null,                  -- mis. RPS-AB12CD, untuk cek status
  nama_pelanggan text not null,
  telepon_pelanggan text not null,
  alamat_acara text default '',
  tanggal_mulai date not null,
  tanggal_selesai date not null,
  jumlah_tamu int check (jumlah_tamu is null or jumlah_tamu > 0),
  jarak_km numeric(8,2) not null default 0 check (jarak_km >= 0),
  status text not null default 'Menunggu persetujuan' check (status in
    ('Menunggu persetujuan','Disetujui','Antar & pasang','Acara berlangsung',
     'Bongkar & kembali','Selesai','Ditolak','Batal')),
  subtotal numeric(14,2) not null default 0 check (subtotal >= 0),
  biaya_akhir_pekan numeric(14,2) not null default 0 check (biaya_akhir_pekan >= 0),
  biaya_musim numeric(14,2) not null default 0 check (biaya_musim >= 0),
  biaya_antar numeric(14,2) not null default 0 check (biaya_antar >= 0),
  diskon numeric(14,2) not null default 0 check (diskon >= 0),
  kode_promo text default '',
  total numeric(14,2) not null default 0 check (total >= 0),
  dp numeric(14,2) not null default 0 check (dp >= 0),
  deposit numeric(14,2) not null default 0 check (deposit >= 0),
  denda_kerusakan numeric(14,2) not null default 0 check (denda_kerusakan >= 0),
  catatan text default '',
  dibuat_pada timestamptz not null default now(),
  constraint tanggal_valid check (tanggal_selesai >= tanggal_mulai)
);
create index if not exists idx_pesanan_tenant_tanggal on public.pesanan(tenant_id, tanggal_mulai, tanggal_selesai);
create index if not exists idx_pesanan_status on public.pesanan(tenant_id, status);
create index if not exists idx_pesanan_kode on public.pesanan(kode);

create table if not exists public.item_pesanan (
  id uuid primary key default gen_random_uuid(),
  pesanan_id uuid not null references public.pesanan(id) on delete cascade,
  barang_id uuid references public.barang(id) on delete set null,
  nama_barang text not null,                  -- snapshot nama & harga saat pesan
  harga_satuan numeric(14,2) not null check (harga_satuan >= 0),
  modal_satuan numeric(14,2) not null default 0 check (modal_satuan >= 0),
  qty int not null check (qty > 0)
);
create index if not exists idx_item_pesanan_pesanan on public.item_pesanan(pesanan_id);
create index if not exists idx_item_pesanan_barang on public.item_pesanan(barang_id);

-- Penugasan kru & kendaraan per pesanan (cek bentrok dilakukan aplikasi
-- dengan query tumpang-tindih tanggal; index di bawah mempercepatnya).
create table if not exists public.penugasan_kru (
  pesanan_id uuid not null references public.pesanan(id) on delete cascade,
  kru_id uuid not null references public.kru(id) on delete cascade,
  primary key (pesanan_id, kru_id)
);
create table if not exists public.penugasan_kendaraan (
  pesanan_id uuid primary key references public.pesanan(id) on delete cascade,
  kendaraan_id uuid not null references public.kendaraan(id) on delete cascade
);
create index if not exists idx_penugasan_kru_kru on public.penugasan_kru(kru_id);
create index if not exists idx_penugasan_kendaraan_kendaraan on public.penugasan_kendaraan(kendaraan_id);

-- ---------- PEMBAYARAN ----------
create table if not exists public.pembayaran (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.usaha(id) on delete cascade,
  pesanan_id uuid not null references public.pesanan(id) on delete cascade,
  jenis text not null default 'DP' check (jenis in ('DP','Pelunasan','Deposit','Pengembalian deposit','Denda','Lainnya')),
  metode text not null default 'Transfer' check (metode in ('QRIS','Transfer','Tunai','Gateway')),
  jumlah numeric(14,2) not null check (jumlah >= 0),
  bukti_url text,                             -- foto bukti terkompres < 200 KB
  status_verifikasi text not null default 'Menunggu' check (status_verifikasi in ('Menunggu','Terverifikasi','Ditolak')),
  referensi_gateway text default '',          -- diisi webhook payment gateway bila aktif
  dibuat_pada timestamptz not null default now()
);
create index if not exists idx_pembayaran_pesanan on public.pembayaran(pesanan_id);
create index if not exists idx_pembayaran_tenant on public.pembayaran(tenant_id, dibuat_pada);

-- ---------- CHECKLIST LOADING ----------
create table if not exists public.checklist_loading (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.usaha(id) on delete cascade,
  pesanan_id uuid not null references public.pesanan(id) on delete cascade,
  fase text not null check (fase in ('berangkat','kembali')),
  item_tercentang jsonb not null default '[]',  -- [{barang_id, nama, qty_rencana, qty_aktual, ok}]
  foto_kondisi_url text,                        -- < 200 KB, hapus 60 hari setelah acara
  catatan text default '',
  petugas text default '',
  dibuat_pada timestamptz not null default now(),
  hapus_setelah date not null default (current_date + interval '60 days')
);
create index if not exists idx_checklist_pesanan on public.checklist_loading(pesanan_id);
create index if not exists idx_checklist_hapus on public.checklist_loading(hapus_setelah);

-- ============================================================
-- Fungsi ketersediaan: stok tersisa satu barang pada rentang tanggal.
-- Dipakai katalog publik agar anti-bentrok dihitung di server,
-- bukan hanya di browser.
-- ============================================================
create or replace function public.ketersediaan_barang(p_barang_id uuid, p_mulai date, p_selesai date)
returns int language sql stable as $$
  select greatest(0, b.stok - coalesce((
    select sum(ip.qty) from public.item_pesanan ip
    join public.pesanan p on p.id = ip.pesanan_id
    where ip.barang_id = b.id
      and p.status in ('Menunggu persetujuan','Disetujui','Antar & pasang','Acara berlangsung','Bongkar & kembali')
      and p.tanggal_mulai <= p_selesai and p_mulai <= p.tanggal_selesai
  ),0))::int
  from public.barang b where b.id = p_barang_id;
$$;

-- ============================================================
-- ROW LEVEL SECURITY
-- Prinsip:
-- - Publik (anon) hanya boleh MEMBACA katalog usaha/barang/promo aktif,
--   MEMBUAT pesanan + item + pembayaran awal, dan membaca pesanan
--   hanya lewat fungsi cek status berkode (di bawah), bukan tabel langsung.
-- - Admin yang login hanya bisa mengakses data usahanya sendiri
--   (tenant_id = usaha miliknya di admin_usaha).
-- - service_role (server/webhook gateway) melewati RLS secara bawaan;
--   JANGAN pernah menaruh service_role key di browser/GitHub Pages.
-- ============================================================
alter table public.usaha enable row level security;
alter table public.admin_usaha enable row level security;
alter table public.barang enable row level security;
alter table public.kru enable row level security;
alter table public.kendaraan enable row level security;
alter table public.promo enable row level security;
alter table public.pesanan enable row level security;
alter table public.item_pesanan enable row level security;
alter table public.penugasan_kru enable row level security;
alter table public.penugasan_kendaraan enable row level security;
alter table public.pembayaran enable row level security;
alter table public.checklist_loading enable row level security;

create or replace function public.tenant_saya()
returns uuid language sql stable security definer set search_path = public as $$
  select tenant_id from public.admin_usaha where user_id = auth.uid();
$$;

-- Baca publik katalog
drop policy if exists usaha_baca_publik on public.usaha;
create policy usaha_baca_publik on public.usaha for select using (aktif);
drop policy if exists barang_baca_publik on public.barang;
create policy barang_baca_publik on public.barang for select using (aktif);
drop policy if exists promo_baca_publik on public.promo;
create policy promo_baca_publik on public.promo for select using (aktif);

-- Admin mengelola data usahanya sendiri
drop policy if exists usaha_admin on public.usaha;
create policy usaha_admin on public.usaha for all
  using (id = public.tenant_saya()) with check (id = public.tenant_saya());
drop policy if exists admin_usaha_baca_sendiri on public.admin_usaha;
create policy admin_usaha_baca_sendiri on public.admin_usaha for select using (user_id = auth.uid());
drop policy if exists barang_admin on public.barang;
create policy barang_admin on public.barang for all
  using (tenant_id = public.tenant_saya()) with check (tenant_id = public.tenant_saya());
drop policy if exists kru_admin on public.kru;
create policy kru_admin on public.kru for all
  using (tenant_id = public.tenant_saya()) with check (tenant_id = public.tenant_saya());
drop policy if exists kendaraan_admin on public.kendaraan;
create policy kendaraan_admin on public.kendaraan for all
  using (tenant_id = public.tenant_saya()) with check (tenant_id = public.tenant_saya());
drop policy if exists promo_admin on public.promo;
create policy promo_admin on public.promo for all
  using (tenant_id = public.tenant_saya()) with check (tenant_id = public.tenant_saya());
drop policy if exists pesanan_admin on public.pesanan;
create policy pesanan_admin on public.pesanan for all
  using (tenant_id = public.tenant_saya()) with check (tenant_id = public.tenant_saya());
drop policy if exists pembayaran_admin on public.pembayaran;
create policy pembayaran_admin on public.pembayaran for all
  using (tenant_id = public.tenant_saya()) with check (tenant_id = public.tenant_saya());
drop policy if exists checklist_admin on public.checklist_loading;
create policy checklist_admin on public.checklist_loading for all
  using (tenant_id = public.tenant_saya()) with check (tenant_id = public.tenant_saya());
drop policy if exists item_pesanan_admin on public.item_pesanan;
create policy item_pesanan_admin on public.item_pesanan for all
  using (exists (select 1 from public.pesanan p where p.id = pesanan_id and p.tenant_id = public.tenant_saya()))
  with check (exists (select 1 from public.pesanan p where p.id = pesanan_id and p.tenant_id = public.tenant_saya()));
drop policy if exists penugasan_kru_admin on public.penugasan_kru;
create policy penugasan_kru_admin on public.penugasan_kru for all
  using (exists (select 1 from public.pesanan p where p.id = pesanan_id and p.tenant_id = public.tenant_saya()))
  with check (exists (select 1 from public.pesanan p where p.id = pesanan_id and p.tenant_id = public.tenant_saya()));
drop policy if exists penugasan_kendaraan_admin on public.penugasan_kendaraan;
create policy penugasan_kendaraan_admin on public.penugasan_kendaraan for all
  using (exists (select 1 from public.pesanan p where p.id = pesanan_id and p.tenant_id = public.tenant_saya()))
  with check (exists (select 1 from public.pesanan p where p.id = pesanan_id and p.tenant_id = public.tenant_saya()));

-- Pelanggan membuat pesanan (tanpa login). Status awal dipaksa menunggu,
-- total sebaiknya dihitung ulang di server (Edge Function) sebelum go-live
-- pembayaran otomatis, agar harga tidak bisa dimanipulasi dari browser.
drop policy if exists pesanan_buat_publik on public.pesanan;
create policy pesanan_buat_publik on public.pesanan for insert
  with check (status = 'Menunggu persetujuan');
drop policy if exists item_pesanan_buat_publik on public.item_pesanan;
create policy item_pesanan_buat_publik on public.item_pesanan for insert with check (true);
drop policy if exists pembayaran_buat_publik on public.pembayaran;
create policy pembayaran_buat_publik on public.pembayaran for insert
  with check (status_verifikasi = 'Menunggu'
    and exists (select 1 from public.pesanan p
      where p.id = pesanan_id and p.tenant_id = tenant_id
        and p.dibuat_pada > now() - interval '1 day'));

-- Cek status pesanan oleh pelanggan: wajib kode + nomor telepon yang cocok.
-- Mengembalikan ringkasan saja, bukan seluruh tabel pesanan.
create or replace function public.cek_status_pesanan(p_kode text, p_telepon text)
returns table (kode text, status text, tanggal_mulai date, tanggal_selesai date,
               total numeric, dp numeric, deposit numeric, nama_usaha text)
language sql stable security definer set search_path = public as $$
  select p.kode, p.status, p.tanggal_mulai, p.tanggal_selesai, p.total, p.dp, p.deposit, u.nama
  from public.pesanan p join public.usaha u on u.id = p.tenant_id
  where upper(p.kode) = upper(p_kode)
    and regexp_replace(p.telepon_pelanggan,'\D','','g') = regexp_replace(p_telepon,'\D','','g');
$$;
grant execute on function public.cek_status_pesanan(text,text) to anon, authenticated;
grant execute on function public.ketersediaan_barang(uuid,date,date) to anon, authenticated;

-- ============================================================
-- GRANT untuk Data API (PostgREST). RLS di atas tetap yang membatasi
-- barisnya; grant ini hanya membuka akses tabelnya untuk peran
-- anon (publishable key di browser) dan authenticated (admin login).
-- Tanpa grant ini, publishable key bisa ditolak walau policy sudah ada.
-- ============================================================
grant usage on schema public to anon, authenticated;
grant select on public.usaha, public.barang, public.promo to anon, authenticated;
grant insert on public.pesanan, public.item_pesanan, public.pembayaran to anon, authenticated;
grant select, insert, update, delete on public.usaha, public.admin_usaha, public.barang,
  public.kru, public.kendaraan, public.promo, public.pesanan, public.item_pesanan,
  public.penugasan_kru, public.penugasan_kendaraan, public.pembayaran,
  public.checklist_loading to authenticated;

-- ============================================================
-- STORAGE (buat manual di dashboard Supabase > Storage):
-- Bucket: rental-media
-- - Public bucket untuk foto katalog (path: {tenant_id}/barang/{barang_id}/foto1.webp)
-- - Bukti pembayaran & foto checklist sebaiknya bucket privat terpisah
--   "rental-privat" dengan policy hanya admin usaha terkait yang bisa membaca.
-- Aturan hemat kuota gratis 1 GB:
-- - foto barang maks 3 per barang, WebP lebar maks 800px, < 150 KB
-- - foto checklist/bukti < 200 KB, hapus foto checklist 60 hari setelah acara
--   (kolom hapus_setelah + Edge Function terjadwal / hapus manual berkala)
-- - tidak menyimpan video
-- Contoh policy storage untuk bucket publik (jalankan setelah bucket dibuat):
--   create policy "foto katalog dibaca publik" on storage.objects
--     for select using (bucket_id = 'rental-media');
--   create policy "admin unggah foto usahanya" on storage.objects
--     for insert to authenticated
--     with check (bucket_id = 'rental-media'
--       and (storage.foldername(name))[1] = public.tenant_saya()::text);
-- ============================================================

-- Contoh data awal satu usaha (opsional, hapus bila tidak perlu):
-- insert into public.usaha (slug,nama,whatsapp,alamat)
-- values ('makassar-event','Makassar Event Rental','6281234567890','Makassar')
-- on conflict (slug) do nothing;

-- ============================================================
-- PATCH KEAMANAN (sama persis dengan supabase/security-patch.sql,
-- digabungkan di sini untuk instalasi baru; idempotent)
-- ============================================================
-- ============================================================
-- PATCH KEAMANAN — Aplikasi Rental Alat Pesta & Sound System
-- Jalankan SETELAH schema.sql + seed.sql di Supabase SQL Editor.
-- Idempotent: aman dijalankan berulang. Isi yang sama juga sudah
-- digabungkan ke schema.sql untuk instalasi baru.
--
-- Yang diperkeras:
-- 1. harga_modal (harga pokok/laba) tidak lagi bisa dibaca publik.
--    Katalog publik lewat view katalog_publik tanpa kolom modal.
-- 2. Kode promo tidak lagi bisa dibaca publik (dulu semua kode
--    diskon bisa dipanen siapa saja).
-- 3. Pesanan publik divalidasi server: tanggal masuk akal, panjang
--    teks dibatasi, DP tidak melebihi total, status dipaksa
--    "Menunggu persetujuan", denda dipaksa 0.
-- 4. Item pesanan publik hanya boleh menempel ke pesanan baru
--    (< 1 hari, masih menunggu), barang harus milik usaha yang sama,
--    qty tidak melebihi stok & ketersediaan tanggal (anti-bentrok
--    ditegakkan trigger di server), harga satuan harus sama dengan
--    harga katalog (tidak bisa dimanipulasi dari browser),
--    modal_satuan dipaksa 0 untuk publik.
-- 5. Pembayaran publik hanya DP awal, jumlah tidak melebihi
--    DP + deposit pesanan, bukti hanya URL https.
-- 6. Fungsi ketersediaan & cek status: security definer dengan
--    search_path terkunci; tenant_saya() tidak bisa dipanggil anon.
-- 7. Bucket storage dibuat + policy: foto katalog publik,
--    bukti bayar/checklist privat hanya admin usaha terkait.
-- ============================================================

-- ---------- 1. Katalog publik tanpa harga_modal ----------
create or replace view public.katalog_publik as
  select id, tenant_id, nama, kategori, deskripsi, harga_sewa, stok,
         satuan, daya_watt, peran_paket, foto_urls, aktif, dibuat_pada
  from public.barang
  where aktif;

revoke select on public.barang from anon;
drop policy if exists barang_baca_publik on public.barang;
grant select on public.katalog_publik to anon, authenticated;

-- ---------- 2. Promo tidak dibaca publik ----------
revoke select on public.promo from anon;
drop policy if exists promo_baca_publik on public.promo;

-- ---------- 3. Fungsi aman ----------
create or replace function public.tenant_saya()
returns uuid language sql stable security definer set search_path = public as $$
  select tenant_id from public.admin_usaha where user_id = auth.uid();
$$;
revoke execute on function public.tenant_saya() from public, anon;
grant execute on function public.tenant_saya() to authenticated;

create or replace function public.ketersediaan_barang(p_barang_id uuid, p_mulai date, p_selesai date)
returns int language sql stable security definer set search_path = public as $$
  select greatest(0, b.stok - coalesce((
    select sum(ip.qty) from public.item_pesanan ip
    join public.pesanan p on p.id = ip.pesanan_id
    where ip.barang_id = b.id
      and p.status in ('Menunggu persetujuan','Disetujui','Antar & pasang','Acara berlangsung','Bongkar & kembali')
      and p.tanggal_mulai <= p_selesai and p_mulai <= p.tanggal_selesai
  ),0))::int
  from public.barang b where b.id = p_barang_id and b.aktif;
$$;
revoke execute on function public.ketersediaan_barang(uuid,date,date) from public;
grant execute on function public.ketersediaan_barang(uuid,date,date) to anon, authenticated;

create or replace function public.cek_status_pesanan(p_kode text, p_telepon text)
returns table (kode text, status text, tanggal_mulai date, tanggal_selesai date,
               total numeric, dp numeric, deposit numeric, nama_usaha text)
language sql stable security definer set search_path = public as $$
  select p.kode, p.status, p.tanggal_mulai, p.tanggal_selesai, p.total, p.dp, p.deposit, u.nama
  from public.pesanan p join public.usaha u on u.id = p.tenant_id
  where length(coalesce(p_kode,'')) >= 8
    and upper(p.kode) = upper(p_kode)
    and regexp_replace(p.telepon_pelanggan,'\D','','g') = regexp_replace(coalesce(p_telepon,''),'\D','','g')
    and length(regexp_replace(coalesce(p_telepon,''),'\D','','g')) >= 9;
$$;
revoke execute on function public.cek_status_pesanan(text,text) from public;
grant execute on function public.cek_status_pesanan(text,text) to anon, authenticated;

-- ---------- 4. Constraint validasi pesanan/barang ----------
do $$ begin
  alter table public.pesanan add constraint pesanan_teks_wajar check (
    length(nama_pelanggan) between 2 and 100
    and length(telepon_pelanggan) between 9 and 20
    and telepon_pelanggan ~ '^[0-9+ ()-]+$'
    and length(coalesce(alamat_acara,'')) <= 300
    and length(coalesce(catatan,'')) <= 500
    and length(coalesce(kode_promo,'')) <= 30
    and length(kode) between 8 and 32);
exception when duplicate_object then null; end $$;

do $$ begin
  alter table public.pesanan add constraint pesanan_angka_wajar check (
    tanggal_selesai - tanggal_mulai <= 30
    and (jumlah_tamu is null or jumlah_tamu <= 100000)
    and jarak_km <= 500
    and dp <= total
    and deposit <= total
    and diskon <= subtotal + biaya_akhir_pekan + biaya_musim + biaya_antar);
exception when duplicate_object then null; end $$;

do $$ begin
  alter table public.barang add constraint barang_teks_wajar check (
    length(nama) between 2 and 120
    and length(coalesce(deskripsi,'')) <= 1000
    and stok <= 100000);
exception when duplicate_object then null; end $$;

-- ---------- 5. Trigger: paksa field aman untuk pesanan publik ----------
create or replace function public.paksa_pesanan_publik()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if auth.role() = 'anon' then
    new.status := 'Menunggu persetujuan';
    new.denda_kerusakan := 0;
    new.dibuat_pada := now();
    new.kode := upper(new.kode);
    if new.tanggal_mulai < current_date - 1 then
      raise exception 'Tanggal mulai tidak boleh di masa lalu';
    end if;
    if new.tanggal_mulai > current_date + 365 then
      raise exception 'Tanggal mulai terlalu jauh (maks 1 tahun)';
    end if;
  end if;
  return new;
end $$;
drop trigger if exists trg_paksa_pesanan_publik on public.pesanan;
create trigger trg_paksa_pesanan_publik
  before insert on public.pesanan
  for each row execute function public.paksa_pesanan_publik();

-- Trigger anti-bentrok + anti manipulasi harga untuk item publik.
create or replace function public.validasi_item_publik()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_pesanan public.pesanan%rowtype;
  v_barang public.barang%rowtype;
  v_terpakai int;
begin
  if auth.role() <> 'anon' then
    return new;
  end if;
  select * into v_pesanan from public.pesanan where id = new.pesanan_id;
  if not found or v_pesanan.status <> 'Menunggu persetujuan'
     or v_pesanan.dibuat_pada < now() - interval '1 day' then
    raise exception 'Item hanya boleh ditambah ke pesanan baru yang menunggu persetujuan';
  end if;
  if new.barang_id is null then
    raise exception 'Barang wajib dipilih dari katalog';
  end if;
  select * into v_barang from public.barang where id = new.barang_id;
  if not found or not v_barang.aktif or v_barang.tenant_id <> v_pesanan.tenant_id then
    raise exception 'Barang tidak ditemukan di usaha ini';
  end if;
  if new.qty < 1 or new.qty > v_barang.stok then
    raise exception 'Jumlah melebihi stok';
  end if;
  -- Harga tidak boleh dimanipulasi dari browser.
  new.harga_satuan := v_barang.harga_sewa;
  new.nama_barang := v_barang.nama;
  new.modal_satuan := 0;
  -- Anti-bentrok di server: total terpakai pada tanggal tumpang tindih.
  select coalesce(sum(ip.qty),0) into v_terpakai
  from public.item_pesanan ip
  join public.pesanan p on p.id = ip.pesanan_id
  where ip.barang_id = new.barang_id
    and p.status in ('Menunggu persetujuan','Disetujui','Antar & pasang','Acara berlangsung','Bongkar & kembali')
    and p.tanggal_mulai <= v_pesanan.tanggal_selesai
    and v_pesanan.tanggal_mulai <= p.tanggal_selesai;
  if v_terpakai + new.qty > v_barang.stok then
    raise exception 'Stok tidak cukup pada tanggal tersebut';
  end if;
  return new;
end $$;
drop trigger if exists trg_validasi_item_publik on public.item_pesanan;
create trigger trg_validasi_item_publik
  before insert on public.item_pesanan
  for each row execute function public.validasi_item_publik();

-- ---------- 6. Policy insert publik yang diperketat ----------
drop policy if exists pesanan_buat_publik on public.pesanan;
create policy pesanan_buat_publik on public.pesanan for insert to anon
  with check (
    status = 'Menunggu persetujuan'
    and denda_kerusakan = 0
    and tanggal_mulai >= current_date - 1
    and tanggal_mulai <= current_date + 365
    and exists (select 1 from public.usaha u where u.id = tenant_id and u.aktif));

drop policy if exists item_pesanan_buat_publik on public.item_pesanan;
create policy item_pesanan_buat_publik on public.item_pesanan for insert to anon
  with check (
    modal_satuan = 0
    and exists (select 1 from public.pesanan p
      where p.id = pesanan_id
        and p.status = 'Menunggu persetujuan'
        and p.dibuat_pada > now() - interval '1 day'));

drop policy if exists pembayaran_buat_publik on public.pembayaran;
create policy pembayaran_buat_publik on public.pembayaran for insert to anon
  with check (
    status_verifikasi = 'Menunggu'
    and jenis = 'DP'
    and metode in ('QRIS','Transfer','Tunai')
    and (bukti_url is null or (length(bukti_url) <= 500 and bukti_url like 'https://%'))
    and exists (select 1 from public.pesanan p
      where p.id = pesanan_id and p.tenant_id = tenant_id
        and p.status = 'Menunggu persetujuan'
        and p.dibuat_pada > now() - interval '1 day'
        and jumlah <= p.dp + p.deposit));

-- Anon tidak boleh update/delete/select tabel sensitif: pastikan
-- tidak ada grant yang tersisa selain yang memang dibutuhkan.
revoke update, delete on public.pesanan, public.item_pesanan, public.pembayaran from anon;
revoke select on public.pesanan, public.item_pesanan, public.pembayaran,
  public.admin_usaha, public.kru, public.kendaraan,
  public.penugasan_kru, public.penugasan_kendaraan, public.checklist_loading from anon;

-- ---------- 7. Storage: katalog publik, bukti/checklist privat ----------
insert into storage.buckets (id, name, public)
values ('rental-media','rental-media',true),
       ('rental-privat','rental-privat',false)
on conflict (id) do update set public = excluded.public;

-- Foto katalog: dibaca publik, hanya admin usaha terkait yang menulis.
-- Path wajib: {tenant_id}/barang/{barang_id}/foto.webp
drop policy if exists "rental-media baca publik" on storage.objects;
create policy "rental-media baca publik" on storage.objects
  for select using (bucket_id = 'rental-media');
drop policy if exists "rental-media admin tulis" on storage.objects;
create policy "rental-media admin tulis" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'rental-media'
    and (storage.foldername(name))[1] = public.tenant_saya()::text);
drop policy if exists "rental-media admin ubah" on storage.objects;
create policy "rental-media admin ubah" on storage.objects
  for update to authenticated
  using (bucket_id = 'rental-media'
    and (storage.foldername(name))[1] = public.tenant_saya()::text)
  with check (bucket_id = 'rental-media'
    and (storage.foldername(name))[1] = public.tenant_saya()::text);
drop policy if exists "rental-media admin hapus" on storage.objects;
create policy "rental-media admin hapus" on storage.objects
  for delete to authenticated
  using (bucket_id = 'rental-media'
    and (storage.foldername(name))[1] = public.tenant_saya()::text);

-- Bukti pembayaran & foto checklist: PRIVAT. Anon tidak punya akses
-- sama sekali; hanya admin usaha terkait (folder pertama = tenant_id).
drop policy if exists "rental-privat admin baca" on storage.objects;
create policy "rental-privat admin baca" on storage.objects
  for select to authenticated
  using (bucket_id = 'rental-privat'
    and (storage.foldername(name))[1] = public.tenant_saya()::text);
drop policy if exists "rental-privat admin tulis" on storage.objects;
create policy "rental-privat admin tulis" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'rental-privat'
    and (storage.foldername(name))[1] = public.tenant_saya()::text);
drop policy if exists "rental-privat admin ubah" on storage.objects;
create policy "rental-privat admin ubah" on storage.objects
  for update to authenticated
  using (bucket_id = 'rental-privat'
    and (storage.foldername(name))[1] = public.tenant_saya()::text)
  with check (bucket_id = 'rental-privat'
    and (storage.foldername(name))[1] = public.tenant_saya()::text);
drop policy if exists "rental-privat admin hapus" on storage.objects;
create policy "rental-privat admin hapus" on storage.objects
  for delete to authenticated
  using (bucket_id = 'rental-privat'
    and (storage.foldername(name))[1] = public.tenant_saya()::text);
