// ============================================================
// Konfigurasi Aplikasi Rental Alat Pesta & Sound System
// File ini AMAN dipublikasikan (GitHub Pages): hanya berisi
// Supabase URL + publishable key, yang memang dirancang untuk
// frontend. Keamanan data dijaga Row Level Security di
// supabase/schema.sql. JANGAN PERNAH menaruh secret key /
// service_role key / kata sandi di file ini.
// ============================================================

window.RENTAL_CONFIG = {
  SUPABASE_URL: "https://iamhqrkltkalomeofaor.supabase.co",
  SUPABASE_PUBLISHABLE_KEY: "sb_publishable_-sVwt9b-TM8Mce0psk1LJQ_ZWuzR-6A",
  // Alias lama (anon key) — aplikasi membaca publishable key lebih dulu.
  SUPABASE_ANON_KEY: "sb_publishable_-sVwt9b-TM8Mce0psk1LJQ_ZWuzR-6A",

  APP_DOMAIN: "https://papkenz25.github.io/rental-pesta-sound/",
  GITHUB_REPO: "https://github.com/papkenz25/rental-pesta-sound",

  // Slug usaha di tabel Supabase `usaha` untuk tiap usaha lokal.
  // Harus sama dengan slug di supabase/seed.sql.
  // UUID usaha di tabel Supabase `usaha` (dari seed.sql). Dipakai untuk
  // memetakan katalog online & mengirim pesanan, karena tabel `usaha`
  // sengaja tidak bisa dibaca publik (RLS). UUID bukan rahasia.
  USAHA_TENANT_ID: {
    makassar: "11111111-1111-4111-8111-111111111111",
    gowa: "22222222-2222-4222-8222-222222222222",
  },

  USAHA_SLUG: {
    makassar: "berkah-pesta-makassar",
    gowa: "gowa-event-rental",
  },

  // Payment gateway belum aktif (butuh akun gateway pemilik usaha).
  // Isi hanya public/client key bila nanti diaktifkan; secret key
  // hanya boleh di server/Edge Function.
  PAYMENT_GATEWAY: {
    provider: "",
    clientKey: "",
    createTransactionUrl: "",
  },

  MEDIA: {
    maksFotoPerBarang: 3,
    maksLebarFotoPx: 800,
    maksUkuranFotoBarangKB: 150,
    maksUkuranFotoChecklistKB: 200,
    hapusFotoChecklistSetelahHari: 60,
    bucketPublik: "rental-media",
    bucketPrivat: "rental-privat",
  },
};
