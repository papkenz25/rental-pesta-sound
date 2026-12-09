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
