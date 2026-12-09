# pencatat_keuangan_pribadi

A new Flutter project.

Ikon launcher Android dan web serta logo layar pembuka dapat dibuat ulang dengan
`python tool/generate_launcher_icons.py` (memerlukan Python Pillow). Logo layar
pembuka bergerak singkat saat aplikasi memeriksa keamanan.

Pengaturan tampilan menyediakan font Lato dan Roboto Condensed untuk penggunaan
offline. Lisensi masing-masing tersedia di direktori `assets/fonts/`.

## Struktur kode

`lib/main.dart` menjalankan aplikasi. Struktur kode lainnya:

- `lib/constants/`: label aplikasi dan lokalisasi.
- `lib/services/`: database, backup, akun, keamanan, dan foto profil lokal.
- `lib/widgets/`: ikon AppBar dan komponen bersama.
- `lib/screens/`: konfigurasi aplikasi dan halaman, termasuk
  `halaman_utama.dart` dan berkas fitur di `halaman_utama/`.

Berkas fitur menggunakan `part` dari `screens/aplikasi_keuangan.dart` agar
dapat berbagi state privat halaman.
Tab transaksi harian, hutang, dashboard, dan rekening serta formulir tambah
transaksi masing-masing memiliki berkas fitur tersendiri. Data tetap tersimpan
di database SQLite yang sama: transaksi harian dan hutang/piutang dipisahkan
saat ditampilkan, dan catatan hutang dikelompokkan berdasarkan nama orang.
Pemisahan ini mempermudah pemeliharaan, tetapi tidak otomatis mengurangi ukuran
atau penggunaan sumber daya aplikasi.

Header halaman tidak menampilkan tombol kembali; gunakan navigasi kembali pada
perangkat untuk kembali ke halaman sebelumnya.

Berkas fitur Toko:

- [`lib/screens/struk_toko.dart`](lib/screens/struk_toko.dart): pratinjau, pengaturan, berbagi
  PNG, dan cetak struk Bluetooth.
- [`lib/screens/daftar_produk.dart`](lib/screens/daftar_produk.dart): pengelolaan katalog dan
  stok produk.
- [`lib/screens/detail_rekap_toko.dart`](lib/screens/detail_rekap_toko.dart): laporan, grafik,
  dan peringkat penjualan Toko.

## Toko

Aktifkan **Mode Toko** di menu Pengguna untuk menampilkan tab kelima.
Pengaturan ini lokal dan nonaktif secara default; menonaktifkannya tidak
menghapus data. Tab menampilkan omzet, modal, dan laba hari ini serta bulan ini,
termasuk penjualan kasbon, dan riwayat penjualan.

**Rekap / Laporan** menampilkan ringkasan, grafik, dan peringkat produk untuk
bulan, tahun, atau rentang tanggal pilihan. Rata-rata laba menggunakan hari
yang memiliki penjualan; nominal Lunas dan Kasbon mengikuti status saat
penjualan dicatat, bukan sisa piutang saat ini.

Tambah penjualan lunas atau kasbon dengan rekening sumber modal. Penjualan
lunas juga menambah rekening tujuan; kasbon membuat piutang tanpa arus kas awal,
yang dapat dibayar melalui tab Hutang. Formulir menyarankan produk berdasarkan
bagian nama tanpa membedakan huruf besar/kecil. Untuk kasbon, nama pembeli
menyarankan nama orang yang sudah tercatat, juga berdasarkan bagian nama tanpa
membedakan huruf besar/kecil. Checkbox katalog aktif secara
default; daftar produk juga dapat dikelola tanpa mengubah riwayat penjualan.
Penjualan dapat diubah atau dihapus dalam 24 jam. Piutang yang sudah dibayar
atau ditandai lunas, termasuk pembayaran kelompok pada siklusnya, mencegah
perubahan dan penghapusan penjualan; jadwal cicilan mencegah perubahan agar
jadwal tidak hilang. Nama pembeli dan piutang asal tetap terhubung.

Daftar Produk mendukung produk digital dan produk fisik dengan stok awal serta
restock, termasuk opsi mencatat biaya kulakan dari rekening. Formulir penjualan
menampilkan jumlah dan stok hanya untuk produk yang terdaftar sebagai fisik.
Penjualan fisik baru tidak memotong rekening modal, dan rekening sumber
disembunyikan kecuali diperlukan oleh produk nonfisik dalam daftar. Rekening
tetap dicatat secara internal; potongan modal transaksi fisik lama dipertahankan
saat diedit. Produk
fisik tidak dapat dihapus atau diubah menjadi digital selama masih ada
penjualan yang dapat dibatalkan.

Formulir penjualan dapat menambahkan beberapa produk ke daftar dan menyimpannya
secara atomik. Produk yang masih terisi ikut disimpan; jika kosong, hanya daftar
yang disimpan. Setiap item tetap menjadi penjualan terpisah, tanpa kelompok
permanen. Pilihan **Pilih Banyak** pada riwayat memungkinkan transaksi berbeda
digabungkan pada satu struk, dengan subtotal setiap item, Grand Total, dan
ringkasan status pembayaran.

Setiap riwayat penjualan menyediakan pratinjau struk. Setelah penjualan
disimpan atau diubah, dialog menawarkan pilihan membuka struk atau selesai.
Sakelar **Otomatis Buka Struk Setelah Simpan** di menu Pengguna langsung
membuka pratinjau setelah penyimpanan; pengaturan ini nonaktif secara default,
tersimpan lokal, dan tidak termasuk backup. Struk menampilkan harga jual, bukan
modal; centang **Gunakan SN** di form penjualan untuk mengisi SN setiap produk.
SN disimpan bersama transaksi dan disertakan dalam cadangan data. Pengaturan
header tersedia pada pratinjau dan menu Pengguna: nama toko, alamat, nomor
HP/WA, catatan kaki, printer terakhir, dan ukuran kertas disimpan lokal di perangkat dan tidak
termasuk backup Google Drive. Nama toko kosong memakai nama profil akun yang
terdaftar, atau "SAH Keuangan - Toko" bila profil tidak tersedia. Alamat/HP
yang tersimpan sebelum pemisahan kolom tetap berada di kolom alamat.
Nomor, tanggal penjualan, dan waktu pencatatan diambil dari item pertama pada
struk. Nama pembeli berbeda digabungkan dalam satu baris. Ringkasan status dan
nominal mengikuti status saat penjualan dicatat, bukan status piutang terkini.

Cetak Bluetooth memerlukan Android, izin perangkat terdekat, Bluetooth aktif,
dan printer thermal ESC/POS yang sudah dipasangkan melalui pengaturan Android.
Cetak otomatis mencoba printer terakhir; jika tidak tersedia atau gagal
terhubung, pilih perangkat yang dipasangkan. Tombol **Pilih Printer Bluetooth**
memungkinkan mengganti printer. Ukuran kertas dapat dipilih manual (58 mm atau
80 mm); saat memilih printer baru, nama yang mengandung `80` awalnya dipilih
sebagai 80 mm, selain itu 58 mm. Periksa dan sesuaikan jika deteksi tidak cocok;
pilihan manual tetap berlaku saat tersambung kembali ke printer yang sama.
Cetakan menggunakan raster 384 titik (58 mm) atau 576 titik (80 mm); dukungan
perintah raster dapat berbeda menurut model printer. Berbagi PNG menggunakan
lembar berbagi sistem dan memerlukan aplikasi tujuan seperti WhatsApp.

## Hutang dan piutang per orang

Grafik progres di bawah total Hutang dan Piutang membandingkan jumlah dibayar
dan sisa untuk semua kelompok dan
siklus pada jenis hutang atau piutang yang dipilih, terlepas dari filter status
daftar. Persentase adalah bagian dibayar dari jumlah dibayar ditambah sisa.
Pembayaran mencakup uang muka, cicilan, pembayaran kelompok, dan selisih yang
ditandai lunas manual; nilai manual bukan arus uang. Kredit kelompok tercakup
dalam jumlah dibayar dan ditampilkan terpisah. Kredit non-cicilan tidak
mengurangi sisa cicilan atau sisa siklus lain. Detail orang menampilkan progres
untuk siklus yang dibuka dengan perhitungan yang sama.

Pada detail orang, **Memberikan** untuk hutang dan **Terima** untuk piutang
mencatat pembayaran kelompok non-cicilan. Pembayaran langsung muncul pada
**Sudah dibayar** dan mengurangi sisa kelompok, tanpa mengubah status masing-masing
tagihan. Cicilan terjadwal dibayar melalui detail transaksi.

Saat menambah hutang atau piutang, pilihan **Pengaruhi saldo rekening / arus
kas** aktif secara default dan menggunakan rekening yang dipilih. Terima hutang
mencatat pemasukan; beri piutang mencatat pengeluaran. Nonaktifkan pilihan ini
untuk mencatat tagihan tanpa mengubah saldo rekening.

Jika formulir cicilan menyertakan uang muka, uang muka langsung dicatat sebagai
pembayaran pada tanggal tagihan, termasuk jika pengaruh saldo dinonaktifkan.
Saat pilihan aktif, pembayaran tersebut juga mencatat arus kas berlawanan pada
rekening yang dipilih. Pencatatan tagihan, jadwal, dan uang muka bersifat atomik.
Uang muka pada catatan lama tidak otomatis dianggap telah dibayar; periksa
riwayat pembayarannya. Pembayaran kelompok dan cicilan berikutnya juga memiliki
pilihan pengaruh saldo dan rekening, termasuk untuk tagihan lama. Pilihan aktif
secara default; nonaktifkan jika pembayaran tidak perlu memengaruhi saldo.
Membayar hutang mencatat pengeluaran, sedangkan menerima pelunasan piutang
mencatat pemasukan.

Pembayaran melalui formulir, termasuk uang muka dan centang jadwal cicilan,
meminta konfirmasi. Bukti pembayaran PNG atau JPG dapat dipilih secara opsional
(maksimal 5 MB) dan dilihat dari riwayat pembayaran. Membatalkan centang
memerlukan konfirmasi dan menghapus bukti yang terkait dengan pembayaran itu.
Bukti disimpan bersama data pembayaran dan ikut dalam cadangan Google Drive;
bukti juga terhapus saat pembayaran atau kelompoknya dihapus.

Jika perubahan tagihan menyebabkan kelebihan pembayaran, kelebihan ditampilkan
sebagai kredit pada siklus tersebut dan tidak digunakan untuk siklus berikutnya.
Pembayaran kelompok dapat dihapus dalam 24 jam sejak dicatat. Cadangan baru
menyimpan pembayaran, arus kas, bukti, kategori buatan, dan SN penjualan dalam format versi 8;
aplikasi ini tetap dapat memulihkan cadangan versi 1 sampai 7, tetapi cadangan
versi 8 tidak dapat dipulihkan oleh aplikasi versi lama. Catatan terakhir dalam kelompok
yang memiliki pembayaran kelompok tidak dapat dipindahkan atau dihapus sendiri;
penghapusan kelompok juga menghapus riwayat pembayaran dan arus kas terkait,
sehingga dampaknya pada saldo rekening dibatalkan.

## Transaksi harian

Transaksi bulan berjalan tampil langsung. Bulan lainnya dalam tahun berjalan
ditampilkan sebagai dropdown bulan tanpa dropdown tahun; tahun lainnya
dikelompokkan dalam dropdown tahun dan bulan. Saat dropdown dibuka, ringkasan
jumlah, pemasukan, dan pengeluaran ditampilkan rata kiri dengan ikon.
Hanya satu tahun dan satu bulan dapat terbuka sekaligus. Pengelompokan mengikuti
filter tanggal aktif; transaksi bertanggal tidak valid ditampilkan terpisah.
Ketuk transaksi untuk melihat detail rekening, judul, kategori, nominal, dan
tanggal. Tombol ubah dan hapus tersedia di halaman detail; penghapusan meminta
konfirmasi. Transaksi hanya dapat diubah dalam 24 jam sejak dicatat.
Arus kas otomatis dari tagihan ditampilkan di sini, tetapi diubah atau dihapus
melalui tagihan atau pembayaran sumbernya. Pemasukan dan pengeluaran otomatis
tersebut menggunakan kategori **Hutang** atau **Piutang** sesuai jenis
tagihan asal, termasuk catatan lama dan cadangan yang dipulihkan. Kategori
transaksi manual tidak diubah.
Kategori yang dibuat melalui **Lainnya** disimpan beserta ikonnya saat transaksi
disimpan, dan dapat dipilih kembali untuk pemasukan maupun pengeluaran. Gunakan
**Kelola kategori buatan** pada formulir untuk menghapus kategori dari daftar
tanpa mengubah transaksi lama. Kategori buatan pada transaksi lama juga
ditambahkan saat migrasi atau saat memulihkan cadangan lama.
Saat filter tanggal aktif, sisa saldo periode adalah pemasukan dikurangi
pengeluaran dalam rentang tersebut, tanpa saldo sebelumnya atau saldo awal.
Tanpa filter, saldo yang ditampilkan adalah total saldo rekening saat ini.

Pada tab **Rekening**, ketuk rekening untuk mengubah saldo awal, mengubah nama,
atau menghapus rekening.

Pada **Pengguna > Catat transaksi dari notifikasi > Aturan notifikasi**, ketuk
aturan untuk mengubah aplikasi, kata kunci, atau jenis transaksinya. Perubahan
hanya berlaku untuk notifikasi baru.

## Dashboard bulanan

Tab **Realtime** menampilkan data bulan berjalan. Grafik pemasukan dan
pengeluaran juga menunjukkan selisih keduanya, termasuk jika hasilnya negatif.
Arus kas otomatis hutang/piutang tidak termasuk dalam analisis rutin pada tab
**Realtime**, **Tahunan**, maupun **Custom**, tetapi tetap memengaruhi saldo rekening.
Diagram donat menunjukkan sisa saldo (pemasukan dikurangi pengeluaran) dan
pengeluaran berdasarkan kategori, diikuti grafik perbandingan total pemasukan
dan pengeluaran pada bulan yang dipilih. Daftar rincian menunjukkan persentase
dan nominal masing-masing kelompok. Jika sisa saldo negatif, nilainya tetap
ditampilkan dalam daftar, tetapi tidak menjadi irisan diagram; persentase
diagram dihitung dari nilai positif yang dapat digambarkan.
Tab **Realtime**, **Tahunan**, dan **Custom** tetap terlihat saat isi dashboard
digulir.
Pada dashboard tahunan, ketuk bulan untuk membuka detail rekap dengan tab
**Grafik**, **Kategori**, dan **Judul/Keterangan**. Rata-rata per hari dihitung
berdasarkan jumlah tanggal unik yang memiliki transaksi pemasukan atau
pengeluaran pada bulan tersebut, masing-masing dihitung terpisah.
Pada tab Kategori dan Judul/Keterangan, batang di bawah tiap rincian
dibandingkan dengan nominal terbesar pada kelompok pemasukan atau pengeluaran
masing-masing.
Grafik bergerak saat halaman atau tab grafik dibuka dan saat datanya berubah;
pengaturan sistem untuk mengurangi animasi tetap dihormati.

## Cadangan Google Drive

Fitur cadangan tersedia di Android melalui **Pengguna > Data pengguna >
Cadangan Google Drive** setelah masuk ke akun Google profil. Akun Drive harus
sama dengan akun profil; izin Google Drive tetap perlu diberikan melalui menu
cadangan. Sakelar **Cadangan otomatis** aktif secara default dan dapat diubah
untuk setiap akun. Waktu cadangan otomatis terakhir ditampilkan pada halaman
cadangan. Perubahan data dicadangkan setelah enam detik tanpa aktivitas.
Jika dinonaktifkan, perubahan tetap diantrikan tetapi tidak diunggah sampai
diaktifkan kembali. Unggahan yang sudah dimulai mungkin tetap selesai.
Jika koneksi gagal, perubahan diantrikan dan dicoba lagi saat aplikasi kembali
aktif atau akun Drive terhubung. Backup versi 8 menyimpan transaksi, cicilan,
pembayaran kelompok, bukti pembayaran, kategori, rekening, data penjualan,
katalog produk, dan foto profil ke
`appDataFolder`. Backup baru memperbarui file yang sama.

Saat login atau membuka aplikasi, cadangan versi 1 sampai 7 dipulihkan otomatis
hanya jika data lokal masih kosong. Rekening Kas dengan saldo awal yang diubah
atau kategori buatan, penjualan, atau katalog produk juga dianggap sebagai data lokal. Pemulihan manual tetap
memerlukan konfirmasi dan mengganti catatan lokal serta foto profil. Backup
lama yang belum berisi foto tidak mengubah foto yang ada di perangkat.

### Konfigurasi OAuth satu kali

Login Google memerlukan konfigurasi OAuth milik pemilik aplikasi:

1. Buat project di Google Cloud Console dan aktifkan **Google Drive API**.
2. Konfigurasikan layar persetujuan OAuth. Jika status aplikasi masih *Testing*,
   tambahkan akun Google yang akan dipakai sebagai pengguna uji.
3. Buat OAuth Client ID tipe **Android** dengan package
   `com.sah_project_one` dan SHA-1 debug:
   `E0:21:BF:56:2F:79:15:F4:CF:EC:D6:36:D6:3A:B6:67:AF:F5:DB:42`.
4. Gunakan OAuth Client ID tipe **Web application** sebagai
   `GOOGLE_SERVER_CLIENT_ID` saat menjalankan aplikasi.

Untuk rilis yang ditandatangani dengan key berbeda, daftarkan juga SHA-1 dari
key rilis. Data di `appDataFolder` tidak tampil di daftar file Google Drive;
backup dan pemulihannya dilakukan dari aplikasi.

## Akun pengguna cloud

Menu **Pengguna > Data pengguna** menyediakan login opsional dengan Google.
Login hanya mengelola profil dan tidak mengunci akses ke aplikasi. Nama awal
dan email diambil dari akun Google. Nama profil dapat diubah dengan mengetuk
nama tanpa mengubah nama akun Google; nomor telepon juga dapat
diisi dan diperbarui oleh pengguna. Profil disimpan di Cloud Firestore pada dokumen
`users/{uid}` dan hanya dapat dibaca/ditulis oleh akun yang memiliki UID itu.
Foto profil Google menjadi foto awal; foto pilihan pengguna disimpan di
perangkat dan ikut dalam backup Google Drive otomatis maupun manual. Untuk
memindahkannya ke HP lain, masuk dengan akun yang sama dan pulihkan backup.
Pilihan **Gunakan foto Google** mengembalikan avatar Google.
Setelah mengubah nama, nomor telepon, atau foto, tekan **Simpan profil** untuk
menyimpan perubahan; tombol aktif hanya jika ada perubahan yang belum disimpan.
Jika keluar dengan perubahan yang belum disimpan, aplikasi meminta konfirmasi
sebelum membuangnya.
Saat membuka halaman, nama kustom dibaca dari Firestore atau cache-nya dengan
nama Google sebagai nilai awal, dan email dibaca dari sesi Firebase di perangkat.
Nomor telepon dibaca dari Firestore atau cache-nya, dengan penyimpanan aman
lokal sebagai cadangan.
Login awal dan penyimpanan nama atau nomor tetap memerlukan Firestore; perubahan
profil dari perangkat lain tidak otomatis diperbarui pada perangkat ini.

Untuk menyiapkan Firebase:

1. Buat project Firebase, tambahkan aplikasi Android dengan package
   `com.sah_project_one`, lalu aktifkan **Google** di
   Authentication dan buat database **Cloud Firestore**.
2. Salin API key, App ID, Sender ID, dan Project ID dari konfigurasi aplikasi
   Android di Firebase Console. Aktifkan provider Google dan daftarkan SHA-1
   aplikasi Android pada pengaturan project Firebase.
3. Terapkan aturan Firestore berikut agar setiap pengguna hanya dapat membaca
   dan mengubah profilnya sendiri:

   ```text
   rules_version = '2';
   service cloud.firestore {
     match /databases/{database}/documents {
       match /users/{userId} {
         allow read, write: if request.auth != null
           && request.auth.uid == userId;
       }
     }
   }
   ```

4. Jalankan aplikasi dengan nilai konfigurasi Firebase dan Web OAuth Client ID
   yang sama seperti di atas:

   ```powershell
   flutter run `
     --dart-define=GOOGLE_SERVER_CLIENT_ID=ID_WEB_CLIENT.apps.googleusercontent.com `
     --dart-define=FIREBASE_API_KEY=API_KEY `
     --dart-define=FIREBASE_APP_ID=APP_ID `
     --dart-define=FIREBASE_MESSAGING_SENDER_ID=SENDER_ID `
     --dart-define=FIREBASE_PROJECT_ID=PROJECT_ID
   ```

Untuk F5 di VS Code, konfigurasi launch membaca `.vscode/firebase.local.json`
melalui `--dart-define-from-file`. Buat file JSON tersebut dengan lima kunci
yang sama seperti nama `--dart-define` di atas dan nilai dari proyek Firebase.
File lokal tersebut tidak disertakan dalam Git; perbarui jika konfigurasi
Firebase atau OAuth berubah.

Android application ID adalah `com.sah_project_one`. Namespace Kotlin dan
nama method channel tetap menggunakan nama lama agar komponen Android dan
komunikasi Flutter tetap konsisten. Aplikasi dengan application ID baru
terpasang terpisah dan tidak otomatis membawa data lokal atau PIN lama.

Jalankan ulang aplikasi setelah mengubah konfigurasi.

Saat membuat APK release, sertakan file konfigurasi yang sama. Untuk sekaligus
menentukan versi dan nomor build APK, misalnya versi 3.0.0 build 3:

```powershell
flutter build apk --release --build-name=3.0.0 --build-number=3 --dart-define-from-file=.vscode\firebase.local.json
```

Nilai tersebut hanya berlaku untuk build itu, tanpa mengubah `pubspec.yaml`.
Jika opsi versi tidak disertakan, Flutter memakai nilai `version` di
[`pubspec.yaml`](pubspec.yaml), misalnya `3.0.0+3`. Naikkan nomor build
(`versionCode`) untuk setiap rilis baru, terutama saat mengunggah ke Google Play.
Halaman **Tentang Aplikasi** membaca versi dan nomor build dari aplikasi yang
terpasang, sehingga mengikuti nilai yang digunakan saat build. Penandatanganan
release memerlukan konfigurasi `android/key.properties` dan keystore release
yang sesuai. Gunakan application ID dan sertifikat penandatanganan yang sama
agar APK dapat memperbarui aplikasi yang sudah terpasang.

APK berada di `build/app/outputs/flutter-apk/app-release.apk`. Login Google
pada APK release juga memerlukan SHA-1 dari sertifikat penandatanganan release
yang didaftarkan pada aplikasi Android di Firebase.

Nilai tersebut adalah konfigurasi aplikasi Firebase, bukan kredensial admin.
Jangan pernah memasukkan service-account key ke aplikasi. Jika nilai belum
dikonfigurasi, fitur akun menampilkan kesalahan setup dan fitur lokal lainnya
tetap dapat digunakan. Nama dan nomor profil disinkronkan melalui Firestore;
foto pilihan dan catatan transaksi tersimpan di perangkat dan ikut dalam backup
Google Drive manual.

## Menu pengguna dan kunci aplikasi

Isi halaman **Tentang Aplikasi** dapat diubah pada bagian teks di awal file
[`lib/screens/about_aplikasi.dart`](lib/screens/about_aplikasi.dart), termasuk tanggal rilis,
email saran, dan ringkasan penambahan serta perbaikan versi 3.0.0. Tanggal yang
dikosongkan ditampilkan sebagai belum diisi. Terjemahan teks tersebut
serta label menu, tombol, dan formulir tersedia di
[`lib/constants/label_aplikasi.dart`](lib/constants/label_aplikasi.dart). Cari teks aslinya, lalu
ubah nilai `id` untuk bahasa Indonesia atau `en` untuk bahasa Inggris; jangan
ubah teks kunci di sebelah kiri. Beberapa label digunakan di beberapa tempat.
Data transaksi yang tersimpan tidak diubah oleh file label.
Jalankan ulang aplikasi setelah mengedit.

Ikon pengguna di kanan atas membuka menu pengguna. Kartu **Data pengguna**
menampilkan foto profil lokal atau foto Google, dan diperbarui setelah
perubahan profil; ikon umum digunakan jika foto tidak tersedia. Halaman ini memuat
**Pengaturan keamanan** dan **Cadangan Google Drive**. Masuk dengan akun Google
profil diperlukan untuk mengatur, mengubah, atau menghapus PIN. PIN yang sudah
ada tetap melindungi dan membuka aplikasi meskipun akun profil belum masuk.
Pengguna dapat mengatur atau menghapus PIN 6 angka serta menghubungkan akun
Google sebagai cara alternatif untuk pemulihan PIN. Aplikasi
terkunci otomatis ketika dibuka kembali setelah berpindah ke aplikasi lain.
PIN disimpan sebagai hash dengan salt acak di penyimpanan aman Android, bukan
sebagai teks biasa. Kunci Android tidak ikut dicadangkan oleh backup sistem;
gunakan backup Google Drive di aplikasi.

Layar kunci membatasi akses melalui aplikasi, tetapi tidak mengenkripsi file
database SQLite secara keseluruhan.

### Pemulihan PIN

Sebelum lupa PIN, buka **Pengguna > Data pengguna > Pengaturan keamanan >
Akun pemulihan PIN** dan hubungkan akun Google yang sama dengan profil.
Jika akun pemulihan lama berbeda, hubungkan akun profil terlebih dahulu sebelum
mengatur atau mengubah PIN.
Identitas akun pemulihan tersimpan di penyimpanan
aman perangkat. Pada layar kunci, **Lupa PIN?** dapat memverifikasi akun yang
sama melalui Google atau tautan sekali pakai yang dikirim ke email akun.
Setelah verifikasi, masukkan dan konfirmasi PIN baru. Jika tautan tidak membuka
aplikasi, salin alamat tautannya dari email dan gunakan **Masukkan tautan
email** pada perangkat yang meminta tautan tersebut.

Firebase Authentication harus mengaktifkan **Google**, **Email/Password**,
dan **Email link (passwordless sign-in)**. Domain Firebase Hosting bawaan harus
tersedia; untuk Android App Links daftarkan SHA-1 dan SHA-256 sertifikat
penandatanganan di Firebase. Daftarkan juga sertifikat rilis/Play App Signing
untuk aplikasi rilis. Build harus memakai `FIREBASE_PROJECT_ID` yang sama dengan
proyek Firebase agar Android menangani domain tautan yang benar. Pengiriman
email memerlukan koneksi internet dan mengikuti batas Firebase Authentication.
Pastikan alur email dan pembukaan tautan berhasil di perangkat sebelum
mengandalkannya.

Login Google dapat menggunakan sesi Google yang sudah ada pada perangkat dan
tidak selalu meminta sandi Google lagi. Jika akun pemulihan belum dihubungkan
sebelum PIN terlupa, tidak ada reset melalui akun tersebut. PIN dan identitas
pemulihannya bersifat lokal, bukan bagian backup Google Drive.

## Hutang dan piutang

Ketuk nama seseorang untuk membuka halaman hutang atau piutangnya. Gunakan
pilihan status untuk melihat transaksi belum atau sudah dibayar; transaksi lain
dapat ditambahkan dari halaman tersebut. Ringkasan menampilkan total tagihan,
jumlah sudah dibayar, dan sisa tagihan untuk jenis yang dipilih, terlepas dari
filter status. Ketuk ikon profil orang untuk melunasi sisa tagihan non-cicilan
pada kelompok dan siklus yang sedang dibuka. Konfirmasi menampilkan nominal
setelah dikurangi pembayaran kelompok sebelumnya, dengan pilihan rekening,
pengaruh saldo, dan bukti pembayaran. Transaksi asal tetap tersimpan; pembayaran
terlihat di **Pembayaran**. Cicilan terjadwal tidak ikut dilunasi.
Penanda lunas manual dari data lama tetap memiliki sisa nol tanpa pembayaran.
Di daftar orang, **Sudah dibayar** hanya menampilkan kelompok yang semua
tagihannya sudah lunas. Pilihan status di detail orang
terpisah dari daftar orang; di sana pembayaran yang sudah dicatat terlihat
meskipun tagihannya belum lunas, termasuk pembayaran cicilan terjadwal.
Setelah satu kelompok lunas, tagihan baru untuk orang dan jenis yang sama
dibuat dalam kelompok baru. Ringkasan dan riwayat kedua kelompok terpisah.
Pada data lama, transaksi yang sudah lunas tetap terpisah dari transaksi
yang belum lunas apabila keduanya ada pada orang dan jenis yang sama.
Tombol **Terima** dan **Memberikan** mengikuti jenis pada halaman orang:
untuk piutang, Memberikan menambah piutang dan Terima mencatat pembayaran;
untuk hutang, Terima menambah hutang dan Memberikan mencatat pembayaran.
Saat menambah hutang atau piutang dari detail orang, sistem cicilan dapat
diaktifkan dengan pengaturan otomatis atau nominal bulanan sendiri, termasuk
uang muka, bunga, dan tanggal cicilan pertama seperti pada form transaksi baru.
Pembayaran kelompok dicatat terpisah dan tidak boleh melebihi sisa tagihan
non-cicilan. Keterangan pembayaran kelompok bersifat opsional; jika dikosongkan,
riwayat menampilkan "Pembayaran". Pembayaran jadwal cicilan dicatat melalui centang pada jadwal;
gunakan ikon jadwal pada transaksi untuk membuka jadwal dan riwayat cicilan.
Setiap pembayaran non-cicilan
terlihat di tab **Sudah dibayar**, termasuk pembayaran sebagian; transaksi
yang masih bersisa tetap terlihat di tab **Belum dibayar**. Nominal awal
tetap, sedangkan pembayaran mengurangi sisa tagihan.
Pembayaran non-cicilan dapat dihapus dari detail orang dalam 24 jam sejak
dicatat; sisa tagihan dihitung ulang. Pembayaran lama tanpa waktu pencatatan
tidak dapat dihapus dengan fitur ini karena batas waktunya tidak dapat dipastikan.
Ketuk transaksi yang belum lunas untuk mengubah keterangan, nominal, tanggal,
serta pilihan pengaruh saldo dan rekening. Riwayat cicilan dapat diubah atau
dihapus; total pembayaran dan status lunas akan dihitung ulang.

Ikon pensil pada halaman orang mengubah nama di seluruh hutang dan piutangnya;
nama yang sudah digunakan orang lain tidak dapat dipakai. Ikon hapus, setelah
konfirmasi, menghapus transaksi dan riwayat pembayaran pada kelompok yang
sedang dibuka; kelompok lain tetap tersimpan.

Hutang dan piutang yang belum lunas dapat diubah kapan saja. Jika sudah ada
cicilan, jenis transaksi tidak dapat diubah dan nominal tidak boleh lebih kecil
dari total cicilan. Setelah 24 jam, hutang/piutang tidak dapat diubah menjadi
transaksi kas. Transaksi yang sudah dibayar tidak dapat diubah.

Pada daftar **Sudah dibayar**, menghapus transaksi juga menghapus seluruh
riwayat cicilannya dan mengeluarkan transaksi tersebut dari laporan.

## Pencatatan dari notifikasi

Di Android, buka **Pengguna > Catat transaksi dari notifikasi** untuk
mengaktifkan fitur dan memberikan akses notifikasi. Fitur memproses notifikasi
di perangkat untuk mencatat transaksi yang dikenali; periksa kembali hasilnya.
Pengaturan dan izin yang sebelumnya diberikan mungkin tetap berlaku setelah
pembaruan. Akses notifikasi dapat memicu peringatan Google Play Protect saat
APK dipasang dari luar Google Play.

Notifikasi GoPay untuk transfer terkirim dan notifikasi BRImo tentang dana
masuk dapat dikenali berdasarkan isi notifikasinya. Format lain belum tentu
didukung. Notifikasi dengan arah atau nominal yang ambigu tidak dicatat.

Untuk menambah pola sendiri, buka **Pengguna > Catat transaksi dari notifikasi
> Aturan notifikasi**. Pilih aplikasi terpasang melalui tombol **Pilih aplikasi**,
atau masukkan package Android secara manual jika aplikasi tidak muncul (contoh
`com.gojek.gopay` atau `id.co.bri.brimo`). Daftar berisi aplikasi yang dapat
dibuka dari peluncur Android; aplikasi yang namanya tampak berkaitan dengan
keuangan ditampilkan lebih dulu dan aplikasi lainnya tetap dapat dicari.
Pengelompokan ini hanya perkiraan. Daftar hanya
diakses di perangkat saat pemilih dibuka dan tidak dikirim ke pihak lain.
Masukkan kata kunci tetap dan jenis
pemasukan/pengeluaran. Kata kunci tidak membedakan huruf besar dan kecil; jangan
sertakan nominal yang berubah, nomor rekening, nama, OTP, atau data pribadi.
Aturan tersimpan di perangkat, bukan di cadangan Google Drive. Aturan cocok
diprioritaskan; jika tidak ada yang cocok, pola bawaan tetap digunakan. Bila
beberapa aturan cocok dengan jenis berbeda atau nominal Rp/IDR tidak jelas,
transaksi tidak dicatat. Aturan berlaku untuk notifikasi baru.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
