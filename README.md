# Aplikasi Rental Alat Pesta & Sound System

Aplikasi katalog + pemesanan rental alat pesta (tenda, kursi, meja, panggung,
lighting, dekorasi) dan sound system/genset, lengkap dengan panel pemilik.

Isi paket:

| File | Fungsi |
|---|---|
| `index.html` | Aplikasi satu file; katalog/pesanan sinkron ke Supabase bila tabel sudah dibuat, selain itu mode demo lokal |
| `config.js` | Konfigurasi asli: Supabase URL + publishable key (aman dipublikasikan, RLS yang menjaga data) |
| `config.example.js` | Contoh konfigurasi kosong untuk klien/usaha berikutnya |
| `supabase/schema.sql` | Skema database Supabase multi-usaha + Row Level Security + grant Data API |
| `supabase/seed.sql` | Data contoh 2 usaha + katalog 16 barang/usaha (idempotent, aman dijalankan ulang) |
| `README.md` | Panduan ini |

## 1. Cara pakai demo (tanpa akun apa pun)

1. Buka `index.html` di browser HP/laptop (klik dua kali, atau unggah ke
   GitHub Pages seperti langkah 2).
2. Data contoh dua usaha rental di Makassar/Gowa langsung tersedia.
   Ganti usaha lewat pilihan **Usaha rental** di kanan atas.
3. Sebagai pelanggan: pilih tanggal → lihat barang yang tersedia →
   masukkan keranjang → pesan. Coba juga menu **Paket Otomatis**
   (jumlah tamu + anggaran) dan **Hitung Genset**.
4. Sebagai pemilik: buka **Panel Pemilik**, masuk dengan PIN demo:
   - Pemilik: `1234`
   - Operator: `2222`
   - Kasir: `3333`

   > PIN demo wajib diganti sebelum dipakai usaha nyata.
5. Data demo tersimpan di browser perangkat itu saja (`localStorage`).
   Gunakan menu **Cadangan** di panel pemilik untuk ekspor/impor JSON dan
   ekspor CSV pesanan. Tombol reset mengembalikan data contoh.

### Fitur yang sudah berfungsi di demo

- **Pelanggan:** katalog + cari/filter kategori, harga & stok, pilih tanggal
  mulai–selesai, cek ketersediaan per tanggal anti-bentrok (stok dikurangi
  pesanan aktif), keranjang, paket otomatis 3 rekomendasi
  (hemat/standar/premium) dari jumlah tamu + anggaran, kalkulator
  kebutuhan listrik/genset, formulir pemesanan, hitung DP + deposit +
  biaya antar per km + promo + harga akhir pekan/musim, pilihan pembayaran
  QRIS/transfer/tunai dengan unggah bukti yang dikompres di browser,
  kode pesanan + cek status, nota cetak, tombol WhatsApp.
- **Pemilik:** dashboard ringkasan, CRUD barang/stok/harga/foto
  (URL atau unggah + kompres), kelola pesanan
  (setujui/tolak, status antar–pasang–acara–bongkar–selesai/batal),
  kalender pesanan, pelanggan, pembayaran/pelunasan/deposit/denda kerusakan,
  jadwal kru & kendaraan dengan peringatan bentrok, checklist loading
  berangkat/kembali + foto kondisi terkompres, laporan
  pendapatan/piutang/laba sederhana, promo & harga akhir pekan/musim,
  multi-admin/peran, pengaturan usaha/aturan/WhatsApp,
  ekspor–impor cadangan JSON, ekspor CSV, ganti usaha (multi-usaha).
- **Pembeda:** paket otomatis tamu + anggaran, kalkulator genset,
  checklist loading foto kondisi, cek bentrok kru + kendaraan.

### Status koneksi Supabase (indikator di kanan atas aplikasi)

Aplikasi memeriksa Supabase saat dibuka dan menampilkan status jujur:

- **TERHUBUNG SUPABASE** — katalog dimuat dari tabel `barang`, pesanan baru
  dikirim ke tabel `pesanan` + `item_pesanan` (+ baris `pembayaran` DP),
  cek status pelanggan memakai fungsi `cek_status_pesanan` (kode + nomor WA).
- **SUPABASE: TABEL BELUM DIBUAT** — proyek Supabase terjangkau, tetapi
  `schema.sql`/`seed.sql` belum dijalankan. Aplikasi memakai data demo lokal.
- **MODE DEMO LOKAL** — offline / config kosong. Semua fitur tetap berfungsi,
  data tersimpan di browser perangkat itu saja.

Yang tetap BELUM aktif tanpa akun pemilik: pembayaran otomatis payment
gateway (QRIS/VA yang terverifikasi sendiri) dan login admin Supabase Auth
(panel pemilik masih PIN demo lokal). Pelanggan memilih metode dan mengunggah
bukti; pemilik memverifikasi manual. Ini disengaja agar tidak ada klaim palsu.

## 2. Deploy gratis: GitHub Pages + domain sendiri

Repository proyek ini: `https://github.com/papkenz25/rental-pesta-sound`
(sudah dibuat, masih kosong saat paket ini disiapkan).

1. Unggah isi paket ini ke branch `main` repository tersebut. Cara termudah
   tanpa terminal: buka repository → **Add file → Upload files** → seret
   `index.html`, `config.js`, `config.example.js`, `README.md`, dan folder
   `supabase/` → **Commit changes**. (`config.js` aman diunggah: isinya hanya
   publishable key. Jangan pernah mengunggah secret/service_role key.)
2. Di repository: **Settings → Pages → Build and deployment →
   Deploy from a branch → `main` / root** → **Save**. Tunggu 1–2 menit,
   aplikasi tampil di `https://papkenz25.github.io/rental-pesta-sound/`.
3. Sambungkan domain Anda:
   - Di **Settings → Pages → Custom domain**, isi domain/subdomain Anda,
     mis. `rental.domainanda.com`, lalu Save.
   - Di pengelola DNS domain Anda, buat record:
     - Subdomain: `CNAME rental → papkenz25.github.io`
     - Domain utama (apex): record `A` ke IP GitHub Pages
       (185.199.108.153, 185.199.109.153, 185.199.110.153, 185.199.111.153)
       atau pakai subdomain agar lebih sederhana.
   - Setelah DNS menyebar, aktifkan **Enforce HTTPS** di Settings → Pages.
4. GitHub Pages hanya menyajikan file statis. Data bersama antarperangkat
   tetap butuh Supabase (langkah 3). Jangan menaruh secret key apa pun
   di repository/GitHub Pages.

## 3. Mengaktifkan Supabase (gratis) — langkah persis

Proyek Supabase proyek ini: `https://iamhqrkltkalomeofaor.supabase.co`
(URL + publishable key sudah terisi di `config.js`). Yang belum dilakukan
hanya menjalankan SQL-nya, karena itu butuh login dashboard pemilik:

1. Buka [supabase.com/dashboard](https://supabase.com/dashboard), masuk,
   pilih proyek `iamhqrkltkalomeofaor`.
2. Menu kiri **SQL Editor** → **New query**.
3. Buka file `supabase/schema.sql` dari paket ini, salin **seluruh** isinya,
   tempel ke editor, klik **Run**. Tunggu pesan sukses
   ("Success. No rows returned"). Skema ini aman dijalankan ulang.
4. **New query** lagi → salin seluruh `supabase/seed.sql` → **Run**.
   Ini mengisi 2 usaha contoh + katalog 16 barang per usaha + promo/kru/
   kendaraan. Aman dijalankan ulang (tidak menggandakan data).
5. Verifikasi: menu **Table Editor** → tabel `usaha` berisi 2 baris,
   tabel `barang` berisi 32 baris.
6. Buka aplikasi (GitHub Pages / `index.html`). Indikator kanan atas harus
   berubah menjadi **TERHUBUNG SUPABASE** dan katalog termuat dari database.
   Uji: buat pesanan percobaan, lalu cek tabel `pesanan` di Table Editor —
   pesanan itu harus muncul di sana. Cek statusnya di menu **Cek Pesanan**
   dengan kode + nomor WhatsApp yang dipakai memesan.
7. (Opsional, untuk foto katalog/bukti) **Storage** → buat bucket
   `rental-media` (publik) dan `rental-privat` (privat). Contoh policy ada
   di bagian bawah `schema.sql`.
8. (Tahap berikutnya) **Authentication** → buat user admin pemilik, lalu
   masukkan baris ke tabel `admin_usaha` (user_id, tenant_id, nama, peran)
   agar panel pemilik versi online memakai login Supabase Auth menggantikan
   PIN demo.

Catatan keamanan skema: publik (publishable key) hanya bisa membaca katalog
aktif, membuat pesanan berstatus "Menunggu persetujuan" untuk usaha aktif,
menempelkan item/pembayaran ke pesanan yang baru dibuat (< 1 hari), dan cek
status lewat fungsi berkode + nomor telepon. Admin login hanya mengakses data
usahanya sendiri (RLS per `tenant_id`). Total harga masih dihitung di browser;
hitung ulang di server (Edge Function) sebelum pembayaran otomatis diaktifkan,
agar harga tidak bisa dimanipulasi.

### Batas Supabase gratis & cara menyiasatinya

Periksa angka terbaru di supabase.com/pricing. Patokan saat paket ini dibuat:

- Database **500 MB**, file storage **1 GB**, egress **5 GB + 5 GB cached**,
  maks **2 proyek aktif**, proyek bisa **pause setelah ±1 minggu tidak aktif**.
- Satu proyek untuk banyak usaha (jangan satu proyek per klien).
- Foto barang **maks 3 per barang**, WebP lebar maks 800 px, **< 150 KB**.
- Foto checklist/bukti pembayaran **< 200 KB**, foto checklist
  **dihapus 60 hari** setelah acara (kolom `hapus_setelah` di skema).
- Jangan simpan video. Database teks (barang/pesanan/pembayaran) sangat
  ringan: 500 MB cukup untuk puluhan ribu pesanan.
- Ekspor cadangan berkala (menu Cadangan / ekspor CSV); paket gratis tidak
  memberi backup otomatis yang bisa diandalkan untuk usaha.
- Bila usaha sudah aktif tiap hari dan data makin penting, naik ke paket
  berbayar agar tidak pause dan backup lebih aman.

## 4. Pembayaran otomatis (butuh akun gateway pemilik)

Pembayaran QRIS/VA otomatis memerlukan akun payment gateway atas nama
usaha pemilik (mis. Midtrans, Xendit, DOKU, Tripay) beserta verifikasi
identitas usaha. Alur yang benar:

1. Pelanggan menekan bayar → aplikasi memanggil **Edge Function** di
   Supabase (server), bukan langsung dari browser dengan secret key.
2. Edge Function membuat transaksi ke gateway memakai **secret key yang
   hanya disimpan di server**, lalu mengembalikan tautan/QR pembayaran.
3. Gateway mengirim **webhook** ke Edge Function saat pembayaran berhasil;
   fungsi itu menandai baris `pembayaran` menjadi `Terverifikasi`
   (kolom `referensi_gateway`) dan pesanan bisa disetujui otomatis.
4. `config.example.js` hanya menampung client/public key dan URL Edge
   Function. Secret key tidak pernah masuk file publik.

Sampai langkah itu dikerjakan dengan akun pemilik, gunakan alur demo:
pelanggan transfer/QRIS manual + unggah bukti, pemilik verifikasi di panel.

## 5. Keamanan sebelum dipakai usaha nyata

- Ganti semua PIN demo; untuk versi online gunakan login Supabase Auth.
- Aktifkan RLS persis seperti `schema.sql`; uji bahwa admin usaha A tidak
  bisa membaca data usaha B.
- Bukti pembayaran dan foto checklist simpan di bucket privat.
- Cadangkan data berkala dan uji impor cadangan.
- Tulis aturan DP, pembatalan, deposit, dan kerusakan dengan jelas di
  pengaturan usaha; aturan itu tampil ke pelanggan.

### Hasil audit keamanan (wajib dibaca)

Setelah `schema.sql` + `seed.sql`, jalankan juga
**`supabase/security-patch.sql`** di SQL Editor (idempotent, aman diulang;
isinya sudah digabungkan ke `schema.sql` untuk instalasi baru). Patch ini:

- Menyembunyikan `harga_modal` dari publik (katalog publik lewat view
  `katalog_publik`) dan menutup baca publik tabel `promo`
  (kode diskon tidak bisa dipanen orang).
- Memvalidasi pesanan publik di server: tanggal masuk akal (maks 1 tahun
  ke depan, durasi maks 30 hari), panjang teks dibatasi, DP/deposit tidak
  melebihi total, status dipaksa "Menunggu persetujuan", denda dipaksa 0.
- Item pesanan publik hanya boleh menempel ke pesanan baru (< 1 hari),
  barang harus milik usaha yang sama, qty tidak melebihi stok dan
  ketersediaan tanggal (anti-bentrok ditegakkan trigger di server),
  harga satuan dipaksa sama dengan harga katalog.
- Pembayaran publik hanya DP awal, jumlah tidak melebihi DP + deposit,
  bukti hanya URL `https://`.
- Membuat bucket `rental-media` (publik, foto katalog) dan
  `rental-privat` (privat, bukti bayar & foto checklist) beserta policy-nya:
  hanya admin usaha terkait yang bisa menulis/membaca folder usahanya.
  **Bukti pembayaran jangan pernah ditaruh di bucket publik.**

Checklist keamanan pemilik:

1. **Ganti semua PIN demo** (1234/2222/3333) di Pengaturan > Multi-Admin.
   PIN hanya kunci tampilan panel di perangkat itu, bukan keamanan online;
   panel terkunci 5 menit setelah 5 kali PIN salah. Keamanan data online
   dijaga RLS Supabase; untuk admin online gunakan login Supabase Auth
   (langkah 3.8), bukan PIN.
2. **Aktifkan 2FA** di GitHub dan Supabase (Settings > Security).
3. **Jangan pernah membagikan secret/service_role key** ke siapa pun dan
   jangan menaruhnya di `config.js`, GitHub, atau chat. Yang boleh publik
   hanya publishable key; RLS yang melindunginya. Bila secret key pernah
   bocor, segera reset di dashboard Supabase.
4. **Backup berkala**: ekspor JSON/CSV dari panel pemilik dan simpan di
   tempat lain; paket gratis Supabase tidak menjamin backup otomatis.
5. Periksa berkala tabel `pesanan` berstatus menunggu; pesanan spam publik
   masih mungkin masuk (tanpa captcha), tolak yang tidak jelas. Aktifkan
   captcha/rate-limit (Edge Function) sebelum promosi besar-besaran.
6. Total harga masih dihitung di browser (harga per item sudah dipaksa
   server, tetapi total/DP/diskon belum dihitung ulang server). Hitung
   ulang di Edge Function sebelum pembayaran otomatis diaktifkan, dan
   selalu verifikasi nominal DP manual sebelum menyetujui pesanan.
