-- ============================================================
-- Data contoh (seed) Aplikasi Rental Alat Pesta & Sound System
-- Jalankan SETELAH supabase/schema.sql, di Supabase SQL Editor.
-- Aman dijalankan berulang: semua insert memakai UUID tetap +
-- ON CONFLICT DO NOTHING, jadi tidak menggandakan data.
-- Isi: 2 usaha contoh (Makassar & Gowa), katalog 16 barang per
-- usaha (peran_paket = kode barang yang dipakai paket otomatis &
-- kalkulator genset di aplikasi), promo, kru, dan kendaraan.
-- Ganti nama/nomor WhatsApp/harga sesuai usaha nyata lewat
-- Table Editor atau panel admin versi online.
-- ============================================================

insert into public.usaha (id,slug,nama,tagline,whatsapp,alamat,dp_persen,deposit_persen,akhir_pekan_persen,antar_per_km,antar_gratis_km,aturan)
values ('11111111-1111-4111-8111-111111111111','berkah-pesta-makassar','Berkah Pesta & Sound','Rental alat pesta & sound system Makassar','081234567890','Jl. Perintis Kemerdekaan KM 12, Makassar',30,10,10,15000,5,
 'DP 30% untuk kunci jadwal. Pelunasan H-1. Deposit dikembalikan maks. 2x24 jam setelah barang kembali utuh. Kerusakan ditagih sesuai biaya perbaikan. Pembatalan H-3 DP hangus 50%.')
on conflict do nothing;

insert into public.barang (id,tenant_id,nama,kategori,deskripsi,harga_sewa,harga_modal,stok,satuan,daya_watt,peran_paket) values
 ('a1000000-0000-4000-8000-000000000001','11111111-1111-4111-8111-111111111111','Tenda Kerucut 5×5 m','Tenda','Tenda kerucut putih, rangka besi, cocok hajatan & bazar. Termasuk pasang-bongkar.',650000,227500,12,'unit',0,'tenda-kerucut'),
 ('a1000000-0000-4000-8000-000000000002','11111111-1111-4111-8111-111111111111','Tenda Roder 10×20 m','Tenda','Tenda roder bentang lebar tanpa tiang tengah, plafon kain, untuk 300–500 tamu.',4500000,1575000,3,'unit',0,'tenda-roder'),
 ('a1000000-0000-4000-8000-000000000003','11111111-1111-4111-8111-111111111111','Kursi Plastik + Sarung','Kursi & Meja','Kursi plastik kuat dengan sarung putih dan pita warna pilihan.',6000,2100,800,'buah',0,'kursi-plastik'),
 ('a1000000-0000-4000-8000-000000000004','11111111-1111-4111-8111-111111111111','Kursi Tiffany Gold','Kursi & Meja','Kursi tiffany elegan warna emas untuk akad & resepsi premium.',25000,8750,300,'buah',0,'kursi-tiffany'),
 ('a1000000-0000-4000-8000-000000000005','11111111-1111-4111-8111-111111111111','Meja Bundar + Taplak','Kursi & Meja','Meja bundar diameter 150 cm, taplak putih, muat 8–10 tamu.',75000,26250,60,'unit',0,'meja-bundar'),
 ('a1000000-0000-4000-8000-000000000006','11111111-1111-4111-8111-111111111111','Sound System 2.000 Watt','Sound','2 speaker aktif, mixer, 2 mic wireless. Untuk 100–300 tamu.',1500000,525000,6,'set',2000,'sound-2000'),
 ('a1000000-0000-4000-8000-000000000007','11111111-1111-4111-8111-111111111111','Line Array 8.000 Watt','Sound','Line array + subwoofer, mixer digital, operator. Untuk konser & acara besar.',5500000,1925000,2,'set',8000,'line-array'),
 ('a1000000-0000-4000-8000-000000000008','11111111-1111-4111-8111-111111111111','Mic Wireless (2 pcs)','Sound','Mic wireless UHF jernih, baterai baru, receiver anti-feedback.',250000,87500,15,'set',40,'mic-wireless'),
 ('a1000000-0000-4000-8000-000000000009','11111111-1111-4111-8111-111111111111','Panggung 4×6 m + Karpet','Panggung & Dekor','Panggung kokoh tinggi 60 cm, tangga, karpet merah.',1800000,630000,4,'unit',0,'panggung'),
 ('a1000000-0000-4000-8000-000000000010','11111111-1111-4111-8111-111111111111','Lighting Set (Par LED + Moving)','Panggung & Dekor','8 par LED, 2 moving head, controller DMX, operator.',1250000,437500,5,'set',1800,'lighting'),
 ('a1000000-0000-4000-8000-000000000011','11111111-1111-4111-8111-111111111111','Genset Silent 20 kVA','Listrik','Genset silent 20 kVA, solar awal termasuk, kabel 25 m.',1200000,420000,3,'unit',0,'genset-20'),
 ('a1000000-0000-4000-8000-000000000012','11111111-1111-4111-8111-111111111111','Genset Silent 40 kVA','Listrik','Genset silent 40 kVA untuk line array & lighting besar.',2000000,700000,2,'unit',0,'genset-40'),
 ('a1000000-0000-4000-8000-000000000013','11111111-1111-4111-8111-111111111111','Kabel Distribusi 50 m','Listrik','Kabel distribusi 3 fase + panel MCB, aman untuk beban besar.',300000,105000,8,'set',0,'kabel-dist'),
 ('a1000000-0000-4000-8000-000000000014','11111111-1111-4111-8111-111111111111','Kipas Blower / Misty Fan','Lainnya','Kipas blower sejuk untuk tenda, bisa mode embun air.',200000,70000,20,'unit',350,'kipas-blower'),
 ('a1000000-0000-4000-8000-000000000015','11111111-1111-4111-8111-111111111111','Backdrop Pelaminan 6 m','Panggung & Dekor','Backdrop dekorasi bunga artificial + lampu sorot, tema bisa dipilih.',1500000,525000,4,'set',300,'backdrop'),
 ('a1000000-0000-4000-8000-000000000016','11111111-1111-4111-8111-111111111111','Karpet Lantai (per 10 m²)','Lainnya','Karpet lantai merah/biru, bersih, termasuk pemasangan.',150000,52500,40,'paket',0,'karpet')
on conflict do nothing;

insert into public.promo (id,tenant_id,kode,jenis,nilai,min_belanja) values
 ('a2000000-0000-4000-8000-000000000001','11111111-1111-4111-8111-111111111111','HEMAT10','percent',10,0),
 ('a2000000-0000-4000-8000-000000000002','11111111-1111-4111-8111-111111111111','NIKAH5','percent',5,0)
on conflict do nothing;

insert into public.kru (id,tenant_id,nama,peran,telepon) values
 ('a3000000-0000-4000-8000-000000000001','11111111-1111-4111-8111-111111111111','Andi (Koordinator)','Koordinator','081200000101'),
 ('a3000000-0000-4000-8000-000000000002','11111111-1111-4111-8111-111111111111','Rudi (Soundman)','Operator Sound','081200000102'),
 ('a3000000-0000-4000-8000-000000000003','11111111-1111-4111-8111-111111111111','Fajar (Teknisi)','Teknisi Listrik','081200000103'),
 ('a3000000-0000-4000-8000-000000000004','11111111-1111-4111-8111-111111111111','Dedi (Loading)','Kru Loading','081200000104'),
 ('a3000000-0000-4000-8000-000000000005','11111111-1111-4111-8111-111111111111','Iqbal (Loading)','Kru Loading','081200000105')
on conflict do nothing;

insert into public.kendaraan (id,tenant_id,nama,jenis,kapasitas) values
 ('a4000000-0000-4000-8000-000000000001','11111111-1111-4111-8111-111111111111','Truk Engkel DD 8123 AB','Truk','2 ton'),
 ('a4000000-0000-4000-8000-000000000002','11111111-1111-4111-8111-111111111111','Pickup Gran Max DD 9456 CD','Pickup','800 kg'),
 ('a4000000-0000-4000-8000-000000000003','11111111-1111-4111-8111-111111111111','Mobil Box DD 7310 EF','Box','1,2 ton')
on conflict do nothing;

insert into public.usaha (id,slug,nama,tagline,whatsapp,alamat,dp_persen,deposit_persen,akhir_pekan_persen,antar_per_km,antar_gratis_km,aturan)
values ('22222222-2222-4222-8222-222222222222','gowa-event-rental','Gowa Event Rental','Rental alat pesta & sound system Gowa','082198765432','Jl. Poros Malino KM 8, Sungguminasa, Gowa',30,10,10,15000,5,
 'DP 30% untuk kunci jadwal. Pelunasan H-1. Deposit dikembalikan maks. 2x24 jam setelah barang kembali utuh. Kerusakan ditagih sesuai biaya perbaikan. Pembatalan H-3 DP hangus 50%.')
on conflict do nothing;

insert into public.barang (id,tenant_id,nama,kategori,deskripsi,harga_sewa,harga_modal,stok,satuan,daya_watt,peran_paket) values
 ('b1000000-0000-4000-8000-000000000001','22222222-2222-4222-8222-222222222222','Tenda Kerucut 5×5 m','Tenda','Tenda kerucut putih, rangka besi, cocok hajatan & bazar. Termasuk pasang-bongkar.',598000,227500,12,'unit',0,'tenda-kerucut'),
 ('b1000000-0000-4000-8000-000000000002','22222222-2222-4222-8222-222222222222','Tenda Roder 10×20 m','Tenda','Tenda roder bentang lebar tanpa tiang tengah, plafon kain, untuk 300–500 tamu.',4140000,1575000,3,'unit',0,'tenda-roder'),
 ('b1000000-0000-4000-8000-000000000003','22222222-2222-4222-8222-222222222222','Kursi Plastik + Sarung','Kursi & Meja','Kursi plastik kuat dengan sarung putih dan pita warna pilihan.',6000,2100,800,'buah',0,'kursi-plastik'),
 ('b1000000-0000-4000-8000-000000000004','22222222-2222-4222-8222-222222222222','Kursi Tiffany Gold','Kursi & Meja','Kursi tiffany elegan warna emas untuk akad & resepsi premium.',23000,8750,300,'buah',0,'kursi-tiffany'),
 ('b1000000-0000-4000-8000-000000000005','22222222-2222-4222-8222-222222222222','Meja Bundar + Taplak','Kursi & Meja','Meja bundar diameter 150 cm, taplak putih, muat 8–10 tamu.',69000,26250,60,'unit',0,'meja-bundar'),
 ('b1000000-0000-4000-8000-000000000006','22222222-2222-4222-8222-222222222222','Sound System 2.000 Watt','Sound','2 speaker aktif, mixer, 2 mic wireless. Untuk 100–300 tamu.',1380000,525000,6,'set',2000,'sound-2000'),
 ('b1000000-0000-4000-8000-000000000007','22222222-2222-4222-8222-222222222222','Line Array 8.000 Watt','Sound','Line array + subwoofer, mixer digital, operator. Untuk konser & acara besar.',5060000,1925000,2,'set',8000,'line-array'),
 ('b1000000-0000-4000-8000-000000000008','22222222-2222-4222-8222-222222222222','Mic Wireless (2 pcs)','Sound','Mic wireless UHF jernih, baterai baru, receiver anti-feedback.',230000,87500,15,'set',40,'mic-wireless'),
 ('b1000000-0000-4000-8000-000000000009','22222222-2222-4222-8222-222222222222','Panggung 4×6 m + Karpet','Panggung & Dekor','Panggung kokoh tinggi 60 cm, tangga, karpet merah.',1656000,630000,4,'unit',0,'panggung'),
 ('b1000000-0000-4000-8000-000000000010','22222222-2222-4222-8222-222222222222','Lighting Set (Par LED + Moving)','Panggung & Dekor','8 par LED, 2 moving head, controller DMX, operator.',1150000,437500,5,'set',1800,'lighting'),
 ('b1000000-0000-4000-8000-000000000011','22222222-2222-4222-8222-222222222222','Genset Silent 20 kVA','Listrik','Genset silent 20 kVA, solar awal termasuk, kabel 25 m.',1104000,420000,3,'unit',0,'genset-20'),
 ('b1000000-0000-4000-8000-000000000012','22222222-2222-4222-8222-222222222222','Genset Silent 40 kVA','Listrik','Genset silent 40 kVA untuk line array & lighting besar.',1840000,700000,2,'unit',0,'genset-40'),
 ('b1000000-0000-4000-8000-000000000013','22222222-2222-4222-8222-222222222222','Kabel Distribusi 50 m','Listrik','Kabel distribusi 3 fase + panel MCB, aman untuk beban besar.',276000,105000,8,'set',0,'kabel-dist'),
 ('b1000000-0000-4000-8000-000000000014','22222222-2222-4222-8222-222222222222','Kipas Blower / Misty Fan','Lainnya','Kipas blower sejuk untuk tenda, bisa mode embun air.',184000,70000,20,'unit',350,'kipas-blower'),
 ('b1000000-0000-4000-8000-000000000015','22222222-2222-4222-8222-222222222222','Backdrop Pelaminan 6 m','Panggung & Dekor','Backdrop dekorasi bunga artificial + lampu sorot, tema bisa dipilih.',1380000,525000,4,'set',300,'backdrop'),
 ('b1000000-0000-4000-8000-000000000016','22222222-2222-4222-8222-222222222222','Karpet Lantai (per 10 m²)','Lainnya','Karpet lantai merah/biru, bersih, termasuk pemasangan.',138000,52500,40,'paket',0,'karpet')
on conflict do nothing;

insert into public.promo (id,tenant_id,kode,jenis,nilai,min_belanja) values
 ('b2000000-0000-4000-8000-000000000001','22222222-2222-4222-8222-222222222222','HEMAT10','percent',10,0),
 ('b2000000-0000-4000-8000-000000000002','22222222-2222-4222-8222-222222222222','NIKAH5','percent',5,0)
on conflict do nothing;

insert into public.kru (id,tenant_id,nama,peran,telepon) values
 ('b3000000-0000-4000-8000-000000000001','22222222-2222-4222-8222-222222222222','Andi (Koordinator)','Koordinator','081200000101'),
 ('b3000000-0000-4000-8000-000000000002','22222222-2222-4222-8222-222222222222','Rudi (Soundman)','Operator Sound','081200000102'),
 ('b3000000-0000-4000-8000-000000000003','22222222-2222-4222-8222-222222222222','Fajar (Teknisi)','Teknisi Listrik','081200000103'),
 ('b3000000-0000-4000-8000-000000000004','22222222-2222-4222-8222-222222222222','Dedi (Loading)','Kru Loading','081200000104'),
 ('b3000000-0000-4000-8000-000000000005','22222222-2222-4222-8222-222222222222','Iqbal (Loading)','Kru Loading','081200000105')
on conflict do nothing;

insert into public.kendaraan (id,tenant_id,nama,jenis,kapasitas) values
 ('b4000000-0000-4000-8000-000000000001','22222222-2222-4222-8222-222222222222','Truk Engkel DD 8123 AB','Truk','2 ton'),
 ('b4000000-0000-4000-8000-000000000002','22222222-2222-4222-8222-222222222222','Pickup Gran Max DD 9456 CD','Pickup','800 kg'),
 ('b4000000-0000-4000-8000-000000000003','22222222-2222-4222-8222-222222222222','Mobil Box DD 7310 EF','Box','1,2 ton')
on conflict do nothing;

-- Verifikasi cepat setelah Run (hasil yang diharapkan: 2 usaha, 32 barang):
-- select count(*) as jumlah_usaha from public.usaha;
-- select count(*) as jumlah_barang from public.barang;
