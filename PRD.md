# PRD — SAH Keuangan

> **Cakupan:** dokumen ini merangkum aturan dan perilaku yang sudah ada (as-is) berdasarkan `README.md` dan kode saat ini. Persona pengguna dan pernyataan masalah adalah rangkuman tujuan produk, bukan hasil riset pasar. Backlog di bagian akhir sengaja dikosongkan.

## 1. Ringkasan Produk & Identitas Aplikasi

| Atribut | Nilai |
|---|---|
| Nama produk yang tampil | **SAH Keuangan** |
| Deskripsi/identitas About | **Aplikasi Pencatat Keuangan Pribadi** |
| Android application ID/package | `com.sah_project_one` |
| Versi yang dinyatakan di `pubspec.yaml` | `3.0.0+3` |
| Runtime/UI | Flutter dan Dart |
| Basis penyimpanan transaksi | SQLite lokal (`keuangan_pribadi.db`) |

### Masalah yang diselesaikan

Pengguna membutuhkan satu tempat untuk mencatat arus kas harian, saldo beberapa rekening, serta kewajiban hutang/piutang yang dapat dibayar sebagian atau dicicil. Tanpa pengelompokan per orang dan siklus, pembayaran parsial, jadwal cicilan, bukti bayar, dan laporan periode sulit ditinjau bersama.

### Tujuan utama

- Mencatat pemasukan/pengeluaran dan perubahan saldo rekening secara lokal.
- Mengelola hutang/piutang per orang dan siklus, termasuk cicilan, uang muka, pembayaran, dan bukti.
- Menyajikan laporan yang membedakan arus kas rutin dari arus kas yang bersumber dari hutang/piutang.
- Menyediakan ekspor/pemulihan data melalui backup Google Drive dan profil opsional Google.
- Menyediakan penguncian aplikasi lokal dengan PIN serta pencatatan transaksi dari notifikasi di Android.

Login cloud tidak diwajibkan untuk pencatatan dasar. Data transaksi tidak disinkronkan langsung ke Firestore. Backup Drive merupakan proses backup/restore, bukan sinkronisasi transaksi dua arah.

## 2. Arsitektur Kode & Peta File

### 2.1 Struktur arsitektur

`lib/main.dart` menjalankan `AplikasiKeuangan` dari `lib/aplikasi_keuangan.dart`. File tersebut menjadi library utama Flutter dan mendaftarkan file-file menggunakan `part`; karena itu, bagian halaman utama dapat mengakses state privat yang sama tanpa membentuk modul Dart independen. `DBHelper` merupakan lapisan SQLite dan menyimpan seluruh jenis transaksi pada database yang sama; pemisahan transaksi harian, tagihan, serta dashboard dilakukan pada lapisan tampilan/kueri.

### 2.2 Semua file Dart di `lib/`

| File | Peran |
|---|---|
| `lib/main.dart` | Entry point; memanggil `runApp(const AplikasiKeuangan())`. |
| `lib/aplikasi_keuangan.dart` | Root aplikasi, tema, preferensi bahasa/tampilan, MaterialApp, serta daftar `part` yang membentuk UI utama. |
| `lib/halaman_utama.dart` | Widget/state utama, data halaman, inisialisasi SQLite, serta pengikatan auto-backup dan notifikasi. |
| `lib/db_helper.dart` | Database SQLite: pembuatan/migrasi tabel, validasi transaksi/tagihan, operasi CRUD, arus kas otomatis, dan serialisasi/pemulihan backup. |
| `lib/komponen_bersama.dart` | Tipe callback antarbagian UI, enum periode, utilitas input/warna dan komponen/animasi grafik bersama. |
| `lib/bukti_pembayaran.dart` | Dialog konfirmasi pembayaran, pemilihan/validasi bukti, dan tampilan bukti. |
| `lib/detail_hutang_piutang.dart` | Halaman detail transaksi hutang/piutang dan riwayat pembayaran/cicilan. |
| `lib/daftar_produk.dart` | Halaman penuh pencarian dan pengelolaan katalog produk Toko. |
| `lib/detail_rekap_toko.dart` | Halaman rekap Toko dengan filter periode, ringkasan penjualan, grafik, dan peringkat produk. |
| `lib/access_gate.dart` | Layar pembuka dan gerbang PIN; mengunci ulang saat aplikasi kembali aktif serta menangani tautan pemulihan. |
| `lib/app_security.dart` | Aturan PIN, PBKDF2-HMAC-SHA256, perbandingan hash, serta penyimpanan aman perangkat. |
| `lib/pemulihan_pin.dart` | Pendaftaran dan verifikasi akun Google/tautan email untuk pemulihan PIN. |
| `lib/user_account_service.dart` | Login Google/Firebase, profil Cloud Firestore, dan cache lokal nomor telepon. |
| `lib/user_menu.dart` | Menu pengguna, halaman profil, pengaturan tampilan, notifikasi, keamanan, serta backup Google Drive. |
| `lib/google_drive_backup.dart` | Pembuatan/pemulihan payload backup, bundel foto profil, dan komunikasi Google Drive API. |
| `lib/layanan_auto_backup.dart` | Antrean perubahan, debounce, unggah otomatis, pengaturan per akun, dan pemulihan otomatis jika database kosong. |
| `lib/foto_profil_lokal.dart` | Penyimpanan foto profil di direktori dokumen aplikasi dan path-nya di preferensi lokal. |
| `lib/localization.dart` | Fungsi terjemahan/fallback, pemilihan label berdasarkan locale, dan widget `Text.label`. |
| `lib/label_aplikasi.dart` | Peta teks UI berbentuk `String` key ke pasangan nilai `id` dan `en`. Key teks asli menjadi lookup; README mewajibkan key tersebut tidak diubah saat menambah/memperbarui terjemahan. |
| `lib/ikon_judul_appbar.dart` | Helper tampilan judul AppBar berikon. |
| `lib/about_aplikasi.dart` | Halaman Tentang Aplikasi, identitas, versi aplikasi, dan ringkasan pembaruan. |

#### Semua file `part` di `lib/halaman_utama/`

Seluruh file berikut menggunakan `part of '../aplikasi_keuangan.dart'` dan beroperasi pada state privat `_HalamanUtamaState`.

| File | Peran |
|---|---|
| `lib/halaman_utama/data_halaman_utama.dart` | Memuat dan mempartisi data transaksi, tagihan, rekening, cicilan, jadwal, transfer, serta mengimpor notifikasi tertunda. |
| `lib/halaman_utama/tampilan_halaman_utama.dart` | Menyusun scaffold halaman utama, AppBar, FAB, empat tab standar dan tab Toko opsional, serta navigasi bawah. |
| `lib/halaman_utama/transaksi_harian.dart` | Tab daftar arus kas harian dan pemilihan rentang filter tanggal. |
| `lib/halaman_utama/detail_transaksi_harian.dart` | Navigasi/detail transaksi harian dan aksi ubah/hapus dengan konfirmasi. |
| `lib/halaman_utama/tab_hutang.dart` | Ringkasan total hutang/piutang dan pilihan daftar belum/sudah lunas. |
| `lib/halaman_utama/daftar_tagihan.dart` | Daftar tagihan yang dikelompokkan per orang/siklus dan pemetaan pembayaran ke kelompoknya. |
| `lib/halaman_utama/detail_orang.dart` | Detail orang: kontak, ringkasan kelompok, daftar tagihan, dan riwayat pembayaran. |
| `lib/halaman_utama/arus_tagihan.dart` | Form/dialog untuk mencatat arus/pembayaran tagihan dan opsi dampak rekening. |
| `lib/halaman_utama/aksi_tagihan.dart` | Pelunasan kelompok, penghitungan sisa, dan penghapusan transaksi/pembayaran tagihan. |
| `lib/halaman_utama/aksi_kelompok_tagihan.dart` | Ubah nama/kontak kelompok orang serta konfirmasi penghapusan kelompok/siklus. |
| `lib/halaman_utama/form_tambah_transaksi.dart` | Form transaksi baru, kategori/rekening, dampak saldo, uang muka, bunga, dan penyusunan jadwal cicilan. |
| `lib/halaman_utama/form_transaksi.dart` | Form edit transaksi yang sudah ada. |
| `lib/halaman_utama/pembayaran_tagihan.dart` | Total tagihan dan operasi jadwal/pembayaran cicilan: tambah, ubah, hapus, serta detail. |
| `lib/halaman_utama/komponen_transaksi.dart` | Kartu transaksi, format tanggal/nominal, pemilihan/ikon kategori, serta pengelolaan kategori buatan. |
| `lib/halaman_utama/tab_rekening.dart` | Tab daftar rekening, saldo dan pilihan aksi rekening/transfer. |
| `lib/halaman_utama/tab_toko.dart` | Tab ringkasan dan riwayat penjualan, form penjualan, serta navigasi ke katalog produk. |
| `lib/halaman_utama/rekening.dart` | Form tambah/ubah/hapus rekening, saldo awal, dan pindah saldo. |
| `lib/halaman_utama/laporan.dart` | Rentang periode bulanan/tahunan/custom, ringkasan tahunan, aktivitas, serta hitungan laporan. |
| `lib/halaman_utama/dashboard.dart` | Kartu/visualisasi dashboard dan daftar pengeluaran utama. |
| `lib/halaman_utama/detail_rekap.dart` | Detail rekap bulanan dengan tab grafik, kategori, dan judul/keterangan. |
| `lib/halaman_utama/navigasi_pengguna.dart` | Navigasi ke menu pengguna dan pemilih tahun/rentang tanggal laporan. |
| `lib/halaman_utama/kontak_whatsapp.dart` | Pemilihan kontak, validasi nomor, penyusunan pesan dan pembukaan WhatsApp. |

### 2.3 Package utama dari `pubspec.yaml`

Versi merupakan constraint yang dideklarasikan di manifest. Dependency transitif/resolusi aktual berada di `pubspec.lock`.
Manifest menetapkan Dart SDK `^3.13.7` dan versi aplikasi `3.0.0+3`.

| Package | Versi/SDK | Fungsi di aplikasi |
|---|---:|---|
| `flutter` | SDK | Framework UI dan runtime. |
| `flutter_localizations` | SDK | Dukungan locale Flutter. |
| `cupertino_icons` | `^2.0.0` | Ikon Cupertino. |
| `sqflite` | `^2.4.6` | SQLite lokal. |
| `path` | `^1.9.1` | Manipulasi path. |
| `intl` | `^0.20.3` | Format tanggal dan mata uang. |
| `google_sign_in` | `^6.2.2` | Login Google dan otorisasi Drive. |
| `http` | `^1.6.0` | Panggilan REST Google Drive. |
| `flutter_secure_storage` | `9.2.4` | Penyimpanan lokal aman. |
| `cryptography` | `2.9.0` | Derivasi hash PIN. |
| `shared_preferences` | `^2.5.6` | Preferensi dan antrean/status ringan lokal. |
| `firebase_core` | `^5.2.0` | Inisialisasi Firebase. |
| `firebase_auth` | `^7.1.0` | Autentikasi Google dan email-link. |
| `cloud_firestore` | `^7.2.0` | Dokumen profil cloud. |
| `app_links` | `^7.2.2` | Tautan masuk/pemulihan aplikasi. |
| `image_picker` | `^1.2.4` | Pemilihan foto/bukti. |
| `path_provider` | `^2.1.5` | Direktori file aplikasi. |
| `flutter_contacts` | `^2.6.0` | Akses pemilihan kontak. |
| `url_launcher` | `^6.3.3` | Membuka WhatsApp/tautan eksternal. |
| `package_info_plus` | `^9.0.1` | Versi/build pada About. |
| `flutter_test` | SDK (dev) | Tes Flutter. |
| `flutter_lints` | `^6.0.0` (dev) | Aturan lint. |
| `sqflite_common_ffi` | `^2.4.7` (dev) | Backend SQLite FFI untuk pengujian. |

Integrasi Android khusus berada di `android/app/src/main/kotlin/` (Kotlin/JVM 17; tes native memakai JUnit `4.13.2`). Android `applicationId` adalah `com.sah_project_one`; namespace Kotlin dan channel method tetap memakai nama lama yang tercantum di konfigurasi/kode. Jangan menyamakan atau mengganti ketiganya tanpa meninjau deep link, channel, penandatanganan, serta jalur migrasi aplikasi.

Direktori pendukung: `assets/` berisi ikon dan font lokal; `android/` berisi project native/manifest dan Notification Listener; `web/` berisi shell, manifest, dan ikon web; `test/` berisi pengujian Dart/widget/database/layanan; `tool/` berisi generator ikon launcher.

## 3. Skema Database SQLite & Format Cadangan v8

### 3.1 Database dan migrasi

- File database: `keuangan_pribadi.db`, dikelola singleton `DBHelper` di `lib/db_helper.dart`.
- Versi SQLite saat ini: **26**.
- Foreign key diaktifkan melalui `PRAGMA foreign_keys = ON`.
- Upgrade dijalankan melalui `onUpgrade`; penambahan field/tabel tidak dilakukan dengan mengubah definisi dokumentasi saja. Migrasi kategori, siklus, dan arus kas turunan mempertahankan makna data lama.
- Tipe `INTEGER`, `TEXT`, nullability, default, indeks, serta foreign key di bawah menggambarkan skema akhir. Kolom tanpa `NOT NULL` dapat bernilai `NULL`.

### 3.2 Seluruh tabel dan kolom

#### `transaksi`

Tabel utama untuk pemasukan, pengeluaran, hutang, piutang, serta transaksi kas turunan yang terhubung ke sumber hutang/pembayaran.

| Kolom | Tipe dan aturan |
|---|---|
| `id` | `INTEGER PRIMARY KEY AUTOINCREMENT` |
| `judul` | `TEXT` |
| `nominal` | `INTEGER` |
| `jenis` | `TEXT`; nilai aplikasi: `pemasukan`, `pengeluaran`, `hutang`, `piutang` |
| `rekening_id` | `INTEGER`, FK ke `rekening(id)` |
| `kategori` | `TEXT` |
| `kategori_ikon` | `TEXT` |
| `nama_orang` | `TEXT` |
| `nomor_hp` | `TEXT` |
| `tanggal` | `TEXT` |
| `dibuat_pada` | `TEXT` |
| `lunas` | `INTEGER`; komentar skema: `0` belum lunas, `1` lunas untuk hutang/piutang |
| `ditandai_lunas` | `INTEGER NOT NULL DEFAULT 0` |
| `ditandai_lunas_pada` | `TEXT` |
| `uang_muka` | `INTEGER NOT NULL DEFAULT 0` |
| `bunga_cicilan` | `INTEGER NOT NULL DEFAULT 0` |
| `siklus_tagihan` | `INTEGER NOT NULL DEFAULT 0` |
| `pengaruhi_saldo` | `INTEGER NOT NULL DEFAULT 0`; semantik aplikasi `0/1` |
| `is_arus_kas_hutang` | `INTEGER NOT NULL DEFAULT 0`; penanda arus kas otomatis dari tagihan/pembayaran |
| `sumber_hutang_id` | `INTEGER`, FK ke `transaksi(id) ON DELETE CASCADE` |
| `sumber_angsuran_id` | `INTEGER`, FK ke `angsuran(id) ON DELETE CASCADE` |
| `sumber_pembayaran_id` | `INTEGER`, FK ke `pembayaran_kelompok(id) ON DELETE CASCADE` |

Masing-masing kolom `sumber_hutang_id`, `sumber_angsuran_id`, dan `sumber_pembayaran_id` mempunyai unique index terpisah. Nilai sumber dipakai untuk mengubah/menghapus arus kas turunan melalui sumbernya, bukan sebagai transaksi manual mandiri.

#### `rekening`

| Kolom | Tipe dan aturan |
|---|---|
| `id` | `INTEGER PRIMARY KEY AUTOINCREMENT` |
| `nama` | `TEXT NOT NULL COLLATE NOCASE UNIQUE` |
| `saldo_awal` | `INTEGER NOT NULL DEFAULT 0` |
| `dibuat_pada` | `TEXT NOT NULL` |

Database baru otomatis membuat rekening bernama `Kas`.

#### `transfer`

| Kolom | Tipe dan aturan |
|---|---|
| `id` | `INTEGER PRIMARY KEY AUTOINCREMENT` |
| `rekening_asal_id` | `INTEGER NOT NULL`, FK ke `rekening(id)` |
| `rekening_tujuan_id` | `INTEGER NOT NULL`, FK ke `rekening(id)` |
| `nominal` | `INTEGER NOT NULL` |
| `tanggal` | `TEXT NOT NULL` |
| `keterangan` | `TEXT NOT NULL` |

#### `angsuran`

| Kolom | Tipe dan aturan |
|---|---|
| `id` | `INTEGER PRIMARY KEY AUTOINCREMENT` |
| `transaksi_id` | `INTEGER NOT NULL`, FK ke `transaksi(id) ON DELETE CASCADE` |
| `nominal` | `INTEGER NOT NULL` |
| `tanggal` | `TEXT NOT NULL` |
| `keterangan` | `TEXT NOT NULL DEFAULT ''` |
| `gunakan_nomor_urut` | `INTEGER NOT NULL DEFAULT 1` |
| `dibuat_pada` | `TEXT` |
| `arus_pembayaran_id` | `INTEGER` |
| `pelunasan_checkbox` | `INTEGER NOT NULL DEFAULT 0`; unique partial index pada `transaksi_id` untuk baris bernilai `1` |
| `bukti_pembayaran` | `TEXT` |
| `pengaruhi_saldo` | `INTEGER NOT NULL DEFAULT 0`; semantik aplikasi `0/1` |
| `rekening_id` | `INTEGER`, FK ke `rekening(id)` |

#### `jadwal_angsuran`

| Kolom | Tipe dan aturan |
|---|---|
| `id` | `INTEGER PRIMARY KEY AUTOINCREMENT` |
| `transaksi_id` | `INTEGER NOT NULL`, FK ke `transaksi(id) ON DELETE CASCADE` |
| `nomor` | `INTEGER NOT NULL` |
| `nominal` | `INTEGER NOT NULL` |
| `tanggal_jatuh_tempo` | `TEXT NOT NULL` |
| `angsuran_id` | `INTEGER UNIQUE`, FK ke `angsuran(id) ON DELETE SET NULL` |

#### `pembayaran_kelompok`

| Kolom | Tipe dan aturan |
|---|---|
| `id` | `INTEGER PRIMARY KEY AUTOINCREMENT` |
| `nama_kunci` | `TEXT NOT NULL`; nama dinormalisasi dengan trim dan huruf kecil |
| `jenis` | `TEXT NOT NULL CHECK (jenis IN ('hutang', 'piutang'))` |
| `siklus_tagihan` | `INTEGER NOT NULL` |
| `nominal` | `INTEGER NOT NULL CHECK (nominal > 0)` |
| `tanggal` | `TEXT NOT NULL` |
| `dibuat_pada` | `TEXT NOT NULL` |
| `pengaruhi_saldo` | `INTEGER NOT NULL DEFAULT 0`; semantik aplikasi `0/1` |
| `rekening_id` | `INTEGER`, FK ke `rekening(id)` |
| `bukti_pembayaran` | `TEXT` |
| `keterangan` | `TEXT NOT NULL DEFAULT 'Pembayaran'` |

#### `kategori_buatan`

| Kolom | Tipe dan aturan |
|---|---|
| `kunci` | `TEXT PRIMARY KEY NOT NULL`; hasil normalisasi nama kategori |
| `nama` | `TEXT NOT NULL` |
| `ikon` | `TEXT NOT NULL` |

#### `sumber_notifikasi`

| Kolom | Tipe dan aturan |
|---|---|
| `notification_id` | `TEXT PRIMARY KEY`; ID notifikasi yang telah diimpor untuk mencegah duplikasi |

#### `produk_jualan` dan `penjualan`

SQLite versi 26 menyimpan katalog berdasarkan `nama_kunci` unik (nama di-trim
dan diubah ke huruf kecil), beserta harga default, `is_produk_fisik`, `stok`,
dan waktu pembuatan. Produk digital memiliki stok nol.
Penjualan menyimpan nama dan total harga saat transaksi, `qty`, `sn` opsional,
`potong_rekening_modal`, rekening modal, rekening
tujuan untuk penjualan lunas, atau nama pembeli dan FK unik ke transaksi piutang
untuk kasbon, serta tanggal dan waktu pembuatan. Penjualan fisik menyimpan
`produk_fisik_id` agar stok dapat dikembalikan meskipun nama katalog berubah.
Produk fisik tidak dapat dihapus atau diubah menjadi digital selama ada
penjualan terkait yang masih dapat dibatalkan; setelah itu referensi boleh
dilepas tanpa menghapus riwayat. Rekening dan piutang yang
dirujuk tidak dapat dihapus terpisah dari penjualannya.
Saldo rekening dihitung dari transaksi, transfer, dan penjualan; penjualan tidak
ditambahkan ke arus kas harian. Perubahan dan penghapusan penjualan dibatasi
24 jam dan ditolak jika piutang telah dibayar atau ditandai lunas. Pembayaran
kelompok pada siklus piutang juga mencegah perubahan atau penghapusan sampai
pembayaran tersebut dihapus. Penjualan dengan jadwal cicilan tidak dapat
diubah agar jadwal tidak hilang.

### 3.3 Format payload backup versi 8

`DBHelper.buatDataCadangan()` membaca tabel secara konsisten di transaksi SQLite dan menghasilkan objek JSON berikut. `DataCadanganDenganFoto` kemudian menambahkan `foto_profil`.

```json
{
  "format": "pencatat-keuangan",
  "versi": 8,
  "dibuat_pada": "<waktu ISO-8601 UTC>",
  "transaksi": [],
  "angsuran": [],
  "pembayaran_kelompok": [],
  "jadwal_angsuran": [],
  "rekening": [],
  "transfer": [],
  "kategori_buatan": [],
  "penjualan": [],
  "produk_jualan": [],
  "foto_profil": {
    "uid": "<UID Google pemilik>",
    "data": "<base64 foto>"
  }
}
```

`foto_profil.data` bernilai `null` bila tidak ada foto lokal. Setiap array berisi record tabel dengan kolom-kolom yang relevan di atas, termasuk ID dan relasi yang dibutuhkan untuk memulihkan data. Teks bukti pembayaran tersimpan sebagai data gambar terenkode pada kolom `bukti_pembayaran`. JSON backup tidak menyertakan pengaturan aplikasi, PIN/hash PIN, identitas pemulihan lokal, aturan notifikasi, atau antrean notifikasi Android.

#### Kompatibilitas dan aturan pemulihan

- Implementasi ini menerima format `pencatat-keuangan` versi **1–8**; `transaksi` dan `angsuran` harus berupa daftar yang valid.
- Versi 1 tidak memiliki `pembayaran_kelompok`; saat restore tabel tersebut dianggap kosong. Untuk versi 2–8, daftar pembayaran kelompok diwajibkan oleh validator.
- `jadwal_angsuran`, `rekening`, dan `transfer` yang tidak tersedia pada cadangan lama diperlakukan sebagai daftar kosong. Jika rekening kosong, restore membuat rekening `Kas` dan mengaitkan transaksi kas lama yang tidak memiliki rekening ke rekening default.
- `kategori_buatan` diwajibkan untuk versi 5–8. Pada versi 1–4, daftar kategori buatan diimpor dari kategori transaksi yang memenuhi syarat; transaksi lama tidak ditulis ulang hanya karena kategori dihapus dari daftar.
- `penjualan` dan `produk_jualan` diwajibkan untuk versi 6–8; versi 1–5 dipulihkan dengan kedua tabel kosong. Versi 6 dipulihkan sebagai produk digital tanpa stok, jumlah satu, dan potongan rekening modal aktif. Versi 1–7 dipulihkan dengan SN kosong.
- Data hutang/piutang lama yang belum mempunyai `siklus_tagihan` dipisahkan/ditata ulang melalui migrasi siklus. Campuran data tagihan dengan dan tanpa siklus pada payload yang sama ditolak validator.
- Payload divalidasi sebelum diimpor, termasuk tipe/keunikan ID, referensi rekening/transaksi, bukti gambar, jadwal, dan konsistensi transaksi arus kas turunan. Restore data database dilakukan dalam transaksi SQLite.
- Cadangan yang membawa foto harus cocok dengan UID aktif; foto harus valid dan maksimum 5 MB. Cadangan lama tanpa kunci `foto_profil` tidak mengubah foto yang sudah ada di perangkat. Pemulihan database selesai sebelum penggantian foto lokal, sehingga kegagalan langkah foto dapat menjadi pemulihan parsial yang dilaporkan.
- Aplikasi ini dapat membaca backup versi 1–7, tetapi aplikasi versi lama tidak dapat membaca backup versi 8. Backup Drive baru memperbarui satu file tetap di `appDataFolder`.

## 4. Spesifikasi Fitur & Aturan Bisnis Kritis (As-Is)

### 4.1 Transaksi Harian & Rekening

- Jenis transaksi kas manual: pemasukan dan pengeluaran. Nilai nominal disimpan sebagai bilangan integer dan diformat sebagai Rupiah (`id_ID`).
- Transaksi dibuka dari daftar harian untuk melihat rekening, judul, kategori, nominal, dan tanggal. Edit/hapus tersedia dari detail; penghapusan meminta konfirmasi.
- Transaksi harian biasa dapat diubah hanya dalam **24 jam** sejak `dibuat_pada` yang valid. Transaksi yang merupakan arus kas turunan hutang/piutang tidak diedit/dihapus sebagai transaksi kas mandiri; ubah melalui sumbernya.
- Kategori bawaan dan kategori buatan tersedia. Kategori buatan yang dihapus dari daftar tidak menghapus atau mengubah kategori pada transaksi lama. Migrasi dan restore lama dapat membangun kembali daftar kategori dari transaksi lama. Kategori arus kas otomatis memakai label **Hutang** atau **Piutang** menurut jenis tagihan asal; kategori transaksi manual tidak diubah oleh migrasi tersebut.
- Rekening awal `Kas` otomatis tersedia. Pengguna dapat menambah/mengubah nama, mengubah saldo awal, menghapus rekening, dan mentransfer saldo antarrekening. Nama rekening unik tanpa membedakan kapitalisasi.
- Tanpa filter tanggal, saldo tab transaksi adalah saldo rekening saat ini. Saat filter aktif, sisa saldo yang ditampilkan adalah pemasukan dikurangi pengeluaran di rentang tersebut, **tanpa saldo awal/periode sebelumnya**.
- Pembayaran/arus kas tagihan hanya mengubah rekening apabila `pengaruhi_saldo = 1` dan rekening valid dipilih. Arus kas turunan dihubungkan ke sumber agar perubahan/penghapusan sumber menjaga konsistensi saldo.

### 4.2 Hutang & Piutang Per Orang, Siklus, Cicilan, DP, dan Kredit Kelebihan Bayar

#### Pengelompokan dan status

- Tagihan dikelompokkan berdasarkan nama orang yang dinormalisasi (trim dan lowercase), jenis (`hutang`/`piutang`), serta `siklus_tagihan`.
- Pembayaran kelompok non-cicilan menurunkan sisa kelompok, tetapi **tidak mengubah status lunas masing-masing transaksi asal**. Pembayaran parsial terlihat di riwayat/pembayaran dan sisa transaksi tetap ada di daftar Belum dibayar.
- Daftar orang berstatus Sudah dibayar hanya menampilkan kelompok yang seluruh tagihannya lunas. Filter status pada detail orang terpisah dari filter daftar orang.
- Setelah satu kelompok lunas, tagihan baru untuk orang dan jenis sama masuk kelompok/siklus baru. Tagihan lama lunas dan belum lunas tetap terpisah pada data lama.
- Tombol **Terima**/**Memberikan** mengikuti konteks: pada hutang, Terima membuat hutang baru dan Memberikan mencatat pembayaran; pada piutang, Memberikan membuat piutang baru dan Terima mencatat pembayaran.
- Pembayaran non-cicilan tidak boleh melebihi sisa tagihan non-cicilan. Pelunasan kelompok tidak mencakup jadwal cicilan.
- Pembayaran non-cicilan dapat dihapus dalam **24 jam** sejak dicatat. Catatan lama tanpa `dibuat_pada` yang dapat diverifikasi tidak dapat dihapus melalui aksi ini.
- Catatan terakhir dalam kelompok yang mempunyai pembayaran kelompok tidak dapat dipindah/dihapus sendiri. Menghapus kelompok setelah konfirmasi menghapus transaksi serta riwayat pembayaran dan arus kas terkait, membatalkan dampak pembayaran pada saldo.

#### Dampak arus kas

- Saat menambah hutang/piutang, pilihan **Pengaruhi saldo rekening / arus kas** aktif secara default dan rekening dipilih.
- Membuat hutang dengan dampak saldo mencatat arus kas **pemasukan**; membuat piutang dengan dampak saldo mencatat **pengeluaran**.
- Membayar hutang mencatat arus kas **pengeluaran**; menerima pembayaran piutang mencatat **pemasukan**.
- Pembayaran kelompok dan cicilan mempunyai pilihan pengaruh saldo/rekening sendiri, termasuk untuk catatan lama; pilihan aktif secara default.
- Jika pengaruh saldo dimatikan, tagihan/pembayaran tetap tercatat, tetapi tidak menambah/mengurangi rekening melalui arus kas turunan.

#### Cicilan, uang muka, dan pembayaran

- Formulir mendukung jadwal otomatis atau nominal bulanan yang ditentukan pengguna, jumlah bulan, tanggal cicilan pertama, uang muka, dan bunga jika total jadwal manual melebihi pokok.
- Rencana cicilan membatasi jumlah bulan maksimum **600** pada generator form. Jadwal dan transaksi yang dibuat bersama divalidasi pada database.
- Uang muka langsung disimpan sebagai pembayaran pada tanggal tagihan, walaupun pengaruh saldo tagihan dinonaktifkan. Jika pengaruh saldo aktif, pembayaran uang muka juga menghasilkan arus kas berlawanan pada rekening yang dipilih.
- Pembuatan tagihan, jadwal, dan pembayaran uang muka dilakukan **atomik** dalam satu transaksi database. Uang muka pada catatan lama tidak otomatis dianggap sebagai pembayaran; periksa riwayat pembayaran.
- Jadwal cicilan ditandai telah dibayar melalui detail transaksi. Pembayaran melalui form, pembayaran uang muka, dan pencentangan jadwal meminta konfirmasi; pembatalan centang meminta konfirmasi dan menghapus bukti pembayaran terkait.
- Hutang/piutang yang belum lunas dapat diubah kapan saja dengan batasan: jika sudah mempunyai cicilan, jenis tidak dapat diubah dan nominal tidak boleh lebih kecil dari total cicilan; setelah 24 jam tagihan tidak dapat diubah menjadi transaksi kas; transaksi yang sudah dibayar tidak dapat diubah.
- Hutang/piutang yang belum lunas dapat dihapus satu per satu dari formulir ubah pada Detail Orang setelah konfirmasi; penghapusan mencakup riwayat pembayarannya dan mengikuti batasan pembayaran kelompok yang berlaku.
- Riwayat cicilan dapat diubah/dihapus; total pembayaran dan status tagihan dihitung ulang. Penghapusan transaksi lunas menghapus seluruh riwayat cicilan dan mengecualikan transaksi dari laporan.
- Pembayaran kelompok dapat dihapus dalam batas waktu 24 jam. Menghapus pembayaran atau kelompoknya juga menghapus bukti dan arus kas turunannya bila ada.

#### Bukti pembayaran dan kelebihan bayar

- Bukti pembayaran bersifat opsional, hanya PNG/JPG yang valid, dengan ukuran maksimum **5 MB**. Bukti disimpan bersama pembayaran, dapat dilihat dari riwayat, ikut backup, dan terhapus ketika pembayaran terkait dihapus/dibatalkan.
- Jika perubahan nilai/tagihan menghasilkan pembayaran berlebih, kelebihan ditampilkan sebagai **kredit pada siklus tersebut** dan tidak dialihkan ke siklus berikutnya.

### 4.3 Dashboard & Analitik

- Dashboard mempunyai pilihan **Realtime** (bulan berjalan), **Tahunan**, dan **Custom**. Tab periode tetap terlihat saat konten dashboard digulir.
- Grafik menampilkan pemasukan, pengeluaran, dan selisih, termasuk selisih negatif. Ringkasan menampilkan sisa pemasukan dikurangi pengeluaran dan pengeluaran per kategori.
- Rincian dashboard menyajikan nominal dan persentase per kelompok; grafik perbandingan bulan menampilkan total pemasukan dan pengeluaran untuk periode yang dipilih.
- Jika sisa saldo negatif, nilainya tetap terlihat di rincian, tetapi bukan irisan diagram donat; persentase diagram dihitung dari nilai positif yang dapat digambarkan.
- Label pada diagram donat arus kas memiliki titik berwarna di antara teks dan garis penghubung, sesuai warna irisannya pada kedua sisi grafik.
- Pada tahunan, bulan dapat dibuka ke detail rekap dengan tab Grafik, Kategori, dan Judul/Keterangan.
- Rata-rata harian pada rekap bulanan dihitung dari jumlah **tanggal unik** yang memiliki transaksi pemasukan dan pengeluaran; hari aktif pemasukan dan pengeluaran dihitung terpisah.
- Batang visual rincian kategori/judul dibandingkan terhadap nominal maksimum di kelompok pemasukan atau pengeluaran masing-masing.
- Arus kas otomatis dari hutang/piutang (termasuk pembayaran) **dikecualikan dari analisis rutin** Realtime, Tahunan, dan Custom. Arus tersebut tetap memengaruhi saldo rekening. Transfer muncul pada aktivitas periode, bukan sebagai pemasukan/pengeluaran biasa.
- Animasi grafik menghormati preferensi sistem untuk mengurangi gerakan.

### 4.4 Pencatatan Notifikasi Otomatis (Android)

- Pengguna harus mengaktifkan fitur dan memberi akses Notification Listener Android. Pemrosesan dilakukan pada perangkat; isi notifikasi tidak disimpan otomatis atau dikirim.
- Pola bawaan yang didokumentasikan mengenali transfer GoPay terkirim dan dana masuk BRImo. Format lain mungkin tidak dikenali.
- Aturan khusus berisi aplikasi/package, kata kunci tetap dan arah pemasukan/pengeluaran. Kata kunci tidak peka kapitalisasi dan hanya berlaku untuk notifikasi baru.
- Aturan tersimpan di Android SharedPreferences, bukan di backup Drive. Pemilih aplikasi hanya membaca aplikasi yang bisa dibuka dari launcher; daftar tidak dikirim.
- Aturan cocok diprioritaskan di atas pola bawaan. Jika beberapa aturan cocok dengan arah berbeda atau nilai Rp/IDR tidak jelas/ambigu, transaksi tidak dicatat.
- Listener hanya mencatat jika nominal dan arah dapat dipastikan. Catatan memakai rekening pertama dan kategori `Lainnya`, serta memiliki sumber notifikasi untuk mencegah duplikasi.
- Jika database belum tersedia/siap saat notifikasi masuk, hasil parsing masuk antrean lokal sementara (maksimum **200**). Aplikasi mengimpornya saat database siap dan mengakui ID yang berhasil.

### 4.5 Keamanan PIN & Pemulihan

- PIN enam digit disimpan **bukan sebagai teks biasa**: salt acak 16 byte dan PBKDF2-HMAC-SHA256 sebanyak 120.000 iterasi, hash 256-bit, dalam Flutter Secure Storage (Android encrypted shared preferences).
- PIN aktif mengunci aplikasi ketika kembali setelah berpindah ke aplikasi lain. PIN yang sudah tersimpan tetap dapat membuka aplikasi walaupun akun profil sedang keluar.
- Mengatur, mengubah, atau menghapus PIN mensyaratkan login Google profil. Pemulihan harus didaftarkan terlebih dahulu dengan akun Google yang sama; jika belum didaftarkan sebelum PIN terlupa, tidak ada reset dengan akun tersebut.
- Pemulihan menerima verifikasi Google atau tautan email Firebase satu kali. Tautan harus cocok dengan akun/UID pemulihan yang tersimpan dan diverifikasi sebelum pengguna mengatur PIN baru.
- Identitas pemulihan, PIN, dan penanda permintaan pemulihan disimpan lokal secara aman dan tidak dimasukkan ke backup Google Drive.
- Gerbang PIN membatasi akses melalui UI, tetapi **tidak mengenkripsi seluruh file database SQLite**.

### 4.6 Auto-Backup Google Drive `appDataFolder` & Profil Firestore

#### Auto-backup dan restore

- Tersedia di Android melalui **Pengguna > Data pengguna > Cadangan Google Drive** setelah masuk dengan akun Google profil. Akun Drive harus sama dengan email profil dan izin Drive harus diberikan.
- Sakelar auto-backup aktif secara default per UID; pengguna dapat menonaktifkannya. Setelah perubahan data, unggah dijadwalkan setelah **6 detik tanpa perubahan**.
- Saat nonaktif atau offline, perubahan tetap diantrikan; unggahan yang sudah berjalan mungkin tetap selesai. Kegagalan koneksi dicoba kembali saat aplikasi aktif kembali atau akun Drive terhubung.
- File tetap bernama `pencatat-keuangan-backup.json` di Google Drive `appDataFolder`; backup berikut memperbarui file tersebut. File tidak tampil di daftar file Drive normal.
- Backup v5 menyertakan tabel transaksi, angsuran, pembayaran kelompok, jadwal, rekening, transfer, kategori buatan, bukti pembayaran, serta foto profil lokal yang ada.
- Restore otomatis dijalankan ketika aplikasi dibuka/login hanya jika tidak ada data lokal untuk dipulihkan. Rekening Kas dengan saldo awal yang diubah dan kategori buatan dianggap sebagai data, sehingga mencegah restore otomatis menimpa keadaan tersebut.
- Restore manual meminta konfirmasi dan mengganti seluruh data lokal. Foto ikut diganti bila payload memilikinya; backup lama tanpa foto tidak mengubah foto lokal.

#### Profil Cloud Firestore

- Profil opsional berada pada `users/{uid}`. Data akun memuat UID, nama asal Google, email, foto URL, waktu dibuat/diubah; nama kustom (`namaKustom`) dan nomor telepon dapat diperbarui pengguna.
- Firestore memakai UID akun terautentikasi. README mengatur Security Rules agar pengguna hanya dapat membaca/menulis `users/{uid}` miliknya sendiri.
- Nama dan nomor profil memerlukan koneksi/Firestore untuk penyimpanan awal. Nama kustom dapat dibaca dari cache Firestore; nomor telepon mempunyai fallback di Secure Storage perangkat.
- Perubahan nama, nomor, dan foto disimpan saat pengguna menekan **Simpan profil**. Keluar dengan perubahan yang belum disimpan meminta konfirmasi. Nomor telepon divalidasi sebagai 8–15 digit dengan kode negara opsional.
- Foto pilihan pengguna disimpan sebagai file lokal, bukan foto cloud. Foto dapat dibawa ke perangkat lain sebagai bagian backup Drive; pengguna juga dapat kembali menggunakan foto Google. Perubahan profil di perangkat lain tidak otomatis tersinkron ke perangkat ini.
- Akun profil dan data transaksi mempunyai penyimpanan terpisah. Firestore tidak menyimpan transaksi keuangan.

### 4.7 Preferensi Tampilan & About

- Bahasa dapat dipilih Indonesia atau English; tema mengikuti sistem, terang, atau gelap.
- Ukuran teks: kecil (`0,9`), normal (`1,0`), besar (`1,15`). Pilihan font: bawaan, Serif, Monospace, Lato, atau Roboto Condensed; font tambahan tersedia offline.
- Preferensi bahasa, tema, ukuran teks, dan font tersimpan secara lokal di SharedPreferences.
- Tentang Aplikasi menampilkan nama/deskripsi aplikasi, versi/build dari aplikasi yang terpasang, serta ringkasan penambahan dan perbaikan versi 3.0.0. Isi deskripsi, tanggal rilis, email saran, dan ringkasan berasal dari konstanta `lib/about_aplikasi.dart`; teks UI/terjemahannya memakai jalur label yang dijelaskan di bagian panduan.

## 5. Panduan Eksekusi untuk Pengembangan Berikutnya

Aturan berikut wajib dipertimbangkan sebelum mengubah fitur yang sudah ada atau menambah fitur baru:

1. **Teks UI dan terjemahan**
   - Gunakan pola label yang sudah ada (`Text.label`/`teksLokal`) untuk teks UI.
   - Perbarui `lib/label_aplikasi.dart` dengan pasangan `id` dan `en`. Pertahankan teks key di sebelah kiri; key adalah lookup dan dapat dipakai di banyak lokasi.
   - Untuk teks yang menggunakan jalur lokalisasi lain, periksa `lib/localization.dart`; jangan mengubah label yang tersimpan di data tanpa migrasi data yang disengaja.

2. **Perubahan database**
   - Semua skema dan operasi tulis/baca terpusat di `lib/db_helper.dart`. Jangan hanya mengubah skema `onCreate`: database terpasang harus tetap dapat naik versi melalui `onUpgrade`.
   - Tambah kolom/tabel dengan menaikkan versi database dan menulis migrasi yang aman untuk data lama. Pertahankan foreign key, unique index, aturan penghapusan, default/nullability, serta transaksi atomik yang relevan.
   - Uji database baru dan jalur migrasi versi lama, termasuk arus kas turunan, grup/siklus, jadwal, relasi bukti, dan penghapusan rekening.
   - Jangan mengandalkan nilai uang pecahan floating-point; pola nominal saat ini menggunakan integer Rupiah.

3. **Perubahan format backup**
   - Perubahan tabel/field yang perlu dipertahankan pada lintas perangkat harus ikut dalam `buatDataCadangan`, validator `_validasiDataCadangan`, restore, dan model foto jika sesuai.
   - Naikkan `versi` payload dan pertahankan pembacaan semua versi lama yang masih didukung (saat ini v1–v8). Tetapkan default/import untuk field yang hilang dan validasi konsistensi ID/referensi.
   - Tambah atau perbarui tes `google_drive_backup_test.dart`/tes terkait untuk payload baru dan payload versi lama. Dokumentasikan bahwa backup baru mungkin tidak dapat dibaca oleh versi aplikasi lama.
   - Jangan memasukkan PIN, kredensial, aturan notifikasi lokal, atau preferensi pribadi ke backup tanpa keputusan dan desain privasi tersendiri.

4. **Aturan hutang/piutang dan saldo**
   - Pembayaran harus menjaga jumlah pembayaran, sisa tagihan, siklus, bukti, rekening, dan transaksi arus kas sumber tetap konsisten.
   - Pertahankan sifat atomik untuk rangkaian tagihan + jadwal + uang muka dan operasi lain yang mengubah beberapa tabel.
   - Semua pembayaran meninjau kebijakan konfirmasi, batas edit/hapus 24 jam, aturan efek rekening, dan arus kas turunan.
   - Arus kas otomatis dari tagihan tetap tidak dihitung pada analitik rutin, tetapi perubahan saldo rekening harus tetap benar.

5. **Notifikasi dan keamanan**
   - Pemrosesan isi notifikasi harus tetap on-device, tidak menyimpan isi mentah, tidak mengirim isi ke layanan cloud, dan hanya mencatat nominal/arah yang tidak ambigu.
   - Jangan menyimpan PIN plaintext; jangan melemahkan pembandingan hash, validasi akun pemulihan, verifikasi UID, atau penanganan App Links.
   - Perhatikan batas platform Android serta bahwa PIN merupakan gate UI, bukan enkripsi database.

6. **Profil/cloud dan platform**
   - Firestore profile path tetap ber-UID; perubahan backend perlu mempertahankan least privilege sesuai rules README.
   - Validasi identitas profil/Drive sebelum operasi backup/restore; jangan mengasumsikan email Drive sama dengan profil.
   - Jika menyentuh `applicationId`, namespace Kotlin, MethodChannel, Firebase, atau deep link, periksa panduan konfigurasi di README dan kompatibilitas instalasi/penandatanganan.
   - Gunakan konfigurasi Firebase/OAuth melalui `--dart-define` atau file konfigurasi lokal yang tidak masuk Git. Jangan pernah memasukkan service-account key atau kredensial admin ke aplikasi.
   - Untuk rilis Android, pertahankan application ID dan sertifikat penandatanganan yang sesuai untuk pembaruan aplikasi; naikkan build number setiap rilis.

7. **Tes dan dokumentasi**
   - Tambahkan atau jalankan tes terfokus yang sesuai (`test/` untuk Flutter/SQLite dan `android/app/src/test/` untuk native Kotlin).
   - Perbarui README dan PRD saat aturan bisnis, migrasi, package, batas platform, atau format backup berubah. Jangan mendokumentasikan fitur yang hanya direncanakan seolah sudah tersedia.

## 6. Rencana Pengembang - Fitur Tampilan Transaksi Harian

- **Nama fitur:** Tampilan Langsung Bulan Berjalan & Pengelompokan Accordion Tahun/Bulan pada Tab Transaksi Harian
- **Tujuan/pengguna:** Memudahkan akses cepat ke transaksi bulan berjalan sekaligus merapikan riwayat bulan-bulan sebelumnya ke dalam dropdown bertingkat per Tahun dan per Bulan.
- **Aturan bisnis dan kriteria penerimaan:**
  - **Bulan Berjalan (Tampil Langsung):** Seluruh transaksi pada bulan dan tahun berjalan (sesuai tanggal sistem perangkat saat ini) ditampilkan langsung di bagian paling atas daftar **tanpa** dibungkus dropdown Tahun maupun dropdown Bulan.
  - **Riwayat (Dropdown):** Transaksi di luar bulan berjalan dikelompokkan berdasarkan tahun dan bulan, diurutkan terbaru ke terlama.
    - Bulan lain dalam tahun berjalan tampil sebagai dropdown Bulan langsung, tanpa dropdown Tahun.
    - Tahun lainnya tampil sebagai dropdown Tahun yang berisi dropdown Bulan.
  - Header Tahun dan header Bulan menampilkan ringkasan singkat (jumlah transaksi serta total pemasukan/pengeluaran periode tersebut) saat dropdown dibuka, rata kiri dengan ikon untuk setiap baris.
  - **Perilaku Eksklusif (Single-Open Accordion):**
    - Pada level **Tahun**: hanya satu tahun yang terbuka dalam satu waktu (membuka tahun lain otomatis menutup tahun sebelumnya). Default saat halaman dibuka: semua dropdown tertutup (atau tahun terbaru non-bulan-berjalan tertutup agar fokus ke bulan berjalan di atas).
    - Pada level **Bulan**: hanya satu bulan yang terbuka dalam satu waktu (jika membuka bulan B, dropdown bulan A yang sebelumnya dibuka otomatis menutup).
  - Pengelompokan mengikuti filter rentang tanggal dan mempertahankan aksi ketuk detail transaksi. Transaksi bertanggal tidak valid ditampilkan terpisah tanpa filter tanggal.
  - Tab transaksi harian saat ini belum menyediakan filter rekening.
- **Perubahan database/migrasi (jika ada):** Tidak ada (murni pengelompokan UI di memori dari data `transaksi` yang sudah dimuat).
- **Perubahan format backup/kompatibilitas (jika ada):** Tidak ada.
- **Target file UI dan logic:**
  - `lib/halaman_utama/transaksi_harian.dart` (pemisahan transaksi bulan berjalan vs arsip tahun/bulan, serta tampilan accordion).
  - `lib/halaman_utama.dart` (state `_tahunTerbuka` dan `_bulanTerbukaKey` di `_HalamanUtamaState`).
  - `lib/label_aplikasi.dart` (penambahan label teks baru jika diperlukan, seperti header bagian arsip/bulan berjalan).
- **Tes yang diperlukan:** Widget test untuk memverifikasi transaksi bulan berjalan tampil langsung, bulan lain tahun berjalan tanpa dropdown tahun, tahun lainnya bertingkat, serta perilaku satu bulan terbuka.

## 7. Grafik Progres Pelunasan Hutang & Piutang

- **Nama fitur:** Grafik Perbandingan Sudah Dibayar vs Sisa Tagihan (Hutang & Piutang)
- **Tujuan/pengguna:** Memberikan visualisasi cepat bagi pengguna mengenai seberapa besar porsi hutang/piutang (baik cicilan maupun non-cicilan) yang sudah dilunasi dibandingkan sisa tagihan yang masih berjalan.
- **Aturan bisnis dan kriteria penerimaan:**
  - **Penempatan:** Grafik ditampilkan di bawah total Hutang dan Piutang pada Tab Hutang (`lib/halaman_utama/tab_hutang.dart`), serta progress bar ringkas pada halaman Detail Orang (`lib/halaman_utama/detail_orang.dart`), terpisah dari Dashboard utama agar tetap menjaga aturan pengecualian arus kas hutang/piutang dari analitik rutin.
  - **Sinkronisasi Jenis (Hutang / Piutang):** Pemilih jenis pada grafik menentukan Hutang atau Piutang; grafik mencakup seluruh kelompok dan siklus termasuk yang lunas, tanpa mengubah filter status daftar.
  - **Rumus Perhitungan:**
    - **Total Kewajiban/Tagihan:** Total pokok transaksi (`nominal`) ditambah total `bunga_cicilan` (jika ada).
    - **Sudah Dibayar:** Akumulasi seluruh `angsuran` (termasuk uang muka yang tercatat), `pembayaran_kelompok`, dan selisih tagihan yang ditandai lunas manual. Pelunasan manual bukan arus uang.
    - **Sisa Tagihan:** Mengikuti aturan saldo pada bagian 4.2: pembayaran kelompok mengurangi sisa non-cicilan dalam siklus yang sama, tetapi kredit non-cicilan tidak mengurangi cicilan atau siklus lain. Kredit ditampilkan terpisah dan tidak mengurangi sisa kelompok lain.
    - Persentase membandingkan nilai sudah dibayar (termasuk kredit dan pelunasan manual) terhadap jumlah sudah dibayar ditambah sisa tagihan; kredit dan pelunasan manual diberi keterangan.
  - **Visualisasi & Animasi:**
    - Tab Hutang menampilkan **Diagram Donat (Donut Chart)** perbandingan proporsi *Sudah Dibayar* vs *Sisa Tagihan* lengkap dengan persentase pelunasan di tengah donat, nominal masing-masing, serta menghormati pengaturan sistem *reduce motion* (sama seperti komponen grafik di `lib/komponen_bersama.dart`).
    - Keterangan dan nominal dipisahkan ke baris berbeda; persentase berada bersama nominal bila ruang mencukupi. Bila ruang di samping donat tidak cukup, donat dipindahkan ke atas keterangan agar nominal tetap terbaca.
    - Halaman Detail Orang menampilkan **Horizontal Progress Bar** di bawah angka ringkasan kelompok/siklus yang sedang dibuka.
    - Jika total tagihan bernilai `0` (belum ada catatan), grafik menampilkan kondisi kosong (*empty state*) tanpa pembagian nol (*division by zero*).
- **Perubahan database/migrasi (jika ada):** Tidak ada (dihitung dari data `transaksi`, `angsuran`, dan `pembayaran_kelompok` yang sudah dimuat).
- **Perubahan format backup/kompatibilitas (jika ada):** Tidak ada.
- **Target file UI dan logic:**
  - `lib/halaman_utama/tab_hutang.dart` (kartu grafik donat ringkasan global Hutang/Piutang).
  - `lib/halaman_utama/detail_orang.dart` (indikator progress bar pelunasan per kelompok/siklus).
  - `lib/komponen_bersama.dart` (memanfaatkan atau memperluas komponen animasi grafik donat yang sudah ada).
  - `lib/label_aplikasi.dart` (penambahan label teks baru dalam bahasa Indonesia `id` dan Inggris `en`).
- **Tes yang diperlukan:** Widget test untuk memastikan: (1) grafik menghitung rasio *Sudah Dibayar* vs *Sisa* dengan akurat (termasuk kasus DP, cicilan, pembayaran kelompok, dan kredit kelebihan bayar), (2) grafik berubah saat beralih antara Hutang dan Piutang, dan (3) tidak error saat total tagihan masih 0.

## 8. Tab Khusus "Toko" & Katalog Produk

- **Nama fitur:** Tab Khusus "Toko" (Pencatat Penjualan, Katalog Produk & Kasbon — Opsional via Menu Pengguna)
- **Tujuan/pengguna:** Menyediakan ruang khusus bernama **Toko** untuk mencatat transaksi penjualan (seperti pulsa, top-up e-wallet, atau produk harian) terpisah dari arus kas pribadi, dilengkapi katalog produk otomatis serta opsi aktivasi agar tata letak 4 tab standar tetap rapi bagi pengguna umum.
- **Aturan bisnis dan kriteria penerimaan:**
  - **Aktivasi Opsional di Menu Pengguna:**
    - Fitur **Toko** **nonaktif (`false`) secara default** saat aplikasi pertama kali dipasang.
    - Pengguna dapat mengaktifkan atau menonaktifkannya melalui sakelar (**Mode Toko / Tampilkan Tab Toko**) di **Menu Pengguna** (`lib/user_menu.dart`).
    - Status sakelar disimpan secara lokal di `SharedPreferences` (tidak masuk ke JSON backup Google Drive, sama seperti preferensi tampilan lainnya).
    - Jika sakelar **nonaktif**, navigasi bawah di `tampilan_halaman_utama.dart` tetap menampilkan **4 tab standar** (Transaksi, Hutang, Dashboard, Rekening) dan indeks tab aktif otomatis kembali aman ke tab valid (tab 0) apabila sebelumnya berada di tab Toko.
    - Jika sakelar **aktif**, navigasi bawah menampilkan **tab ke-5 bernama "Toko"** (ikon `Icons.storefront` atau `Icons.store`, label terjemahan `"Toko"` / `"Shop"` di `lib/label_aplikasi.dart`). Data riwayat penjualan dan katalog produk tetap tersimpan aman di SQLite meskipun sakelar dimatikan sementara.
  - **Ringkasan Atas Tab Toko:** Menampilkan total **Omzet**, **Total Modal**, dan **Laba Bersih** (Omzet dikurangi Modal) untuk hari ini dan bulan berjalan.
  - **Detail Rekap Toko:** Tombol Rekap / Laporan membuka halaman penuh dengan periode bulanan, tahunan, atau rentang tanggal inklusif. Ringkasan mencakup omzet, modal, laba, jumlah transaksi, serta nominal berdasarkan status Lunas/Kasbon saat penjualan dicatat; bagian ini bukan saldo piutang terkini. Grafik membandingkan omzet, modal, dan laba per hari aktif (bulanan/custom) atau per bulan aktif (tahunan), serta menampilkan rata-rata laba per hari aktif. Peringkat mengelompokkan nama produk tanpa membedakan kapitalisasi atau spasi di tepi, berdasarkan jumlah unit terjual lalu laba, dan batang membandingkan jumlah terjual.
  - **Master Katalog Produk (`produk_jualan`):**
    - Menyimpan daftar produk jualan beserta harga modal dan harga jual terakhir/default.
    - **Pencarian Otomatis (*Live Substring Filter*):** Saat pengguna mengetik di kolom *Nama Produk* pada formulir penjualan di tab Toko, sistem menyarankan produk yang mengandung teks tersebut tanpa membedakan kapitalisasi. Produk yang namanya diawali teks pencarian didahulukan; maksimal 20 hasil ditampilkan dalam daftar yang dapat digulir dengan tinggi maksimal 180 px. Memilih item otomatis mengisi *Nama Produk*, *Harga Modal*, dan *Harga Jual* (tetap dapat diedit sebelum disimpan).
    - **Checkbox Simpan ke Daftar Produk:** Pada formulir penjualan terdapat checkbox **"Simpan ke daftar produk"** (aktif secara default). Jika dicentang saat menyimpan transaksi, produk baru otomatis ditambahkan ke tabel `produk_jualan` (atau memperbarui harga modal/jual default jika nama produk sudah ada). Jika tidak dicentang, produk hanya tercatat pada transaksi penjualan itu saja tanpa masuk katalog.
- **Halaman Katalog Produk Terpisah (`lib/daftar_produk.dart`):**
    - Manajemen **Daftar Produk** ditempatkan pada file dan halaman penuh tersendiri (`lib/daftar_produk.dart`), bukan berupa pop-up atau bottom sheet.
    - Dibuka melalui tombol/ikon **Daftar Produk** di bagian atas tab **Toko** (`Navigator.push`).
    - Menampilkan kolom pencarian produk, daftar seluruh produk beserta harga modal & harga jual default, tombol tambah produk baru, serta aksi ubah/hapus per item.
  - **Formulir Penjualan Cepat:**
    - Input: Nama produk, Rekening Sumber Modal, Harga Modal (integer), Harga Jual (integer), Status Pembayaran (**Lunas** atau **Hutang/Kasbon**), Rekening Tujuan Terima (jika Lunas), atau Nama Pembeli (jika Kasbon).
    - Nama pembeli menyediakan saran nama orang dari transaksi yang sudah ada, dengan pencarian bagian nama tanpa membedakan huruf besar/kecil dan tanpa mengulang nama yang setara.
    - **Jika Status Lunas:** Secara atomik mengurangi saldo rekening modal sebesar total modal jika opsi potong rekening modal aktif dan menambah rekening tujuan sebesar total harga jual.
    - **Jika Status Kasbon (Belum Bayar):** Secara atomik mengurangi rekening modal jika opsi potong rekening modal aktif dan membuat catatan `piutang` sebesar total harga jual atas nama pembeli dengan `pengaruhi_saldo = 0`. Saat pembeli melunasi piutang di tab Hutang/Piutang, saldo rekening kas bertambah sesuai aturan piutang yang ada.
  - **Batas Edit/Hapus:** Mengikuti aturan 24 jam seperti transaksi harian; menghapus penjualan membatalkan dampaknya pada saldo rekening (dan menghapus piutang terkait jika belum ada pembayaran).
- **Perubahan database/migrasi:**
  - Naikkan versi SQLite dari **23 ke 24** di `lib/db_helper.dart` dengan migrasi `onUpgrade`.
  - Tambah tabel `produk_jualan` (`id`, `nama_kunci`, `nama`, `harga_modal_default`, `harga_jual_default`, `dibuat_pada`).
  - Tambah tabel `penjualan` (`id`, `produk`, `harga_modal`, `harga_jual`, `rekening_modal_id`, `rekening_tujuan_id`, `status_lunas`, `nama_pembeli`, `piutang_transaksi_id`, `tanggal`, `dibuat_pada`).
- **Perubahan format backup/kompatibilitas:**
  - Naikkan versi payload backup dari **5 ke 6** di `lib/db_helper.dart` dengan menyertakan array `penjualan` dan `produk_jualan`, serta tetap mendukung pemulihan cadangan versi **1–5** (menganggap `penjualan` dan `produk_jualan` kosong untuk v1–v5).
- **Target file UI dan logic:**
  - `lib/db_helper.dart` (skema tabel `produk_jualan` & `penjualan` v26, operasi CRUD atomik, dan backup/restore v8).
  - `lib/user_menu.dart` & `lib/halaman_utama.dart` (sakelar pengaktifan fitur **Toko** di `SharedPreferences` & sinkronisasi state tab).
  - `lib/halaman_utama/tab_toko.dart` (tab Toko: daftar penjualan, ringkasan omzet/laba, form input penjualan dengan auto-complete & checkbox simpan produk, serta navigasi ke katalog).
  - `lib/daftar_produk.dart` (halaman penuh pencarian, tambah, ubah, dan hapus produk).
  - `lib/detail_rekap_toko.dart` (halaman penuh ringkasan, grafik, dan peringkat penjualan berdasarkan periode).
  - `lib/halaman_utama/tampilan_halaman_utama.dart` & `lib/halaman_utama/data_halaman_utama.dart` (tampilan kondisional 4 tab vs 5 tab dengan nama **Toko** dan pemuatan data penjualan serta katalog produk).
  - `lib/aplikasi_keuangan.dart` & `lib/label_aplikasi.dart` (registrasi `part` baru dan penambahan label `id`/`en`).
- **Jenis Produk: Digital (Non-Fisik) vs Fisik (Berstok):**
    - Pada tabel `produk_jualan` dan form tambah/ubah produk di `lib/daftar_produk.dart`, pengguna memilih jenis produk: **Digital / Non-Fisik** (default) atau **Fisik**.
    - **Produk Digital / Non-Fisik:**
      - Tidak memiliki hitungan stok (`stok = 0`, `is_produk_fisik = 0`).
      - Saat dijual di tab Toko, opsi **Potong rekening modal** aktif secara default (memotong saldo rekening deposit/server pulsa sebesar total harga modal).
    - **Produk Fisik:**
      - Memiliki kolom `stok` (integer, minimum `0`) yang ditampilkan sebagai badge sisa stok di `lib/daftar_produk.dart` dan saran auto-complete tab Toko (menandai *Stok Habis* jika `0`). Stok awal diisi saat membuat produk fisik atau mengubah produk digital menjadi fisik; perubahan harga tidak menimpa stok yang ada. Perubahan ke digital menghapus sisa stok setelah peringatan di formulir.
      - Formulir penjualan menampilkan input **Jumlah (`qty`)** (default `1`) untuk produk yang terdaftar sebagai fisik; input tidak ditampilkan untuk produk nonfisik. `total_modal = harga_modal * qty` dan `total_jual = harga_jual * qty` ditampilkan langsung. Saat mengedit penjualan fisik, kuantitas lama ditambahkan ke stok yang tersedia untuk validasi.
      - Penjualan tidak dapat disimpan jika `qty` melebihi sisa `stok` produk fisik tersebut. Saat disimpan, `stok` produk otomatis berkurang sebesar `qty` secara atomik (dan stok dikembalikan jika transaksi penjualan dihapus dalam batas 24 jam).
      - Untuk produk fisik baru, formulir menyembunyikan rekening sumber dan opsi **Potong rekening modal**; saldo modal tidak dipotong karena modal sudah dikeluarkan saat kulakan stok. Rekening sumber tetap disimpan secara internal untuk kompatibilitas database. Transaksi fisik lama yang sudah memotong modal mempertahankan rekening dan potongannya saat diedit. Pada daftar campuran, rekening sumber tetap tersedia untuk item nonfisik.
      - Di halaman `lib/daftar_produk.dart`, tersedia tombol **Tambah Stok (Restock)** pada item produk fisik untuk menambah jumlah stok (dengan opsi opsional mencatat pengeluaran kulakan dari rekening kas).
- **Perubahan database/migrasi (Lanjutan):**
  - Naikkan versi SQLite ke **25** di `lib/db_helper.dart` (`onUpgrade` dari v24 $\rightarrow$ v25).
  - Tambah kolom pada `produk_jualan`: `is_produk_fisik` (`INTEGER NOT NULL DEFAULT 0`) dan `stok` (`INTEGER NOT NULL DEFAULT 0`).
  - Tambah kolom pada `penjualan`: `qty` (`INTEGER NOT NULL DEFAULT 1`) dan `potong_rekening_modal` (`INTEGER NOT NULL DEFAULT 1`).
  - Tambah `produk_fisik_id` sebagai FK nullable dengan `ON DELETE SET NULL`; penghapusan produk diblokir selama penjualan fisiknya masih dapat dibatalkan.
  - `simpanPenjualan` menerima harga per unit dan menyimpan total harga dikalikan `qty`; stok dan piutang diperbarui dalam transaksi yang sama. `tambahStokProduk` menambah stok fisik dan, bila diminta, mencatat pengeluaran kulakan secara atomik.
- **Perubahan format backup/kompatibilitas (Lanjutan):**
  - Naikkan versi payload backup ke **7** di `lib/db_helper.dart`, dengan default aman saat memulihkan backup v6 (`is_produk_fisik = 0`, `stok = 0`, `qty = 1`, `potong_rekening_modal = 1`).
- **Tes yang diperlukan:** Unit test migrasi SQLite v23 $\rightarrow$ v24, backup/restore v6 vs v1–v5, filter pencarian produk substring, auto-save produk berdasarkan status checkbox, kalkulasi saldo rekening modal/kas, integrasi piutang otomatis saat kasbon, serta widget test toggle tab **Toko** di Menu Pengguna (default mati, aktif saat sakelar dinyalakan, dan reset indeks tab aman saat dimatikan).

## 9. Fitur Cetak Struk & Bagikan Bukti di Tab Toko

- **Nama fitur:** Cetak Struk Thermal Bluetooth & Bagikan Struk Digital (Tab Toko)
- **Tujuan/pengguna:** Memungkinkan pengguna mencetak struk kertas melalui printer thermal Bluetooth 58mm atau 80mm di Android maupun membagikan struk PNG ke WhatsApp atau aplikasi lain dari transaksi penjualan di tab Toko.
- **Aturan bisnis dan kriteria penerimaan:**
  - **Identitas Header & Footer Struk (Opsional):**
    - Pengguna dapat mengatur **Nama Toko**, **Alamat**, **No. HP/WA**, dan **Catatan Kaki Struk** melalui pratinjau struk atau menu Pengguna.
    - Data profil header/footer struk disimpan secara lokal di `SharedPreferences` (tidak masuk ke JSON backup Google Drive). Nama toko kosong memakai nama profil pengguna yang tersedia, atau `"SAH Keuangan - Toko"` bila tidak ada. Alamat/HP lama tetap disimpan di kolom alamat.
  - **Isi Informasi Struk:**
    - Header toko rata tengah (nama tebal, alamat dan HP/WA opsional), diikuti pemisah `=` sebanyak 32 karakter (58mm) atau 48 karakter (80mm).
    - Isi mengikuti tata letak thermal: pemisah garis putus-putus selebar kertas antara header, item, dan ringkasan; rincian kuantitas dan catatan menjorok, subtotal dan total rata kanan. Footer opsional didahului pemisah `=` selebar kertas.
    - Nomor Transaksi (`#TRX-<id>`), tanggal penjualan dan waktu pencatatan diambil dari item pertama dan ditampilkan sekali. Nama pembeli berbeda, jika ada, digabungkan dalam satu baris.
    - Rincian setiap item: nomor urut, Nama Produk, `qty × Harga Satuan`, Subtotal, dan SN opsional per item. Kotak centang **Gunakan SN** pada form penjualan default tidak aktif; SN yang diisi disimpan bersama transaksi serta cadangan data. **Grand Total** merupakan jumlah subtotal seluruh item. Kolom `harga_jual` menyimpan subtotal; harga satuan dihitung dari subtotal dibagi `qty`. Harga modal tidak ditampilkan.
    - Ringkasan menampilkan status **LUNAS**, **KASBON**, atau **SEBAGIAN BON**. Bila campuran, tampilkan juga jumlah **Dibayar (Lunas)** dan **Sisa Bon (Kasbon)** berdasarkan status saat penjualan dicatat, bukan saldo piutang terkini.
  - **Dua Mode Output Struk:**
    1. **Bagikan / Simpan Struk Digital (Tanpa Printer):** Merender tampilan struk ke gambar PNG (menggunakan `RepaintBoundary` ke file sementara) lalu membuka share sheet Android (`share_plus`) untuk dikirim langsung ke WhatsApp pembeli.
    2. **Cetak Printer Thermal Bluetooth (58mm / 80mm):** MAC dan nama printer terakhir yang berhasil terhubung disimpan di `SharedPreferences` dan dicoba otomatis saat mencetak; bila tidak tersedia atau koneksi gagal, pengguna memilih perangkat yang dipasangkan. Pengguna juga dapat mengganti printer secara manual. Ukuran kertas disimpan lokal dan dapat diubah manual; saat memilih printer baru, nama yang mengandung `80` mendeteksi 80mm, selain itu 58mm. Pilihan manual dipertahankan saat menyambungkan printer yang sama. Raster ESC/POS menggunakan 384 titik / 32 kolom (58mm) atau 576 titik / 48 kolom (80mm). Printer harus mendukung perintah raster; kompatibilitas dan ukuran nyata bergantung pada model.
  - **Penjualan beberapa item:** Formulir menyediakan **+ Tambah ke Daftar** dan penghapusan item sebelum disimpan. Tombol **Simpan** menyertakan produk yang masih terisi, atau hanya daftar jika isian produk kosong; seluruh item disimpan atomik sebagai transaksi penjualan terpisah, dengan tanggal, status, pembeli, dan rekening bersama. Tidak ada kelompok permanen; piutang dan stok tetap dicatat per penjualan.
  - **Akses Cepat:** Aksi **Struk** tersedia pada setiap item riwayat; **Pilih Banyak** memungkinkan transaksi berbeda dipilih menjadi satu struk gabungan tanpa mengubah data. Setelah penjualan baru atau perubahan disimpan, dialog menawarkan **Buka / Cetak Struk** atau **Selesai**. Sakelar lokal **Otomatis Buka Struk Setelah Simpan** (default nonaktif, tidak masuk backup) membuka pratinjau langsung saat aktif.
- **Perubahan database/migrasi:** SQLite v26 menambahkan kolom `sn` opsional pada tabel `penjualan`. Pengaturan header toko, printer Bluetooth, dan ukuran kertas tetap disimpan di `SharedPreferences`.
- **Perubahan format backup/kompatibilitas:** Backup v8 menyertakan SN; backup v1–v7 tetap dapat dipulihkan dengan SN kosong.
- **Package tambahan di `pubspec.yaml`:**
  - `share_plus` (untuk membagikan file gambar PNG struk ke WhatsApp/aplikasi lain).
  - `print_bluetooth_thermal` (untuk koneksi dan cetak ESC/POS ke printer thermal Bluetooth 58mm / 80mm).
- **Target file UI dan logic:**
  - `lib/struk_toko.dart` (file baru berisi halaman pratinjau struk, pengaturan header/footer toko, konversi gambar PNG `RepaintBoundary`, dan fungsi cetak ESC/POS Bluetooth).
  - `lib/halaman_utama/tab_toko.dart` (menambahkan tombol ikon Struk/Print pada riwayat penjualan dan dialog konfirmasi setelah simpan penjualan).
  - `android/app/src/main/AndroidManifest.xml` (menambahkan izin `BLUETOOTH_SCAN`, `BLUETOOTH_CONNECT`, serta `BLUETOOTH`/`BLUETOOTH_ADMIN` untuk Android versi lama).
  - `lib/label_aplikasi.dart` (penambahan label teks baru dalam bahasa Indonesia `id` dan Inggris `en`).
- **Tes yang diperlukan:** Widget test pratinjau struk gabungan, pemilihan riwayat, dan penyimpanan daftar; tes database untuk memastikan semua item tersimpan atau seluruh perubahan dibatalkan jika satu item gagal.