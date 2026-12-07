# Changelog

Perubahan yang dapat diverifikasi sejak versi `2.0.0+2`. Riwayat commit tidak
tersedia, sehingga daftar ini disusun dari PRD, README, dan riwayat pengerjaan
yang tersedia; kelengkapannya terhadap seluruh perubahan sejak versi tersebut
tidak dapat dipastikan.

## [3.0.0+3]

### Ditambahkan

- Grafik donat progres pelunasan hutang dan piutang di bawah ringkasan total,
  serta batang progres pada detail orang untuk siklus yang dibuka. Perhitungan
  mencakup cicilan, uang muka, pembayaran kelompok, pelunasan manual, dan
  kredit, dengan penanganan kondisi kosong.
- Mode Toko opsional melalui Menu Pengguna, nonaktif secara default, dengan
  tab kelima dan ringkasan omzet, modal, laba, serta riwayat penjualan.
- Penjualan lunas atau kasbon: pilihan rekening tujuan, pencatatan piutang
  terkait, siklus tagihan dan saran nama pembeli dari nama yang sudah tercatat.
- Halaman Daftar Produk untuk mencari, menambah, mengubah, dan menghapus
  produk; saran nama produk dan pilihan menyimpan harga ke katalog saat
  mencatat penjualan.
- Produk digital dan fisik, stok awal, indikator sisa stok, restock dengan
  opsi mencatat biaya kulakan, serta jumlah dan total pada formulir penjualan.
- Halaman Rekap Toko dengan periode bulanan, tahunan, dan rentang tanggal,
  grafik omzet/modal/laba, rata-rata laba per hari aktif, serta peringkat
  produk berdasarkan unit terjual dan laba.
- Ringkasan penambahan dan perbaikan pada halaman Tentang Aplikasi, dengan
  label dan terjemahan Indonesia serta Inggris.

### Diubah

- Transaksi bulan berjalan ditampilkan langsung; riwayat sebelumnya
  dikelompokkan dalam accordion tahun dan bulan, dengan hanya satu tahun dan
  satu bulan terbuka sekaligus. Ringkasan ditampilkan saat dibuka dan
  pengelompokan mengikuti filter tanggal.
- Header ringkasan Hari ini dan Bulan ini pada Toko diberi warna, dan tampilan
  tanggal riwayat penjualan diselaraskan dengan Arus Kas.
- Saran produk memprioritaskan awalan, dibatasi 20 hasil dan dapat digulir.
  Stok produk fisik ditampilkan pada saran.
- Penjualan produk fisik memvalidasi dan mengurangi stok secara atomik;
  pembatalan mengembalikan stok. Potongan rekening modal dapat diatur dan
  nonaktif secara default untuk produk fisik, aktif untuk produk digital.
- Migrasi SQLite ditingkatkan dari versi 23 melalui 24 ke 25 untuk katalog,
  penjualan, jenis produk, dan stok. Produk fisik tidak dapat dihapus atau
  diubah menjadi digital selama masih ada penjualan yang dapat dibatalkan.
- Format cadangan ditingkatkan dari versi 5 melalui 6 ke 7 untuk menyertakan
  katalog, penjualan, dan data stok. Pemulihan cadangan versi 1–6 tetap
  didukung; cadangan versi 7 tidak dapat dipulihkan oleh aplikasi versi lama.
- Versi aplikasi menjadi `3.0.0+3`. Label menu dan halaman menjadi
  **Tentang Aplikasi** dalam bahasa Indonesia dan **About Aplikasi** dalam
  bahasa Inggris.

### Diperbaiki

- Pembatalan formulir penjualan setelah mengetik nama produk tidak lagi
  melepas controller sebelum animasi penutupan selesai.
- Pengubahan penjualan dengan jumlah lebih dari satu mempertahankan jumlah
  dan pilihan potong modal serta menggunakan harga per unit yang benar.
- Kartu dan ikon sakelar Mode Toko diselaraskan dengan menu Pengguna lainnya
  pada tema terang dan gelap.
