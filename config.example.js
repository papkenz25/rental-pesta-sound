// ============================================================
// Konfigurasi Aplikasi Rental Alat Pesta & Sound System
//
// Cara pakai:
// 1. Salin file ini menjadi config.js
// 2. Isi nilai di bawah dengan data akun ANDA sendiri.
// 3. Muat config.js sebelum script aplikasi bila versi online diaktifkan.
//
// PENTING:
// - SUPABASE_ANON_KEY memang dirancang aman ditaruh di browser,
//   asalkan Row Level Security (RLS) di supabase/schema.sql aktif.
// - JANGAN PERNAH menaruh SUPABASE service_role key, secret key
//   payment gateway, atau kata sandi apa pun di file ini / GitHub Pages.
//   Secret hanya boleh ada di server (mis. Supabase Edge Function).
// - Tanpa mengisi file ini, aplikasi berjalan dalam mode demo lokal
//   (data tersimpan di browser, pembayaran gateway tidak aktif).
// ============================================================

window.RENTAL_CONFIG = {
  // Dari Supabase Dashboard > Project Settings > API
  SUPABASE_URL: "https://GANTI-PROYEK-ANDA.supabase.co",
  SUPABASE_ANON_KEY: "GANTI_DENGAN_ANON_KEY_ANDA",

  // Domain publik aplikasi (GitHub Pages + domain sendiri)
  APP_DOMAIN: "https://rental.contohdomainanda.com",

  // Nomor WhatsApp usaha penerima pesanan, format internasional tanpa "+"
  WHATSAPP_USAHA: "6281234567890",

  // Payment gateway (opsional, untuk QRIS/VA otomatis).
  // Isi hanya PUBLIC/client key. Secret key tetap di server/Edge Function
  // yang menerima webhook dan menandai pembayaran terverifikasi.
  // Contoh penyedia Indonesia: Midtrans, Xendit, DOKU, Tripay.
  PAYMENT_GATEWAY: {
    provider: "", // "midtrans" | "xendit" | "doku" | "tripay" | ""
    clientKey: "GANTI_DENGAN_CLIENT_KEY_ANDA",
    // URL Edge Function pembuat transaksi & webhook, contoh:
    createTransactionUrl: "https://GANTI-PROYEK-ANDA.supabase.co/functions/v1/buat-transaksi",
  },

  // Aturan hemat storage Supabase gratis (1 GB file storage)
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
