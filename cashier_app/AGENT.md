# AGENT.md — Panduan Proyek & Patokan AI (`cashier_app`)

Dokumen ini adalah **Single Source of Truth (sumber kebenaran tunggal)** untuk seluruh anggota tim dan AI coding assistant yang mengerjakan aplikasi **Kasir ATK (`cashier_app`)** di perangkat mana pun.

> **Wajib dibaca sebelum menulis kode apa pun.** Jika ada perbedaan antara kode lama di repository dan dokumen ini, **dokumen ini yang menjadi acuan**.

---

## 1. Konteks & Prinsip Proyek

- **Jenis Proyek**: Aplikasi Kasir & Stok untuk usaha **ATK (Alat Tulis Kantor)** — proyek magang / Kerja Praktik (KP).
- **Tujuan Utama**: Aplikasi **layak pakai oleh klien secara nyata**, cepat digunakan saat melayani pembeli, data stok & transaksi akurat, dan tampilannya bersih serta profesional.
- **Bukan Produk Komersial Besar**: Utamakan kestabilan, kejelasan alur, dan kemudahan penggunaan. **Jangan menambahkan fitur berlebihan** (seperti multi-cabang, akuntansi rumit, login bertingkat, atau animasi berat) di luar roadmap dokumen ini.
- **Target Perangkat**: **HP Android** sebagai perangkat utama, dengan layout responsif agar tetap rapi saat dibuka di Tablet Android atau Laptop Windows.
- **Autentikasi**: **Tanpa login** (langsung pakai agar praktis untuk toko ATK). Identitas toko (nama, alamat, no. HP, footer struk) diatur melalui menu **Pengaturan Toko**.
- **Tech Stack**: Flutter (Material 3) + Riverpod (`flutter_riverpod`) + Firebase Cloud Firestore (`cloud_firestore`) + `google_fonts` + `fl_chart` + `mobile_scanner` + `share_plus`.

---

## 2. Aturan Emas (Wajib Dipatuhi AI & Tim)

1. **Dilarang Mengubah Nama Field Firestore** di luar kontrak pada Bagian 3. Insiden sebelumnya terjadi karena satu layar memakai `nama`/`stok` sementara model lain memakai `name` tanpa `stok`.
2. **100% Bahasa Indonesia Konsisten** untuk seluruh teks yang dilihat pengguna (jangan campur istilah seperti `All`, `Food`, `Drinks`, `Cash`, `Checkout`, `Other`).
3. **Domain ATK, Bukan Makanan**: Semua kategori, ikon, placeholder, dan data contoh wajib menggunakan barang ATK (pulpen, kertas HVS, buku tulis, map, lakban, stapler, dll.).
4. **Hindari Firestore Composite Index Manual**:
   - Stream koleksi `products` **satu kali** dengan `orderBy('name')`, lalu lakukan filter pencarian (nama/SKU), kategori, status aktif, dan stok menipis di sisi klien (Riverpod).
   - Query koleksi `sales` hanya boleh memfilter dan mengurutkan pada **satu field yang sama** (`createdAt`).
5. **UI Tidak Boleh Mengakses `FirebaseFirestore.instance` Langsung**: Semua operasi baca/tulis Firestore wajib lewat `lib/services/` dan dipublikasikan lewat `lib/providers/`.
6. **Transaksi Penjualan & Void Harus Atomik**: Pengurangan/pengembalian stok, pencatatan `sales`, serta pembaruan `summaries_daily` & `summaries_monthly` wajib menggunakan transaksi/batch atomik di `SaleService`.
7. **Aman di Semua Platform**: Fitur kamera (`mobile_scanner`) harus mengecek dukungan platform (Android/iOS). Saat dijalankan di Windows/Web, tampilkan dialog input kode manual agar aplikasi tidak crash.
8. **Jangan Duplikasi Halaman**: Tambah & Edit barang memakai 1 halaman (`ProductFormScreen`). Riwayat Hari Ini & Riwayat Keseluruhan memakai 1 halaman (`SaleHistoryScreen` dengan filter periode).
9. **Kerjakan Sesuai Tahap Aktif**: Jangan merombak file di luar tahap yang sedang dikerjakan kecuali benar-benar diperlukan untuk menghindari konflik merge antar anggota tim.

---

## 3. Kontrak Skema Firestore (Resmi)

Firebase Project ID: `cashier-app-c71c2`

### A. Koleksi `products`
Satu dokumen = 1 jenis barang ATK.

| Field | Tipe | Wajib | Default / Keterangan |
| :--- | :--- | :---: | :--- |
| `name` | `String` | Ya | Nama barang (mis. `"Pulpen Standard AE7 Hitam"`) |
| `sku` | `String` | Tidak | Kode SKU atau angka barcode (default `""`) |
| `category` | `String` | Ya | Salah satu kategori resmi ATK (lihat Bagian 4) |
| `unit` | `String` | Ya | Satuan jual (`pcs`, `pak`, `lusin`, `rim`, `box`, `buah`, `set`, `roll`) |
| `price` | `number` | Ya | Harga jual dalam Rupiah (`double`, `> 0`) |
| `stock` | `int` | Ya | Jumlah stok saat ini (`>= 0`) |
| `minStock` | `int` | Ya | Batas peringatan stok menipis (default `5`) |
| `isActive` | `bool` | Ya | `true` = tampil di Kasir, `false` = disembunyikan dari Kasir namun tetap muncul di tab Produk (filter Nonaktif) |
| `imageUrl` | `String?` | Tidak | Opsional (`null` jika tidak ada) |
| `updatedAt` | `Timestamp` | Ya | Waktu terakhir diubah (`FieldValue.serverTimestamp()`) |

> **Kompatibilitas baca (`fromFirestore`)**: Saat membaca dokumen lama yang mungkin masih tersisa, gunakan fallback: `name ?? nama`, `stock ?? stok ?? 0`, `unit ?? satuan ?? 'pcs'`, `isActive ?? isAvailable ?? true`.

### B. Koleksi `sales`
Satu dokumen = 1 transaksi penjualan.

| Field | Tipe | Wajib | Keterangan |
| :--- | :--- | :---: | :--- |
| `receiptNumber` | `String` | Ya | Format `TRX-YYYYMMDD-HHMMSS` |
| `items` | `List<Map>` | Ya | Tiap elemen: `{ productId, name, sku, unit, price, qty, subtotal }` |
| `subtotal` | `number` | Ya | Total harga sebelum diskon |
| `discount` | `number` | Ya | Diskon nominal Rupiah (default `0`) |
| `total` | `number` | Ya | Total akhir (`subtotal - discount`, minimal `0`) |
| `paidAmount` | `number` | Ya | Uang yang diterima dari pembeli (untuk non-tunai = `total`) |
| `changeAmount` | `number` | Ya | Kembalian (`paidAmount - total`, minimal `0`) |
| `paymentMethod` | `String` | Ya | `"Tunai"`, `"QRIS"`, atau `"Transfer"` |
| `note` | `String` | Tidak | Catatan transaksi opsional (default `""`) |
| `status` | `String` | Ya | `"completed"` atau `"cancelled"` |
| `createdAt` | `Timestamp` | Ya | Waktu transaksi (fallback baca field lama `waktu`) |

### C. Koleksi `summaries_daily` & `summaries_monthly`
- Document ID `summaries_daily`: `yyyy-MM-dd` (contoh: `2026-12-15`)
- Document ID `summaries_monthly`: `yyyy-MM` (contoh: `2026-12`)
- Field:
  - `totalPenjualan` (`number`) — ditambah saat `recordSale`, dikurangi saat `voidSale`.
  - `jumlahTransaksi` (`int`) — ditambah `1` saat `recordSale`, dikurangi `1` saat `voidSale`.

### D. Dokumen `settings/store`
| Field | Tipe | Default |
| :--- | :--- | :--- |
| `storeName` | `String` | `"Toko ATK"` |
| `address` | `String` | `""` |
| `phone` | `String` | `""` |
| `receiptFooter` | `String` | `"Terima kasih telah berbelanja"` |

---

## 4. Standar Domain ATK & Desain UI/UX

### Kategori Resmi ATK (`lib/constants/atk_constants.dart`)
1. `Alat Tulis` (pulpen, pensil, spidol, penghapus, tip-x)
2. `Kertas & Buku` (HVS A4/F4, buku tulis, sticky notes, kwitansi)
3. `Perlengkapan Kantor` (stapler, isi staples, klip, kalkulator, stempel)
4. `Map & Arsip` (map snelhecter, map plastik, ordner, amplop)
5. `Perekat & Gunting` (lakban, isolasi, lem, gunting, cutter)
6. `Lainnya`

### Satuan Resmi ATK
`pcs`, `pak`, `lusin`, `rim`, `box`, `buah`, `set`, `roll`

### Metode Pembayaran Resmi
`Tunai`, `QRIS`, `Transfer`

### Sistem Warna & Tipografi (`lib/theme/app_theme.dart`)
- **Font**: `GoogleFonts.plusJakartaSans()` untuk seluruh teks.
- **Primary**: `#1E4E68` (Deep Slate Blue — profesional & rapi untuk bisnis ATK)
- **Secondary / Accent**: `#0F9D8A` (Teal — tombol aksi utama & highlight)
- **Background Scaffold**: `#F5F7FA` (Off-white bersih)
- **Card Surface**: `#FFFFFF` dengan border `1px solid #E2E8F0`, `elevation: 0`, `borderRadius: 14`
- **Status Colors**:
  - Aman / Berhasil: `#16A34A` (latar lembut `#DCFCE7`)
  - Stok Menipis / Peringatan: `#D97706` (latar lembut `#FEF3C7`)
  - Stok Habis / Error / Batal: `#DC2626` (latar lembut `#FEE2E2`)

### Responsivitas & Navigasi
- **4 Tab Utama**: `0: Beranda`, `1: Kasir`, `2: Produk`, `3: Riwayat`.
- **Breakpoint**: `720.0` logical pixels.
  - `< 720`: `NavigationBar` di bawah, grid 2 kolom, keranjang memakai BottomSheet.
  - `>= 720`: `NavigationRail` di kiri, grid 3–4 kolom adaptif, layar Kasir memakai *split-view* (daftar barang kiri, panel keranjang kanan).

---

## 5. Struktur Folder Target (`lib/`)

```text
lib/
├── main.dart                     # Entry point & MainScreen responsif (4 tab)
├── firebase_options.dart         # Konfigurasi Firebase (jangan diubah manual)
├── constants/
│   └── atk_constants.dart        # Kategori ATK, ikon, warna kategori, satuan, metode bayar
├── theme/
│   └── app_theme.dart            # AppColors & AppTheme (Plus Jakarta Sans)
├── models/
│   ├── product.dart              # Model Product (skema baru + fallback)
│   ├── cart_item.dart            # Item keranjang belanja
│   ├── sale.dart                 # Model Sale & SaleItem
│   ├── dashboard_summary.dart    # Model Summary harian/bulanan
│   └── store_settings.dart       # Model pengaturan toko untuk struk
├── services/
│   ├── product_service.dart      # CRUD produk, adjustStock, seedSampleAtkData
│   ├── sale_service.dart         # recordSale (transaksi atomik), voidSale, stream sales
│   └── store_settings_service.dart
├── providers/
│   ├── navigation_provider.dart  # State tab aktif & shortcut lintas tab
│   ├── product_providers.dart    # Stream produk tunggal + filter Kasir, Inventaris, Stok Menipis
│   ├── cart_provider.dart        # State keranjang + validasi batas stok & setQuantity
│   ├── dashboard_providers.dart  # Summary harian/bulanan, grafik, recent sales, filter riwayat
│   └── store_settings_provider.dart
├── screens/
│   ├── dashboard_screen.dart     # Tab 0: Beranda (4 kartu, grafik, stok menipis, transaksi terbaru)
│   ├── cashier_screen.dart       # Tab 1: Kasir POS (cari, scan barcode, grid + badge qty, keranjang)
│   ├── checkout_screen.dart      # Pembayaran (diskon, catatan, pecahan cepat, kembalian)
│   ├── receipt_screen.dart       # Struk digital (salin teks, bagikan, void transaksi)
│   ├── catalog_screen.dart       # Tab 2: Produk & Stok (cari, filter status/kategori, restok cepat)
│   ├── product_form_screen.dart  # Form Tambah & Edit Barang + scan SKU/barcode
│   ├── barcode_scanner_screen.dart # Scanner kamera HP + fallback manual desktop
│   ├── sale_history_screen.dart  # Tab 3: Riwayat Transaksi (filter periode + ringkasan)
│   └── store_settings_screen.dart # Pengaturan identitas toko & footer struk
├── widgets/
│   ├── cart_bottom_sheet.dart    # Panel/BottomSheet keranjang + dialog ketik jumlah langsung
│   ├── category_tab_bar.dart     # Chip filter kategori horizontal
│   ├── dashboard_widgets.dart    # StatCard, ChartCard, RecentSales, LowStock
│   └── product_card.dart         # Kartu produk untuk halaman Produk & Stok
└── utils/
    └── currency_formatter.dart   # formatCurrency, formatCompactCurrency, buildReceiptText
```

---

## 6. Roadmap Pengerjaan Bertahap (Checklist Tim)

> **Aturan Kolaborasi Tim**: Selesaikan dan merge **Tahap 1** terlebih dahulu karena menjadi fondasi model, service, provider, dan tema. Setelah Tahap 1 masuk ke branch utama, **Tahap 2, Tahap 3, dan Tahap 4** bisa dikerjakan berurutan atau dibagi ke anggota tim yang berbeda tanpa saling bentrok.

### [x] Tahap 1 — Fondasi, Konfigurasi Android, Tema & Skema Data
- [x] Perbaiki duplikasi plugin di `android/app/build.gradle.kts` & atur `minSdk >= 21`.
- [x] Tambah izin kamera & ubah label aplikasi ke `Kasir ATK` di `android/app/src/main/AndroidManifest.xml`.
- [x] Perbarui `pubspec.yaml` (hapus `firebase_auth`, tambah `mobile_scanner` & `share_plus`).
- [x] Buat `lib/theme/app_theme.dart`, `lib/constants/atk_constants.dart`, dan perbarui `lib/utils/currency_formatter.dart`.
- [x] Perbarui semua model (`product.dart`, `sale.dart`, `cart_item.dart`, `store_settings.dart`).
- [x] Perbarui semua services (`product_service.dart` dengan 12 data contoh ATK, `sale_service.dart` dengan transaksi atomik & `voidSale`, `store_settings_service.dart`).
- [x] Perbarui semua providers (`navigation_provider.dart`, `product_providers.dart`, `cart_provider.dart`, `dashboard_providers.dart`, `store_settings_provider.dart`).
- [x] Perbarui `main.dart` (tema baru + shell navigasi 4 tab responsif).
- [x] Buat unit test awal di `test/` untuk model, `CartNotifier`, dan formatter struk.
- [x] Pastikan `flutter analyze` dan `flutter test` lulus 100%.

### [ ] Tahap 2 — Manajemen Produk, Stok & Scan Barcode
- [ ] Buat `lib/screens/barcode_scanner_screen.dart` (mobile_scanner + fallback input manual).
- [ ] Buat `lib/screens/product_form_screen.dart` (menggabungkan Tambah & Edit + scan barcode + stok + satuan + batas stok menipis).
- [ ] Rombak `lib/screens/catalog_screen.dart` & `lib/widgets/product_card.dart` (cari nama/SKU, scan barcode, filter status termasuk *Nonaktif*, filter kategori ATK, dialog *Restok Cepat*, tombol muat contoh ATK).
- [ ] Hapus file usang `lib/screens/add_product_screen.dart` & `lib/screens/edit_product_screen.dart`.
- [ ] Verifikasi: `flutter analyze`, uji CRUD, restok cepat, dan filter barang nonaktif.

### [ ] Tahap 3 — Kasir (POS), Pembayaran, Kembalian & Struk Digital
- [ ] Rombak `lib/screens/cashier_screen.dart` & `lib/widgets/cart_bottom_sheet.dart` (search bar, scan barcode langsung tambah keranjang, badge qty di kartu, cegah melebihi stok, ketik qty langsung, split-view tablet/desktop).
- [ ] Rombak `lib/screens/checkout_screen.dart` (diskon nominal, catatan, metode Tunai/QRIS/Transfer, pecahan cepat & hitung kembalian otomatis).
- [ ] Buat `lib/screens/receipt_screen.dart` (struk digital bersih, tombol Salin Struk & Bagikan).
- [ ] Verifikasi: `flutter analyze`, `flutter test`, uji transaksi end-to-end hingga stok berkurang otomatis.

### [ ] Tahap 4 — Beranda (Dashboard), Riwayat, Pembatalan (Void) & Pengaturan Toko
- [ ] Rombak `lib/screens/dashboard_screen.dart` & `lib/widgets/dashboard_widgets.dart` (grid 2×2 penuh 4 kartu, grafik 7 hari/6 bulan, daftar stok menipis + tombol restok cepat, transaksi terbaru klik ke struk).
- [ ] Rombak `lib/screens/sale_history_screen.dart` (filter Hari Ini / 7 Hari / Bulan Ini / Pilih Tanggal, ringkasan omzet, klik ke `ReceiptScreen` + fitur Batalkan/Void yang mengembalikan stok).
- [ ] Hapus file tumpang tindih `lib/screens/penjualan_screen.dart`.
- [ ] Buat `lib/screens/store_settings_screen.dart` (edit nama toko, alamat, telepon, footer struk).
- [ ] Verifikasi akhir: `flutter analyze`, `flutter test`, dan pengujian manual seluruh alur di HP Android.

---

## 7. Panduan Cara Menggunakan `AGENT.md` untuk Anggota Tim

Saat anggota tim membuka proyek ini di laptop lain menggunakan AI assistant (Antigravity, Cursor, Claude Code, Copilot, dll.), cukup berikan instruksi seperti:

> *"Baca file `AGENT.md` terlebih dahulu. Kita sedang mengerjakan **Tahap X**. Kerjakan hanya checklist di Tahap X sesuai kontrak skema dan aturan desain di `AGENT.md`, jalankan `flutter analyze` & `flutter test`, lalu centang item yang sudah selesai di `AGENT.md`."*

### Checklist Wajib Sebelum `git push`
1. Jalankan `flutter analyze` → pastikan **0 error, 0 warning**.
2. Jalankan `flutter test` → pastikan **semua test hijau**.
3. Perbarui tanda `[x]` di Bagian 6 `AGENT.md` untuk item yang sudah selesai dikerjakan.
4. Gunakan pesan commit yang jelas per tahap, contoh:
   - `feat(stage-1): foundation theme, atk models, atomic sale service & android gradle fix`
   - `feat(stage-2): product inventory, quick restock & barcode scanner`
   - `feat(stage-3): atk pos cashier, cash change calculator & digital receipt`
   - `feat(stage-4): dashboard sync, sale history void & store settings`
