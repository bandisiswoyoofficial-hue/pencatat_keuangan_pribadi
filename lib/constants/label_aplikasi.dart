// Ubah nilai id dan en; jangan ubah teks di sebelah kiri tanda titik dua.
// Contoh: 'Simpan': (id: 'Catat', en: 'Save'),
// Beberapa label digunakan di lebih dari satu tempat.
const labelAplikasi = <String, ({String id, String en})>{
  'Struk': (id: 'Struk', en: 'Receipt'),
  'Pratinjau Struk': (id: 'Pratinjau Struk', en: 'Receipt preview'),
  'Atur Header Struk': (id: 'Atur Header Struk', en: 'Set receipt header'),
  'Alamat': (id: 'Alamat', en: 'Address'),
  'No. HP/WA': (id: 'No. HP/WA', en: 'Phone / WhatsApp'),
  'Catatan Kaki (Footer)': (id: 'Catatan Kaki (Footer)', en: 'Footer note'),
  'Nama, alamat, HP/WA, dan catatan kaki': (
    id: 'Nama, alamat, HP/WA, dan catatan kaki',
    en: 'Name, address, phone / WhatsApp, and footer',
  ),
  'Profil pengguna gagal dimuat untuk struk.': (
    id: 'Profil pengguna gagal dimuat untuk struk.',
    en: 'Could not load the user profile for the receipt.',
  ),
  'Header & Catatan Kaki Struk': (
    id: 'Header & Catatan Kaki Struk',
    en: 'Receipt header & footer',
  ),
  'Nama Toko': (id: 'Nama Toko', en: 'Shop name'),
  'Alamat / HP Toko': (id: 'Alamat / HP Toko', en: 'Shop address / phone'),
  'Catatan Kaki Struk': (id: 'Catatan Kaki Struk', en: 'Receipt footer'),
  'No. Transaksi': (id: 'No. Transaksi', en: 'Transaction no.'),
  'Tanggal & Waktu': (id: 'Tanggal & Waktu', en: 'Date & time'),
  'Status': (id: 'Status', en: 'Status'),
  'Dibayar (Lunas)': (id: 'Dibayar (Lunas)', en: 'Paid'),
  'Sisa Bon (Kasbon)': (id: 'Sisa Bon (Kasbon)', en: 'Credit balance'),
  'KASBON': (id: 'KASBON', en: 'ON CREDIT'),
  'SEBAGIAN BON': (id: 'SEBAGIAN BON', en: 'PARTLY ON CREDIT'),
  'SN': (id: 'SN', en: 'SN'),
  'Gunakan SN': (id: 'Gunakan SN', en: 'Include SN'),
  'Waktu pencatatan': (id: 'Waktu pencatatan', en: 'Recorded at'),
  'Qty': (id: 'Qty', en: 'Qty'),
  'Harga Satuan': (id: 'Harga Satuan', en: 'Unit price'),
  'Total Bayar': (id: 'Total Bayar', en: 'Total'),
  'Subtotal': (id: 'Subtotal', en: 'Subtotal'),
  'Grand Total': (id: 'Grand Total', en: 'Grand total'),
  '+ Tambah ke Daftar': (id: '+ Tambah ke Daftar', en: '+ Add to List'),
  'Daftar Penjualan': (id: 'Daftar Penjualan', en: 'Sales list'),
  'Pilih Banyak': (id: 'Pilih Banyak', en: 'Select multiple'),
  'Struk Terpilih': (id: 'Struk Terpilih', en: 'Selected receipt'),
  'Penjualan terpilih tidak lagi tersedia.': (
    id: 'Penjualan terpilih tidak lagi tersedia.',
    en: 'A selected sale is no longer available.',
  ),
  'LUNAS': (id: 'LUNAS', en: 'PAID'),
  'BELUM LUNAS (KASBON)': (id: 'BELUM LUNAS (KASBON)', en: 'UNPAID (CREDIT)'),
  'Bagikan Struk (PNG)': (id: 'Bagikan Struk (PNG)', en: 'Share receipt (PNG)'),
  'Ukuran Kertas': (id: 'Ukuran Kertas', en: 'Paper size'),
  'Ukuran kertas gagal dimuat.': (
    id: 'Ukuran kertas gagal dimuat.',
    en: 'Could not load paper size.',
  ),
  'Ukuran kertas gagal disimpan.': (
    id: 'Ukuran kertas gagal disimpan.',
    en: 'Could not save paper size.',
  ),
  'Cetak Bluetooth': (id: 'Cetak Bluetooth', en: 'Bluetooth print'),
  'Pilih Printer Bluetooth': (
    id: 'Pilih Printer Bluetooth',
    en: 'Select Bluetooth printer',
  ),
  'Printer terakhir gagal terhubung. Pilih printer.': (
    id: 'Printer terakhir gagal terhubung. Pilih printer.',
    en: 'Could not connect to the last printer. Select a printer.',
  ),
  'Printer terhubung.': (id: 'Printer terhubung.', en: 'Printer connected.'),
  'Cetak Bluetooth (58mm)': (
    id: 'Cetak Bluetooth (58mm)',
    en: 'Bluetooth print (58mm)',
  ),
  'Penjualan tersimpan': (id: 'Penjualan tersimpan', en: 'Sale saved'),
  'Otomatis Buka Struk Setelah Simpan': (
    id: 'Otomatis Buka Struk Setelah Simpan',
    en: 'Automatically open receipt after saving',
  ),
  'Buka / Cetak Struk': (id: 'Buka / Cetak Struk', en: 'Open / Print receipt'),
  'Selesai': (id: 'Selesai', en: 'Done'),
  'Penjualan tersimpan, tetapi struk gagal dibuka.': (
    id: 'Penjualan tersimpan, tetapi struk gagal dibuka.',
    en: 'The sale was saved, but the receipt could not be opened.',
  ),
  'Pengaturan struk otomatis gagal dimuat.': (
    id: 'Pengaturan struk otomatis gagal dimuat.',
    en: 'Could not load automatic receipt settings.',
  ),
  'Pengaturan struk otomatis gagal disimpan.': (
    id: 'Pengaturan struk otomatis gagal disimpan.',
    en: 'Could not save automatic receipt settings.',
  ),
  'Pengaturan struk otomatis gagal dimuat. Pilih tindakan secara manual.': (
    id: 'Pengaturan struk otomatis gagal dimuat. Pilih tindakan secara manual.',
    en: 'Could not load automatic receipt settings. Choose an action manually.',
  ),
  'Pilih printer terpasang': (
    id: 'Pilih printer terpasang',
    en: 'Choose a paired printer',
  ),
  'Pengaturan struk gagal dimuat.': (
    id: 'Pengaturan struk gagal dimuat.',
    en: 'Could not load receipt settings.',
  ),
  'Pengaturan struk gagal disimpan.': (
    id: 'Pengaturan struk gagal disimpan.',
    en: 'Could not save receipt settings.',
  ),
  'Struk gagal dibagikan.': (
    id: 'Struk gagal dibagikan.',
    en: 'Could not share the receipt.',
  ),
  'Cetak Bluetooth hanya tersedia di Android.': (
    id: 'Cetak Bluetooth hanya tersedia di Android.',
    en: 'Bluetooth printing is available on Android only.',
  ),
  'Izin Bluetooth diperlukan untuk mencetak.': (
    id: 'Izin Bluetooth diperlukan untuk mencetak.',
    en: 'Bluetooth permission is required to print.',
  ),
  'Aktifkan Bluetooth terlebih dahulu.': (
    id: 'Aktifkan Bluetooth terlebih dahulu.',
    en: 'Turn on Bluetooth first.',
  ),
  'Tidak ada perangkat Bluetooth terpasang.': (
    id: 'Tidak ada perangkat Bluetooth terpasang.',
    en: 'No paired Bluetooth devices found.',
  ),
  'Struk dikirim ke printer.': (
    id: 'Struk dikirim ke printer.',
    en: 'Receipt sent to printer.',
  ),
  'Struk gagal dicetak. Periksa printer Bluetooth.': (
    id: 'Struk gagal dicetak. Periksa printer Bluetooth.',
    en: 'Could not print the receipt. Check the Bluetooth printer.',
  ),
  'Toko': (id: 'Toko', en: 'Shop'),
  'Data tersimpan, tetapi gagal dimuat ulang.': (
    id: 'Data tersimpan, tetapi gagal dimuat ulang.',
    en: 'Data was saved, but could not be reloaded.',
  ),
  'Data dihapus, tetapi gagal dimuat ulang.': (
    id: 'Data dihapus, tetapi gagal dimuat ulang.',
    en: 'Data was deleted, but could not be reloaded.',
  ),
  'Mode Toko': (id: 'Mode Toko', en: 'Shop mode'),
  'Tampilkan tab Toko': (id: 'Tampilkan tab Toko', en: 'Show the Shop tab'),
  'Mode Toko gagal dimuat.': (
    id: 'Mode Toko gagal dimuat.',
    en: 'Could not load Shop mode.',
  ),
  'Mode Toko gagal disimpan.': (
    id: 'Mode Toko gagal disimpan.',
    en: 'Could not save Shop mode.',
  ),
  'Hari ini': (id: 'Hari ini', en: 'Today'),
  'Bulan ini': (id: 'Bulan ini', en: 'This month'),
  'Omzet': (id: 'Omzet', en: 'Revenue'),
  'Total Modal': (id: 'Total Modal', en: 'Total cost'),
  'Laba Bersih': (id: 'Laba Bersih', en: 'Net profit'),
  'Riwayat penjualan': (id: 'Riwayat penjualan', en: 'Sales history'),
  'Daftar Produk': (id: 'Daftar Produk', en: 'Product list'),
  'Cari produk': (id: 'Cari produk', en: 'Search products'),
  'Rekap / Laporan': (id: 'Rekap / Laporan', en: 'Summary / Report'),
  'Detail Rekap Toko': (id: 'Detail Rekap Toko', en: 'Shop summary'),
  'Bulanan': (id: 'Bulanan', en: 'Monthly'),
  'Custom Rentang Tanggal': (
    id: 'Custom Rentang Tanggal',
    en: 'Custom date range',
  ),
  'Periode sebelumnya': (id: 'Periode sebelumnya', en: 'Previous period'),
  'Periode berikutnya': (id: 'Periode berikutnya', en: 'Next period'),
  'Total Omzet': (id: 'Total Omzet', en: 'Total revenue'),
  'Status saat penjualan': (
    id: 'Status saat penjualan',
    en: 'Status at time of sale',
  ),
  'Produk': (id: 'Produk', en: 'Products'),
  'Rata-rata laba per hari aktif': (
    id: 'Rata-rata laba per hari aktif',
    en: 'Average profit per active day',
  ),
  'Perbandingan per hari aktif': (
    id: 'Perbandingan per hari aktif',
    en: 'Comparison by active day',
  ),
  'Perbandingan per bulan': (
    id: 'Perbandingan per bulan',
    en: 'Comparison by month',
  ),
  'Peringkat produk': (id: 'Peringkat produk', en: 'Product ranking'),
  'Jumlah terjual': (id: 'Jumlah terjual', en: 'Quantity sold'),
  'Jenis Produk': (id: 'Jenis Produk', en: 'Product type'),
  'Digital / Non-Fisik': (
    id: 'Digital / Non-Fisik',
    en: 'Digital / Non-physical',
  ),
  'Fisik': (id: 'Fisik', en: 'Physical'),
  'Stok Awal': (id: 'Stok Awal', en: 'Initial stock'),
  'Sisa stok': (id: 'Sisa stok', en: 'Stock remaining'),
  'Stok Habis': (id: 'Stok Habis', en: 'Out of stock'),
  'Tambah Stok': (id: 'Tambah Stok', en: 'Add stock'),
  'Jumlah Stok': (id: 'Jumlah Stok', en: 'Stock quantity'),
  'Catat pengeluaran kulakan': (
    id: 'Catat pengeluaran kulakan',
    en: 'Record inventory purchase expense',
  ),
  'Total Biaya Kulakan': (
    id: 'Total Biaya Kulakan',
    en: 'Total inventory cost',
  ),
  'Penambahan stok gagal disimpan.': (
    id: 'Penambahan stok gagal disimpan.',
    en: 'Could not save the stock addition.',
  ),
  'Nama produk sudah digunakan.': (
    id: 'Nama produk sudah digunakan.',
    en: 'The product name is already in use.',
  ),
  'Mengubah ke digital akan menghapus sisa stok.': (
    id: 'Mengubah ke digital akan menghapus sisa stok.',
    en: 'Changing to digital will remove the remaining stock.',
  ),
  'Jumlah': (id: 'Jumlah', en: 'Quantity'),
  'Jumlah (Qty)': (id: 'Jumlah (Qty)', en: 'Quantity (Qty)'),
  'Total Jual': (id: 'Total Jual', en: 'Total sales'),
  'Potong rekening modal': (
    id: 'Potong rekening modal',
    en: 'Deduct from cost account',
  ),
  'Stok produk tidak mencukupi.': (
    id: 'Stok produk tidak mencukupi.',
    en: 'Insufficient product stock.',
  ),
  'Jumlah atau harga penjualan tidak valid.': (
    id: 'Jumlah atau harga penjualan tidak valid.',
    en: 'Invalid sale quantity or price.',
  ),
  'Produk fisik penjualan tidak ditemukan.': (
    id: 'Produk fisik penjualan tidak ditemukan.',
    en: 'The physical product for this sale was not found.',
  ),
  'Stok produk penjualan tidak dapat dikembalikan.': (
    id: 'Stok produk penjualan tidak dapat dikembalikan.',
    en: 'The stock for this sale could not be restored.',
  ),
  'Produk tidak dapat dihapus selama penjualan masih dapat dibatalkan.': (
    id: 'Produk tidak dapat dihapus selama penjualan masih dapat dibatalkan.',
    en: 'The product cannot be deleted while a sale can still be reversed.',
  ),
  'Jenis produk tidak dapat diubah selama penjualan masih dapat dibatalkan.': (
    id: 'Jenis produk tidak dapat diubah selama penjualan masih dapat dibatalkan.',
    en: 'The product type cannot be changed while a sale can still be reversed.',
  ),
  'Jenis produk atau stok tidak valid.': (
    id: 'Jenis produk atau stok tidak valid.',
    en: 'Invalid product type or stock.',
  ),
  'Stok hanya dapat ditambahkan ke produk fisik.': (
    id: 'Stok hanya dapat ditambahkan ke produk fisik.',
    en: 'Stock can only be added to physical products.',
  ),
  'Data penambahan stok tidak valid.': (
    id: 'Data penambahan stok tidak valid.',
    en: 'Invalid stock addition details.',
  ),
  'Belum ada penjualan.': (id: 'Belum ada penjualan.', en: 'No sales yet.'),
  'Belum ada produk.': (id: 'Belum ada produk.', en: 'No products yet.'),
  'Tambah penjualan': (id: 'Tambah penjualan', en: 'Add sale'),
  'Ubah penjualan': (id: 'Ubah penjualan', en: 'Edit sale'),
  'Hapus penjualan?': (id: 'Hapus penjualan?', en: 'Delete sale?'),
  'Saldo dan piutang terkait akan dibatalkan.': (
    id: 'Saldo dan piutang terkait akan dibatalkan.',
    en: 'The related balance changes and receivable will be reversed.',
  ),
  'Penjualan gagal dihapus.': (
    id: 'Penjualan gagal dihapus.',
    en: 'Could not delete the sale.',
  ),
  'Penjualan gagal disimpan.': (
    id: 'Penjualan gagal disimpan.',
    en: 'Could not save the sale.',
  ),
  'Isi data penjualan yang valid.': (
    id: 'Isi data penjualan yang valid.',
    en: 'Enter valid sale details.',
  ),
  'Nama Produk': (id: 'Nama Produk', en: 'Product name'),
  'Harga Modal': (id: 'Harga Modal', en: 'Cost price'),
  'Harga Jual': (id: 'Harga Jual', en: 'Sale price'),
  'Rekening Sumber Modal': (id: 'Rekening Sumber Modal', en: 'Cost account'),
  'Rekening Tujuan Terima': (
    id: 'Rekening Tujuan Terima',
    en: 'Receiving account',
  ),
  'Status Pembayaran': (id: 'Status Pembayaran', en: 'Payment status'),
  'Kasbon': (id: 'Kasbon', en: 'On credit'),
  'Nama Pembeli': (id: 'Nama Pembeli', en: 'Buyer name'),
  'Simpan ke daftar produk': (
    id: 'Simpan ke daftar produk',
    en: 'Save to product list',
  ),
  'Tambah produk': (id: 'Tambah produk', en: 'Add product'),
  'Ubah produk': (id: 'Ubah produk', en: 'Edit product'),
  'Hapus produk': (id: 'Hapus produk', en: 'Delete product'),
  'Hapus produk?': (id: 'Hapus produk?', en: 'Delete product?'),
  'Riwayat penjualan tidak akan dihapus.': (
    id: 'Riwayat penjualan tidak akan dihapus.',
    en: 'Sales history will not be deleted.',
  ),
  'Produk gagal dihapus.': (
    id: 'Produk gagal dihapus.',
    en: 'Could not delete the product.',
  ),
  'Produk gagal disimpan.': (
    id: 'Produk gagal disimpan.',
    en: 'Could not save the product.',
  ),
  'Nama produk sudah digunakan atau produk gagal disimpan.': (
    id: 'Nama produk sudah digunakan atau produk gagal disimpan.',
    en: 'The product name is already in use or the product could not be saved.',
  ),
  'Isi nama dan harga produk yang valid.': (
    id: 'Isi nama dan harga produk yang valid.',
    en: 'Enter a valid product name and prices.',
  ),
  'Nama produk atau harga tidak valid.': (
    id: 'Nama produk atau harga tidak valid.',
    en: 'Invalid product name or prices.',
  ),
  'Data penjualan tidak valid.': (
    id: 'Data penjualan tidak valid.',
    en: 'Invalid sale details.',
  ),
  'Penjualan tidak ditemukan.': (
    id: 'Penjualan tidak ditemukan.',
    en: 'Sale not found.',
  ),
  'Produk tidak ditemukan.': (
    id: 'Produk tidak ditemukan.',
    en: 'Product not found.',
  ),
  'Batas waktu mengubah atau menghapus penjualan sudah lewat.': (
    id: 'Batas waktu mengubah atau menghapus penjualan sudah lewat.',
    en: 'The time limit for editing or deleting this sale has expired.',
  ),
  'Penjualan dengan piutang yang sudah dibayar tidak dapat diubah atau dihapus.':
      (
        id: 'Penjualan dengan piutang yang sudah dibayar tidak dapat diubah atau dihapus.',
        en: 'A sale with a paid receivable cannot be edited or deleted.',
      ),
  'Penjualan dengan jadwal cicilan tidak dapat diubah.': (
    id: 'Penjualan dengan jadwal cicilan tidak dapat diubah.',
    en: 'A sale with an installment schedule cannot be edited.',
  ),
  'Kelola kategori buatan': (
    id: 'Kelola kategori buatan',
    en: 'Manage custom categories',
  ),
  'Menghapus kategori tidak mengubah transaksi yang sudah dicatat.': (
    id: 'Menghapus kategori tidak mengubah transaksi yang sudah dicatat.',
    en: 'Deleting a category does not change existing transactions.',
  ),
  'Belum ada kategori buatan.': (
    id: 'Belum ada kategori buatan.',
    en: 'No custom categories yet.',
  ),
  'Hapus kategori': (id: 'Hapus kategori', en: 'Delete category'),
  'Hapus kategori?': (id: 'Hapus kategori?', en: 'Delete category?'),
  'Kategori tidak ditemukan.': (
    id: 'Kategori tidak ditemukan.',
    en: 'Category not found.',
  ),
  'Kategori gagal dihapus. Coba lagi.': (
    id: 'Kategori gagal dihapus. Coba lagi.',
    en: 'Could not delete the category. Try again.',
  ),
  'Konfirmasi pembayaran': (id: 'Konfirmasi pembayaran', en: 'Confirm payment'),
  'Lunasi sisa tagihan non-cicilan': (
    id: 'Lunasi sisa tagihan non-cicilan',
    en: 'Pay the remaining non-installment balance',
  ),
  'Lunasi hutang/piutang non-cicilan': (
    id: 'Lunasi hutang/piutang non-cicilan',
    en: 'Pay non-installment debt or receivable',
  ),
  'Sisa tagihan berubah. Coba lagi.': (
    id: 'Sisa tagihan berubah. Coba lagi.',
    en: 'The remaining balance changed. Try again.',
  ),
  'Batalkan pembayaran?': (id: 'Batalkan pembayaran?', en: 'Cancel payment?'),
  'Apakah Anda yakin ingin mencatat pembayaran ini?': (
    id: 'Apakah Anda yakin ingin mencatat pembayaran ini?',
    en: 'Are you sure you want to record this payment?',
  ),
  'Apakah Anda yakin ingin mencatat pembayaran uang muka ini?': (
    id: 'Apakah Anda yakin ingin mencatat pembayaran uang muka ini?',
    en: 'Are you sure you want to record this down payment?',
  ),
  'Apakah Anda yakin cicilan ini telah dibayar?': (
    id: 'Apakah Anda yakin cicilan ini telah dibayar?',
    en: 'Are you sure this installment has been paid?',
  ),
  'Batalkan pembayaran cicilan ini? Bukti pembayarannya juga akan dihapus.': (
    id: 'Batalkan pembayaran cicilan ini? Bukti pembayarannya juga akan dihapus.',
    en: 'Cancel this installment payment? Its payment proof will also be deleted.',
  ),
  'Pilih bukti pembayaran (opsional)': (
    id: 'Pilih bukti pembayaran (opsional)',
    en: 'Choose payment proof (optional)',
  ),
  'Bukti pembayaran': (id: 'Bukti pembayaran', en: 'Payment proof'),
  'Lihat bukti pembayaran': (
    id: 'Lihat bukti pembayaran',
    en: 'View payment proof',
  ),
  'Hapus bukti': (id: 'Hapus bukti', en: 'Remove proof'),
  'Tutup': (id: 'Tutup', en: 'Close'),
  'Ya, lanjutkan': (id: 'Ya, lanjutkan', en: 'Yes, continue'),
  'Bukti pembayaran maksimal 5 MB.': (
    id: 'Bukti pembayaran maksimal 5 MB.',
    en: 'Payment proof must not exceed 5 MB.',
  ),
  'Bukti pembayaran tidak valid atau terlalu besar.': (
    id: 'Bukti pembayaran tidak valid atau terlalu besar.',
    en: 'Payment proof is invalid or too large.',
  ),
  'Bukti pembayaran harus berupa PNG atau JPG yang valid.': (
    id: 'Bukti pembayaran harus berupa PNG atau JPG yang valid.',
    en: 'Payment proof must be a valid PNG or JPG.',
  ),
  'Bukti pembayaran gagal dipilih.': (
    id: 'Bukti pembayaran gagal dipilih.',
    en: 'Could not select payment proof.',
  ),
  'Bukti pembayaran gagal dibaca.': (
    id: 'Bukti pembayaran gagal dibaca.',
    en: 'Could not read payment proof.',
  ),
  'Bukti pembayaran tidak dapat ditampilkan.': (
    id: 'Bukti pembayaran tidak dapat ditampilkan.',
    en: 'Payment proof cannot be displayed.',
  ),
  'Navigasi: Dashboard': (id: 'Dashboard', en: 'Dashboard'),
  'Navigasi: Arus Kas': (id: 'Arus Kas', en: 'Arus Kas'),
  'Navigasi: Hutang': (id: 'Hutang', en: 'Hutang'),
  'Navigasi: Rekening': (id: 'Rekening', en: 'Rekening'),
  'Profil: Nomor telepon': (id: 'Nomor telepon', en: 'Nomor telepon'),
  'Ubah rekening: Nama rekening': (id: 'Nama rekening', en: 'Nama rekening'),
  'Tombol tambah rekening': (id: 'Tambah rekening', en: 'Tambah rekening'),
  'Tambah catatan': (id: 'Tambah catatan', en: 'Tambah catatan'),
  'Pengguna': (id: 'Pengguna', en: 'User'),
  'Masuk dengan Google untuk menggunakan fitur ini.': (
    id: 'Masuk dengan Google untuk menggunakan fitur ini.',
    en: 'Sign in with Google to use this feature.',
  ),
  'Akun pemulihan PIN': (id: 'Akun pemulihan PIN', en: 'PIN recovery account'),
  'Hubungkan akun Google sebelum Anda lupa PIN.': (
    id: 'Hubungkan akun Google sebelum Anda lupa PIN.',
    en: 'Connect a Google account before you forget your PIN.',
  ),
  'Akun pemulihan berhasil dihubungkan.': (
    id: 'Akun pemulihan berhasil dihubungkan.',
    en: 'Recovery account connected.',
  ),
  'Hubungkan': (id: 'Hubungkan', en: 'Connect'),
  'Lupa PIN?': (id: 'Lupa PIN?', en: 'Forgot PIN?'),
  'Lupa PIN': (id: 'Lupa PIN', en: 'Forgot PIN'),
  'Akun Google': (id: 'Akun Google', en: 'Google account'),
  'Kirim tautan email': (id: 'Kirim tautan email', en: 'Send email link'),
  'Masukkan tautan email': (
    id: 'Masukkan tautan email',
    en: 'Enter email link',
  ),
  'Tautan dari email': (id: 'Tautan dari email', en: 'Link from email'),
  'Verifikasi': (id: 'Verifikasi', en: 'Verify'),
  'Tautan tidak valid atau tidak diminta.': (
    id: 'Tautan tidak valid atau tidak diminta.',
    en: 'Link is invalid or was not requested.',
  ),
  'Tautan dikirim. Buka email pada perangkat ini.': (
    id: 'Tautan dikirim. Buka email pada perangkat ini.',
    en: 'Link sent. Open your email on this device.',
  ),
  'Akun pemulihan belum dihubungkan sebelum PIN terlupa.': (
    id: 'Akun pemulihan belum dihubungkan sebelum PIN terlupa.',
    en: 'A recovery account was not connected before the PIN was forgotten.',
  ),
  'Atur PIN baru': (id: 'Atur PIN baru', en: 'Set a new PIN'),
  'PIN harus 6 angka dan konfirmasinya sama.': (
    id: 'PIN harus 6 angka dan konfirmasinya sama.',
    en: 'PIN must contain 6 digits and match the confirmation.',
  ),
  'Data pengguna': (id: 'Data pengguna', en: 'User profile'),
  'Nama, email, dan nomor telepon': (
    id: 'Nama, email, dan nomor telepon',
    en: 'Name, email, and phone number',
  ),
  'Email Google': (id: 'Email Google', en: 'Google email'),
  'Nomor telepon': (id: 'Nomor telepon', en: 'Phone number'),
  'Ubah nama profil': (id: 'Ubah nama profil', en: 'Edit profile name'),
  'Nama tidak boleh kosong.': (
    id: 'Nama tidak boleh kosong.',
    en: 'Name cannot be empty.',
  ),
  'Terapkan': (id: 'Terapkan', en: 'Apply'),
  'Perubahan belum disimpan': (
    id: 'Perubahan belum disimpan',
    en: 'Unsaved changes',
  ),
  'Buang perubahan profil yang belum disimpan?': (
    id: 'Buang perubahan profil yang belum disimpan?',
    en: 'Discard unsaved profile changes?',
  ),
  'Buang perubahan': (id: 'Buang perubahan', en: 'Discard changes'),
  'Ubah foto profil': (id: 'Ubah foto profil', en: 'Change profile photo'),
  'Foto tersimpan di perangkat dan ikut backup Google Drive': (
    id: 'Foto tersimpan di perangkat dan ikut backup Google Drive',
    en: 'The photo is stored on this device and included in Google Drive backups',
  ),
  'Foto akan disimpan saat menyimpan profil': (
    id: 'Foto akan disimpan saat menyimpan profil',
    en: 'Photo will be saved when you save your profile',
  ),
  'Gunakan foto Google': (id: 'Gunakan foto Google', en: 'Use Google photo'),
  'Masuk dengan Google': (id: 'Masuk dengan Google', en: 'Sign in with Google'),
  'Simpan profil': (id: 'Simpan profil', en: 'Save profile'),
  'Keluar dari akun': (id: 'Keluar dari akun', en: 'Sign out'),
  'Profil berhasil disimpan.': (
    id: 'Profil berhasil disimpan.',
    en: 'Profile saved.',
  ),
  'Belum tersedia': (id: 'Belum tersedia', en: 'Not available'),
  'About Aplikasi': (id: 'Tentang Aplikasi', en: 'About Aplikasi'),
  'Pembaruan utama versi 3.0.0': (
    id: 'Pembaruan utama versi 3.0.0',
    en: 'Highlights in version 3.0.0',
  ),
  'Penambahan': (id: 'Penambahan', en: 'Added'),
  'Pembaruan: Perbaikan': (id: 'Perbaikan', en: 'Fixed'),
  'Mode Toko opsional dengan penjualan lunas atau kasbon dan piutang terhubung.':
      (
        id: 'Mode Toko opsional dengan penjualan lunas atau kasbon dan piutang terhubung.',
        en: 'Optional Shop mode with paid or credit sales and linked receivables.',
      ),
  'Katalog produk digital dan fisik, stok, restock, dan pencatatan biaya kulakan.':
      (
        id: 'Katalog produk digital dan fisik, stok, restock, dan pencatatan biaya kulakan.',
        en: 'Digital and physical product catalog, stock, restocking, and inventory purchase expenses.',
      ),
  'Rekap Toko dengan ringkasan, grafik, dan peringkat produk berdasarkan periode.':
      (
        id: 'Rekap Toko dengan ringkasan, grafik, dan peringkat produk berdasarkan periode.',
        en: 'Shop reports with summaries, charts, and product rankings by period.',
      ),
  'Cadangan versi 7 menyertakan produk dan penjualan serta mendukung pemulihan cadangan lama.':
      (
        id: 'Cadangan versi 7 menyertakan produk dan penjualan serta mendukung pemulihan cadangan lama.',
        en: 'Version 7 backups include products and sales and support restoring older backups.',
      ),
  'Saran produk dibatasi dan dapat digulir; saran nama pembeli menggunakan nama yang sudah tercatat.':
      (
        id: 'Saran produk dibatasi dan dapat digulir; saran nama pembeli menggunakan nama yang sudah tercatat.',
        en: 'Product suggestions are limited and scrollable; buyer suggestions use existing names.',
      ),
  'Pembatalan formulir dan pengubahan penjualan dengan jumlah lebih dari satu diperbaiki.':
      (
        id: 'Pembatalan formulir dan pengubahan penjualan dengan jumlah lebih dari satu diperbaiki.',
        en: 'Fixed form cancellation and editing sales with quantities greater than one.',
      ),
  'Tanggal riwayat penjualan diselaraskan dengan tampilan arus kas.': (
    id: 'Tanggal riwayat penjualan diselaraskan dengan tampilan arus kas.',
    en: 'Aligned sales history dates with the cash flow display.',
  ),
  'Versi': (id: 'Versi', en: 'Version'),
  'Build': (id: 'Build', en: 'Build'),
  'Memuat aplikasi...': (id: 'Memuat aplikasi...', en: 'Loading app...'),
  'Memuat versi aplikasi...': (
    id: 'Memuat versi aplikasi...',
    en: 'Loading app version...',
  ),
  'Versi aplikasi gagal dimuat.': (
    id: 'Versi aplikasi gagal dimuat.',
    en: 'Failed to load app version.',
  ),
  'Rilis update': (id: 'Rilis update', en: 'Update release date'),
  'Saran & kritik': (id: 'Saran & kritik', en: 'Suggestions & feedback'),
  'Belum diisi': (id: 'Belum diisi', en: 'Not specified'),
  'Aplikasi Pencatat Keuangan Pribadi': (
    id: 'Aplikasi Pencatat Keuangan Pribadi',
    en: 'Personal Finance Tracker',
  ),
  'Aplikasi ini dibuat oleh Bandi Shippuden.': (
    id: 'Aplikasi ini dibuat oleh Bandi Shippuden.',
    en: 'This app was created by Bandi Shippuden.',
  ),
  'Versi 1.0': (id: 'Versi 1.0', en: 'Version 1.0'),
  'Pengaturan keamanan': (id: 'Pengaturan keamanan', en: 'Security settings'),
  'PIN lokal untuk membuka aplikasi': (
    id: 'PIN lokal untuk membuka aplikasi',
    en: 'Local PIN to unlock the app',
  ),
  'Cadangan Google Drive': (
    id: 'Cadangan Google Drive',
    en: 'Google Drive backup',
  ),
  'Backup dan pulihkan catatan keuangan': (
    id: 'Backup dan pulihkan catatan keuangan',
    en: 'Back up and restore your financial records',
  ),
  'Pengaturan bahasa dan tampilan': (
    id: 'Pengaturan bahasa dan tampilan',
    en: 'Language and appearance settings',
  ),
  'Bahasa, font, dan tema': (
    id: 'Bahasa, font, dan tema',
    en: 'Language, font, and theme',
  ),
  'Bahasa dan tampilan': (
    id: 'Bahasa dan tampilan',
    en: 'Language and appearance',
  ),
  'Bahasa': (id: 'Bahasa', en: 'Language'),
  'Ukuran teks': (id: 'Ukuran teks', en: 'Text size'),
  'Jenis huruf': (id: 'Jenis huruf', en: 'Font family'),
  'Tema': (id: 'Tema', en: 'Theme'),
  'Bahasa Indonesia': (id: 'Bahasa Indonesia', en: 'Bahasa Indonesia'),
  'English': (id: 'English', en: 'English'),
  'Kecil': (id: 'Kecil', en: 'Small'),
  'Normal': (id: 'Normal', en: 'Normal'),
  'Besar': (id: 'Besar', en: 'Large'),
  'Sistem': (id: 'Sistem', en: 'System'),
  'Bawaan': (id: 'Bawaan', en: 'Default'),
  'Serif': (id: 'Serif', en: 'Serif'),
  'Monospace': (id: 'Monospace', en: 'Monospace'),
  'Terang': (id: 'Terang', en: 'Light'),
  'Gelap': (id: 'Gelap', en: 'Dark'),
  'Ikuti sistem': (id: 'Ikuti sistem', en: 'Follow system'),
  'Pengaturan tampilan dan bahasa': (
    id: 'Pengaturan tampilan dan bahasa',
    en: 'Display and language settings',
  ),
  'Simpan pengaturan': (id: 'Simpan pengaturan', en: 'Save settings'),
  'Pengaturan berhasil disimpan.': (
    id: 'Pengaturan berhasil disimpan.',
    en: 'Settings saved.',
  ),
  'Pengaturan gagal disimpan: ': (
    id: 'Pengaturan gagal disimpan: ',
    en: 'Failed to save settings: ',
  ),
  'Dashboard Laporan': (id: 'Dashboard Laporan', en: 'Reports dashboard'),
  'Arus Kas Harian': (id: 'Arus Kas Harian', en: 'Daily cash flow'),
  'Rekening': (id: 'Rekening', en: 'Accounts'),
  'Arus Kas': (id: 'Arus Kas', en: 'Cash flow'),
  'Catatan': (id: 'Catatan', en: 'Records'),
  'Dashboard': (id: 'Dashboard', en: 'Dashboard'),
  'Aplikasi terkunci': (id: 'Aplikasi terkunci', en: 'App locked'),
  'Pilih periode': (id: 'Pilih periode', en: 'Select period'),
  'PILIH RENTANG TANGGAL': (
    id: 'PILIH RENTANG TANGGAL',
    en: 'SELECT DATE RANGE',
  ),
  'Rincian Pemasukan': (id: 'Rincian Pemasukan', en: 'Income details'),
  'Rincian Pengeluaran': (id: 'Rincian Pengeluaran', en: 'Expense details'),
  'Detail Rekap': (id: 'Detail Rekap', en: 'Summary details'),
  'Grafik': (id: 'Grafik', en: 'Chart'),
  'Judul/Keterangan': (id: 'Judul/Keterangan', en: 'Title/Description'),
  'Rata-rata per hari': (id: 'Rata-rata per hari', en: 'Daily average'),
  'Selisih': (id: 'Selisih', en: 'Difference'),
  'Rincian Pemasukan per Kategori': (
    id: 'Pemasukan per Kategori',
    en: 'Income by category',
  ),
  'Rincian Pengeluaran per Kategori': (
    id: 'Pengeluaran per Kategori',
    en: 'Expenses by category',
  ),
  'Rincian Pemasukan per Judul/Keterangan': (
    id: 'Pemasukan per Keterangan',
    en: 'Income by description',
  ),
  'Rincian Pengeluaran per Judul/Keterangan': (
    id: 'Pengeluaran per Keterangan',
    en: 'Expenses by description',
  ),
  'Belum ada data.': (id: 'Belum ada data.', en: 'No data yet.'),
  'Pemasukan Bulan Lalu': (id: 'Pemasukan Bulan Lalu', en: 'Last month income'),
  'Hutang & Piutang': (id: 'Hutang & Piutang', en: 'Debts & receivables'),
  'Hutang/Piutang': (id: 'Hutang/Piutang', en: 'Debt/Receivable'),
  'Hutang': (id: 'Hutang', en: 'Debt'),
  'Piutang': (id: 'Piutang', en: 'Receivable'),
  'Belum Lunas': (id: 'Belum Lunas', en: 'Unpaid'),
  'Lunas': (id: 'Lunas', en: 'Paid'),
  'Belum lunas': (id: 'Belum lunas', en: 'Unpaid'),
  'Belum ada transaksi': (id: 'Belum ada transaksi', en: 'No transactions'),
  'Sudah dibayar': (id: 'Sudah dibayar', en: 'Paid'),
  'Progres pelunasan': (id: 'Progres pelunasan', en: 'Repayment progress'),
  'Semua kelompok dan siklus': (
    id: 'Semua kelompok dan siklus',
    en: 'All groups and cycles',
  ),
  'Belum ada tagihan untuk ditampilkan.': (
    id: 'Belum ada tagihan untuk ditampilkan.',
    en: 'No bills to display.',
  ),
  'Termasuk tagihan yang ditandai lunas manual.': (
    id: 'Termasuk tagihan yang ditandai lunas manual.',
    en: 'Includes bills manually marked as paid.',
  ),
  'Pembayaran': (id: 'Pembayaran', en: 'Payment'),
  'Keterangan pembayaran (opsional)': (
    id: 'Keterangan pembayaran (opsional)',
    en: 'Payment description (optional)',
  ),
  'Pembayaran non-cicilan': (
    id: 'Pembayaran non-cicilan',
    en: 'Non-installment payments',
  ),
  'Pembayaran cicilan': (id: 'Pembayaran cicilan', en: 'Installment payments'),
  'Hapus pembayaran': (id: 'Hapus pembayaran', en: 'Delete payment'),
  'Hapus pembayaran?': (id: 'Hapus pembayaran?', en: 'Delete payment?'),
  'Pembayaran akan dihapus dan sisa tagihan akan dihitung ulang.': (
    id: 'Pembayaran akan dihapus dan sisa tagihan akan dihitung ulang.',
    en: 'The payment will be deleted and the remaining balance recalculated.',
  ),
  'Pembayaran hanya dapat dihapus dalam 24 jam sejak dicatat.': (
    id: 'Pembayaran hanya dapat dihapus dalam 24 jam sejak dicatat.',
    en: 'Payments can only be deleted within 24 hours of being recorded.',
  ),
  'Hapus kelompok tagihan': (
    id: 'Hapus kelompok tagihan',
    en: 'Delete debt group',
  ),
  'Hapus kelompok tagihan?': (
    id: 'Hapus kelompok tagihan?',
    en: 'Delete debt group?',
  ),
  'Seluruh transaksi dan riwayat pembayaran pada kelompok ini untuk': (
    id: 'Seluruh transaksi dan riwayat pembayaran pada kelompok ini untuk',
    en: 'All transactions and payment history in this group for',
  ),
  'Sisa tagihan': (id: 'Sisa tagihan', en: 'Remaining balance'),
  'Dipinjamkan': (id: 'Dipinjamkan', en: 'Lent'),
  'Dipinjam': (id: 'Dipinjam', en: 'Borrowed'),
  'Piutang bersih': (id: 'Piutang bersih', en: 'Net receivable'),
  'Hutang bersih': (id: 'Hutang bersih', en: 'Net debt'),
  'Seimbang': (id: 'Seimbang', en: 'Balanced'),
  'Terima': (id: 'Terima', en: 'Receive'),
  'Memberi': (id: 'Memberi', en: 'Give'),
  'Memberikan': (id: 'Memberikan', en: 'Give money'),
  'Terima uang': (id: 'Terima uang', en: 'Receive money'),
  'Memberi uang': (id: 'Memberi uang', en: 'Give money'),
  'Bayar Hutang non-cicilan': (
    id: 'Bayar Hutang non-cicilan',
    en: 'Pay non-installment debt',
  ),
  'Bayar Piutang non-cicilan': (
    id: 'Bayar Piutang non-cicilan',
    en: 'Receive payment for non-installment receivable',
  ),
  'Tambah Hutang': (id: 'Tambah Hutang', en: 'Add debt'),
  'Tambah Piutang': (id: 'Tambah Piutang', en: 'Add receivable'),
  'Keterangan hutang baru': (
    id: 'Keterangan hutang baru',
    en: 'New debt description',
  ),
  'Keterangan piutang baru': (
    id: 'Keterangan piutang baru',
    en: 'New receivable description',
  ),
  'Pembayaran dialokasikan ke Hutang non-cicilan yang paling lama.': (
    id: 'Pembayaran dialokasikan ke Hutang non-cicilan yang paling lama.',
    en: 'Payment is applied to the oldest non-installment debt.',
  ),
  'Pembayaran dialokasikan ke Piutang non-cicilan yang paling lama.': (
    id: 'Pembayaran dialokasikan ke Piutang non-cicilan yang paling lama.',
    en: 'Payment is applied to the oldest non-installment receivable.',
  ),
  'Hutang baru akan ditambahkan. Cicilan terjadwal tidak berubah.': (
    id: 'Hutang baru akan ditambahkan. Cicilan terjadwal tidak berubah.',
    en: 'A new debt will be added. Scheduled installments are unchanged.',
  ),
  'Piutang baru akan ditambahkan. Cicilan terjadwal tidak berubah.': (
    id: 'Piutang baru akan ditambahkan. Cicilan terjadwal tidak berubah.',
    en: 'A new receivable will be added. Scheduled installments are unchanged.',
  ),
  'Pembayaran tidak dapat melebihi sisa Hutang non-cicilan.': (
    id: 'Pembayaran tidak dapat melebihi sisa Hutang non-cicilan.',
    en: 'Payment cannot exceed the remaining non-installment debt.',
  ),
  'Pembayaran tidak dapat melebihi sisa Piutang non-cicilan.': (
    id: 'Pembayaran tidak dapat melebihi sisa Piutang non-cicilan.',
    en: 'Payment cannot exceed the remaining non-installment receivable.',
  ),
  'Pembayaran melebihi sisa Hutang non-cicilan.': (
    id: 'Pembayaran melebihi sisa Hutang non-cicilan.',
    en: 'Payment exceeds the remaining non-installment debt.',
  ),
  'Pembayaran melebihi sisa Piutang non-cicilan.': (
    id: 'Pembayaran melebihi sisa Piutang non-cicilan.',
    en: 'Payment exceeds the remaining non-installment receivable.',
  ),
  'Tidak ada Hutang non-cicilan yang belum lunas.': (
    id: 'Tidak ada Hutang non-cicilan yang belum lunas.',
    en: 'There is no unpaid non-installment debt.',
  ),
  'Tidak ada Piutang non-cicilan yang belum lunas.': (
    id: 'Tidak ada Piutang non-cicilan yang belum lunas.',
    en: 'There is no unpaid non-installment receivable.',
  ),
  'Isi keterangan untuk hutang baru.': (
    id: 'Isi keterangan untuk hutang baru.',
    en: 'Enter a description for the new debt.',
  ),
  'Isi keterangan untuk piutang baru.': (
    id: 'Isi keterangan untuk piutang baru.',
    en: 'Enter a description for the new receivable.',
  ),
  'Keterangan pinjaman baru': (
    id: 'Keterangan pinjaman baru',
    en: 'New loan description',
  ),
  'Isi keterangan untuk pinjaman baru.': (
    id: 'Isi keterangan untuk pinjaman baru.',
    en: 'Enter a description for the new loan.',
  ),
  'Pembayaran otomatis dialokasikan ke transaksi belum lunas yang paling lama.':
      (
        id: 'Pembayaran otomatis dialokasikan ke transaksi belum lunas yang paling lama.',
        en: 'Payments are automatically applied to the oldest unpaid transactions.',
      ),
  'Kelebihan dicatat sebagai pinjaman baru.': (
    id: 'Kelebihan dicatat sebagai pinjaman baru.',
    en: 'Any excess is recorded as a new loan.',
  ),
  'Lunas manual mengurangi selisih tanpa mencatat arus uang.': (
    id: 'Lunas manual mengurangi selisih tanpa mencatat arus uang.',
    en: 'Manual settlement reduces the balance without recording a cash flow.',
  ),
  'Tanggal transaksi tidak valid. Perbaiki transaksi sebelum melanjutkan.': (
    id: 'Tanggal transaksi tidak valid. Perbaiki transaksi sebelum melanjutkan.',
    en: 'The transaction date is invalid. Correct it before continuing.',
  ),
  'Arus uang gagal disimpan. Coba lagi.': (
    id: 'Arus uang gagal disimpan. Coba lagi.',
    en: 'Failed to save the cash flow. Try again.',
  ),
  'Arus uang tersimpan, tetapi data gagal diperbarui.': (
    id: 'Arus uang tersimpan, tetapi data gagal diperbarui.',
    en: 'The cash flow was saved, but the data could not be refreshed.',
  ),
  'Ubah cicilan': (id: 'Ubah cicilan', en: 'Edit installment'),
  'Hapus cicilan': (id: 'Hapus cicilan', en: 'Delete installment'),
  'Hapus cicilan?': (id: 'Hapus cicilan?', en: 'Delete installment?'),
  'Cicilan ini akan dihapus dan sisa tagihan dihitung ulang.': (
    id: 'Cicilan ini akan dihapus dan sisa tagihan dihitung ulang.',
    en: 'This installment will be deleted and the remaining balance recalculated.',
  ),
  'Nominal atau tanggal cicilan tidak valid.': (
    id: 'Nominal atau tanggal cicilan tidak valid.',
    en: 'Invalid installment amount or date.',
  ),
  'Cicilan tidak ditemukan.': (
    id: 'Cicilan tidak ditemukan.',
    en: 'Installment not found.',
  ),
  'Cicilan gagal diubah atau dihapus. Coba lagi.': (
    id: 'Cicilan gagal diubah atau dihapus. Coba lagi.',
    en: 'Failed to edit or delete the installment. Try again.',
  ),
  'Cicilan gagal diperbarui. Coba lagi.': (
    id: 'Cicilan gagal diperbarui. Coba lagi.',
    en: 'Failed to update the installment. Try again.',
  ),
  'Jadwal cicilan tidak ditemukan.': (
    id: 'Jadwal cicilan tidak ditemukan.',
    en: 'Installment schedule not found.',
  ),
  'Nominal jadwal cicilan melebihi sisa tagihan.': (
    id: 'Nominal jadwal cicilan melebihi sisa tagihan.',
    en: 'Scheduled installment exceeds the remaining balance.',
  ),
  'Jadwal cicilan tidak valid.': (
    id: 'Jadwal cicilan tidak valid.',
    en: 'Invalid installment schedule.',
  ),
  'Total jadwal cicilan harus sama dengan tagihan.': (
    id: 'Total jadwal cicilan harus sama dengan tagihan.',
    en: 'Installment schedule total must match the debt.',
  ),
  'Perubahan cicilan tersimpan, tetapi data gagal diperbarui.': (
    id: 'Perubahan cicilan tersimpan, tetapi data gagal diperbarui.',
    en: 'The installment change was saved, but the data could not be refreshed.',
  ),
  'Ubah nama orang': (id: 'Ubah nama orang', en: 'Change person name'),
  'Nama orang tidak boleh kosong.': (
    id: 'Nama orang tidak boleh kosong.',
    en: 'Person name cannot be empty.',
  ),
  'Nama orang sudah digunakan.': (
    id: 'Nama orang sudah digunakan.',
    en: 'Person name is already in use.',
  ),
  'Catatan orang ini tidak ditemukan.': (
    id: 'Catatan orang ini tidak ditemukan.',
    en: 'This person’s records were not found.',
  ),
  'Nama orang gagal diubah. Coba lagi.': (
    id: 'Nama orang gagal diubah. Coba lagi.',
    en: 'Failed to change the person’s name. Try again.',
  ),
  'Nama berhasil diubah, tetapi data gagal diperbarui.': (
    id: 'Nama berhasil diubah, tetapi data gagal diperbarui.',
    en: 'The name was changed, but the data could not be refreshed.',
  ),
  'Nama akan diubah pada semua hutang dan piutang orang ini.': (
    id: 'Nama akan diubah pada semua hutang dan piutang orang ini.',
    en: 'The name will be changed on all debts and receivables for this person.',
  ),
  'Hapus semua hutang dan piutang': (
    id: 'Hapus semua hutang dan piutang',
    en: 'Delete all debts and receivables',
  ),
  'Hapus semua hutang dan piutang?': (
    id: 'Hapus semua hutang dan piutang?',
    en: 'Delete all debts and receivables?',
  ),
  'Seluruh hutang, piutang, dan riwayat cicilan untuk': (
    id: 'Seluruh hutang, piutang, dan riwayat cicilan untuk',
    en: 'All debts, receivables, and payment history for',
  ),
  'akan dihapus permanen.': (
    id: 'akan dihapus permanen.',
    en: 'will be permanently deleted.',
  ),
  'Catatan orang gagal dihapus. Coba lagi.': (
    id: 'Catatan orang gagal dihapus. Coba lagi.',
    en: 'Failed to delete this person’s records. Try again.',
  ),
  'Catatan dihapus, tetapi data gagal diperbarui.': (
    id: 'Catatan dihapus, tetapi data gagal diperbarui.',
    en: 'The records were deleted, but the data could not be refreshed.',
  ),
  'Ketuk rincian untuk mengubah': (
    id: 'Ketuk rincian untuk mengubah',
    en: 'Tap details to edit',
  ),
  'Catatan hutang/piutang tidak ditemukan.': (
    id: 'Catatan hutang/piutang tidak ditemukan.',
    en: 'Debt or receivable not found.',
  ),
  'Hapus transaksi': (id: 'Hapus transaksi', en: 'Delete transaction'),
  'Hapus transaksi?': (id: 'Hapus transaksi?', en: 'Delete transaction?'),
  'Detail Transaksi': (id: 'Detail Transaksi', en: 'Transaction Details'),
  'Judul': (id: 'Judul', en: 'Title'),
  'Kategori': (id: 'Kategori', en: 'Category'),
  'Tidak diketahui': (id: 'Tidak diketahui', en: 'Unknown'),
  'Transaksi ini akan dihapus permanen.': (
    id: 'Transaksi ini akan dihapus permanen.',
    en: 'This transaction will be permanently deleted.',
  ),
  'Transaksi dihapus, tetapi data gagal diperbarui.': (
    id: 'Transaksi dihapus, tetapi data gagal diperbarui.',
    en: 'The transaction was deleted, but the data could not be refreshed.',
  ),
  'Untuk mengelola hutang atau piutang, buka tab Hutang.': (
    id: 'Untuk mengelola hutang atau piutang, buka tab Hutang.',
    en: 'To manage debts or receivables, open the Debt tab.',
  ),
  'Hapus': (id: 'Hapus', en: 'Delete'),
  'Transaksi tidak ditemukan.': (
    id: 'Transaksi tidak ditemukan.',
    en: 'Transaction not found.',
  ),
  'Transaksi gagal dihapus. Coba lagi.': (
    id: 'Transaksi gagal dihapus. Coba lagi.',
    en: 'Failed to delete the transaction. Try again.',
  ),
  'Transaksi dan seluruh riwayat pembayarannya akan dihapus permanen. '
      'Data yang dihapus tidak lagi masuk ke laporan.': (
    id:
        'Transaksi dan seluruh riwayat pembayarannya akan dihapus permanen. '
        'Data yang dihapus tidak lagi masuk ke laporan.',
    en:
        'The transaction and all its payment history will be permanently deleted. '
        'Deleted data will no longer appear in reports.',
  ),
  'Total': (id: 'Total', en: 'Total'),
  'Jumlah transaksi': (id: 'Jumlah transaksi', en: 'Number of transactions'),
  'Tanggal tidak valid': (id: 'Tanggal tidak valid', en: 'Invalid date'),
  'Masuk': (id: 'Masuk', en: 'Income'),
  'Keluar': (id: 'Keluar', en: 'Expense'),
  'Saldo bersih': (id: 'Saldo bersih', en: 'Net balance'),
  'Per Keterangan': (id: 'Per Keterangan', en: 'By description'),
  'Per Kategori': (id: 'Per Kategori', en: 'By category'),
  'Sisa saldo': (id: 'Sisa saldo', en: 'Remaining balance'),
  'Sisa Saldo Kas': (id: 'Sisa Saldo Kas', en: 'Remaining cash balance'),
  'Sisa saldo periode': (id: 'Sisa saldo periode', en: 'Period balance'),
  'Hutang Belum Lunas': (id: 'Hutang Belum Lunas', en: 'Unpaid debts'),
  'Piutang Belum Lunas': (id: 'Piutang Belum Lunas', en: 'Unpaid receivables'),
  'PILIH TAHUN LAPORAN': (id: 'PILIH TAHUN LAPORAN', en: 'SELECT REPORT YEAR'),
  'Pilih rentang tanggal': (
    id: 'Pilih rentang tanggal',
    en: 'Select date range',
  ),
  'Semua Transaksi': (id: 'Semua Transaksi', en: 'All Transactions'),
  'Tidak ada transaksi pada periode ini.': (
    id: 'Tidak ada transaksi pada periode ini.',
    en: 'There are no transactions in this period.',
  ),
  'Tambah rekening': (id: 'Tambah rekening', en: 'Add account'),
  'Batal': (id: 'Batal', en: 'Cancel'),
  'Simpan': (id: 'Simpan', en: 'Save'),
  'Simpan saldo awal': (id: 'Simpan saldo awal', en: 'Save opening balance'),
  'Nama rekening': (id: 'Nama rekening', en: 'Account name'),
  'Contoh: Tunai, Bank, E-wallet': (
    id: 'Contoh: Tunai, Bank, E-wallet',
    en: 'Example: Cash, Bank, E-wallet',
  ),
  'Saldo awal (Rp)': (id: 'Saldo awal (Rp)', en: 'Opening balance (Rp)'),
  'Opsional, isi 0 jika belum ada saldo': (
    id: 'Opsional, isi 0 jika belum ada saldo',
    en: 'Optional, enter 0 if there is no balance yet',
  ),
  'Dari rekening': (id: 'Dari rekening', en: 'From account'),
  'Ke rekening': (id: 'Ke rekening', en: 'To account'),
  'Nominal (Rp)': (id: 'Nominal (Rp)', en: 'Amount (Rp)'),
  'Keterangan': (id: 'Keterangan', en: 'Description'),
  'Masuk ke rekening': (id: 'Masuk ke rekening', en: 'Deposit to account'),
  'Diambil dari rekening': (
    id: 'Diambil dari rekening',
    en: 'Withdraw from account',
  ),
  'PIN 6 angka': (id: 'PIN 6 angka', en: '6-digit PIN'),
  'Nama rekening sudah digunakan.': (
    id: 'Nama rekening sudah digunakan.',
    en: 'Account name is already in use.',
  ),
  'Masukkan saldo awal yang valid.': (
    id: 'Masukkan saldo awal yang valid.',
    en: 'Enter a valid opening balance.',
  ),
  'Masukkan nominal yang valid.': (
    id: 'Masukkan nominal yang valid.',
    en: 'Enter a valid amount.',
  ),
  'Masukkan nominal cicilan yang valid.': (
    id: 'Masukkan nominal cicilan yang valid.',
    en: 'Enter a valid installment amount.',
  ),
  'Nominal cicilan melebihi sisa tagihan.': (
    id: 'Nominal cicilan melebihi sisa tagihan.',
    en: 'Installment exceeds the remaining bill.',
  ),
  'Nominal cicilan tidak valid.': (
    id: 'Nominal cicilan tidak valid.',
    en: 'Invalid installment amount.',
  ),
  'Pemindahan saldo gagal disimpan. Coba lagi.': (
    id: 'Pemindahan saldo gagal disimpan. Coba lagi.',
    en: 'Failed to save balance transfer. Try again.',
  ),
  'Tanpa keterangan': (id: 'Tanpa keterangan', en: 'No description'),
  'Tanpa kategori': (id: 'Tanpa kategori', en: 'No category'),
  'Kas': (id: 'Kas', en: 'Cash'),
  'Pindah saldo': (id: 'Pindah saldo', en: 'Balance transfer'),
  'Gagal memuat data.': (id: 'Gagal memuat data.', en: 'Failed to load data.'),
  'Data berhasil disimpan.': (id: 'Data berhasil disimpan.', en: 'Data saved.'),
  'Tambahkan minimal dua rekening.': (
    id: 'Tambahkan minimal dua rekening.',
    en: 'Add at least two accounts.',
  ),
  'Pindahkan Saldo': (id: 'Pindahkan Saldo', en: 'Transfer balance'),
  'Belum ada rekening. Tambahkan rekening.': (
    id: 'Belum ada rekening. Tambahkan rekening.',
    en: 'No accounts yet. Add an account.',
  ),
  'Pemasukan': (id: 'Pemasukan', en: 'Income'),
  'Pengeluaran': (id: 'Pengeluaran', en: 'Expense'),
  'Hutang (Kita Pinjam)': (
    id: 'Hutang (Kita Pinjam)',
    en: 'Debt (we borrowed)',
  ),
  'Piutang (Orang Pinjam)': (
    id: 'Piutang (Orang Pinjam)',
    en: 'Receivable (lent to others)',
  ),
  'Bayar cicilan': (id: 'Bayar cicilan', en: 'Pay installment'),
  'Nominal cicilan (Rp)': (
    id: 'Nominal cicilan (Rp)',
    en: 'Installment amount (Rp)',
  ),
  'Nominal per bulan (Rp)': (
    id: 'Nominal per bulan (Rp)',
    en: 'Monthly amount (Rp)',
  ),
  'Nominal per bulan sebelum DP (Rp)': (
    id: 'Nominal per bulan sebelum DP (Rp)',
    en: 'Monthly amount before down payment (Rp)',
  ),
  'Uang muka (opsional)': (
    id: 'Uang muka (opsional)',
    en: 'Down payment (optional)',
  ),
  'Pengaruhi saldo rekening / arus kas': (
    id: 'Pengaruhi saldo rekening / arus kas',
    en: 'Affect account balance / cash flow',
  ),
  'Pilih rekening yang valid.': (
    id: 'Pilih rekening yang valid.',
    en: 'Select a valid account.',
  ),
  'Rekening transaksi tidak valid.': (
    id: 'Rekening transaksi tidak valid.',
    en: 'The transaction account is invalid.',
  ),
  'Pencatatan uang muka memerlukan jadwal cicilan.': (
    id: 'Pencatatan uang muka memerlukan jadwal cicilan.',
    en: 'Recording a down payment requires an installment schedule.',
  ),
  'Uang muka dicatat sebagai pembayaran saat menyimpan.': (
    id: 'Uang muka dicatat sebagai pembayaran saat menyimpan.',
    en: 'The down payment is recorded as a payment when saved.',
  ),
  'Periksa riwayat pembayaran untuk status uang muka.': (
    id: 'Periksa riwayat pembayaran untuk status uang muka.',
    en: 'Check the payment history for the down payment status.',
  ),
  'Catatan gagal disimpan. Coba lagi.': (
    id: 'Catatan gagal disimpan. Coba lagi.',
    en: 'Could not save the record. Please try again.',
  ),
  'Catatan tersimpan, tetapi data gagal diperbarui.': (
    id: 'Catatan tersimpan, tetapi data gagal diperbarui.',
    en: 'The record was saved, but the data could not be refreshed.',
  ),
  'Ubah atau hapus arus kas ini melalui tagihan atau pembayarannya.': (
    id: 'Ubah atau hapus arus kas ini melalui tagihan atau pembayarannya.',
    en: 'Edit or delete this cash flow through its debt or payment.',
  ),
  'Uang muka mengurangi tiap cicilan; catat pembayarannya secara manual.': (
    id: 'Uang muka mengurangi tiap cicilan; catat pembayarannya secara manual.',
    en: 'The down payment reduces each installment; record it manually as a payment.',
  ),
  'Bunga cicilan': (id: 'Bunga cicilan', en: 'Installment interest'),
  'Total tagihan': (id: 'Total tagihan', en: 'Total due'),
  'Sisa pokok setelah jadwal': (
    id: 'Sisa pokok setelah jadwal',
    en: 'Remaining principal after schedule',
  ),
  'Keterangan cicilan (opsional)': (
    id: 'Keterangan cicilan (opsional)',
    en: 'Installment note (optional)',
  ),
  'Gunakan sistem cicilan': (
    id: 'Gunakan sistem cicilan',
    en: 'Use an installment plan',
  ),
  'Atur cicilan dengan': (id: 'Atur cicilan dengan', en: 'Set installments by'),
  'Otomatis': (id: 'Otomatis', en: 'Automatic'),
  'Tentukan sendiri': (id: 'Tentukan sendiri', en: 'Set manually'),
  'Jumlah bulan': (id: 'Jumlah bulan', en: 'Number of months'),
  'Nominal per bulan': (id: 'Nominal per bulan', en: 'Monthly amount'),
  'Total nominal (otomatis)': (
    id: 'Total nominal (otomatis)',
    en: 'Total amount (automatic)',
  ),
  'Cicilan pertama': (id: 'Cicilan pertama', en: 'First installment'),
  'Jadwal': (id: 'Jadwal', en: 'Schedule'),
  'Riwayat': (id: 'Riwayat', en: 'History'),
  'Jadwal cicilan bulanan': (
    id: 'Jadwal cicilan bulanan',
    en: 'Monthly installment schedule',
  ),
  'Pratinjau jadwal cicilan': (
    id: 'Pratinjau jadwal cicilan',
    en: 'Installment schedule preview',
  ),
  'Tampilkan nomor urut di riwayat': (
    id: 'Tampilkan nomor urut di riwayat',
    en: 'Show sequence numbers in history',
  ),
  'Isi jadwal cicilan yang valid (maksimal 600 bulan).': (
    id: 'Isi jadwal cicilan yang valid (maksimal 600 bulan).',
    en: 'Enter a valid installment schedule (maximum 600 months).',
  ),
  'Simpan Cicilan': (id: 'Simpan Cicilan', en: 'Save installment'),
  'Jenis transaksi': (id: 'Jenis transaksi', en: 'Transaction type'),
  'Aturan notifikasi': (id: 'Aturan notifikasi', en: 'Notification rules'),
  'Atur package dan kata kunci transaksi': (
    id: 'Atur package dan kata kunci transaksi',
    en: 'Set app package and transaction keywords',
  ),
  'Tambah aturan': (id: 'Tambah aturan', en: 'Add rule'),
  'Tambah aturan notifikasi': (
    id: 'Tambah aturan notifikasi',
    en: 'Add notification rule',
  ),
  'Ubah aturan': (id: 'Ubah aturan', en: 'Edit rule'),
  'Ubah aturan notifikasi': (
    id: 'Ubah aturan notifikasi',
    en: 'Edit notification rule',
  ),
  'Hapus aturan': (id: 'Hapus aturan', en: 'Delete rule'),
  'Hapus aturan notifikasi?': (
    id: 'Hapus aturan notifikasi?',
    en: 'Delete notification rule?',
  ),
  'Transaksi yang sudah dicatat tidak akan dihapus.': (
    id: 'Transaksi yang sudah dicatat tidak akan dihapus.',
    en: 'Previously recorded transactions will not be deleted.',
  ),
  'Belum ada aturan notifikasi.': (
    id: 'Belum ada aturan notifikasi.',
    en: 'No notification rules yet.',
  ),
  'Package aplikasi': (id: 'Package aplikasi', en: 'App package'),
  'Pilih aplikasi terpasang': (
    id: 'Pilih aplikasi terpasang',
    en: 'Choose an installed app',
  ),
  'Pilih aplikasi': (id: 'Pilih aplikasi', en: 'Choose an app'),
  'Cari nama atau package': (
    id: 'Cari nama atau package',
    en: 'Search name or package',
  ),
  'Kemungkinan aplikasi keuangan': (
    id: 'Kemungkinan aplikasi keuangan',
    en: 'Possible finance apps',
  ),
  'Aplikasi lainnya': (id: 'Aplikasi lainnya', en: 'Other apps'),
  'Aplikasi tidak ditemukan.': (
    id: 'Aplikasi tidak ditemukan.',
    en: 'No apps found.',
  ),
  'Data aplikasi tidak valid.': (
    id: 'Data aplikasi tidak valid.',
    en: 'Invalid app data.',
  ),
  'Daftar aplikasi gagal dimuat.': (
    id: 'Daftar aplikasi gagal dimuat.',
    en: 'Unable to load apps.',
  ),
  'Daftar aplikasi tidak dapat diakses.': (
    id: 'Daftar aplikasi tidak dapat diakses.',
    en: 'Unable to access apps.',
  ),
  'Kata kunci notifikasi': (
    id: 'Kata kunci notifikasi',
    en: 'Notification keyword',
  ),
  'Contoh: masuk ke rekening': (
    id: 'Contoh: masuk ke rekening',
    en: 'Example: credited to your account',
  ),
  'Masukkan nama package yang valid.': (
    id: 'Masukkan nama package yang valid.',
    en: 'Enter a valid package name.',
  ),
  'Masukkan kata kunci.': (id: 'Masukkan kata kunci.', en: 'Enter a keyword.'),
  'Pilih jenis transaksi.': (
    id: 'Pilih jenis transaksi.',
    en: 'Choose a transaction type.',
  ),
  'Data aturan notifikasi tidak valid.': (
    id: 'Data aturan notifikasi tidak valid.',
    en: 'Invalid notification rule data.',
  ),
  'Aturan notifikasi gagal diproses.': (
    id: 'Aturan notifikasi gagal diproses.',
    en: 'Unable to process notification rules.',
  ),
  'Aturan notifikasi tidak dapat disimpan atau dibaca.': (
    id: 'Aturan notifikasi tidak dapat disimpan atau dibaca.',
    en: 'Notification rules could not be saved or read.',
  ),
  'Aturan untuk package dan kata kunci ini sudah ada.': (
    id: 'Aturan untuk package dan kata kunci ini sudah ada.',
    en: 'A rule for this package and keyword already exists.',
  ),
  'Pilih aplikasi atau masukkan package, lalu gunakan kata kunci yang selalu muncul. '
      'Nominal harus tercantum sebagai Rp atau IDR. Jangan masukkan '
      'nomor rekening, nama, OTP, atau informasi pribadi ke kata kunci.': (
    id:
        'Pilih aplikasi atau masukkan package, lalu gunakan kata kunci yang selalu muncul. '
        'Nominal harus tercantum sebagai Rp atau IDR. Jangan masukkan '
        'nomor rekening, nama, OTP, atau informasi pribadi ke kata kunci.',
    en:
        'Choose an app or enter its package, then use a keyword that always appears. '
        'The amount must be shown as Rp or IDR. Do not enter account numbers, '
        'names, OTPs, or personal information as keywords.',
  ),
  'Aturan diterapkan pada notifikasi baru. Jika aturan cocok dengan '
      'jenis yang berbeda atau nominal tidak jelas, transaksi tidak dicatat.': (
    id:
        'Aturan diterapkan pada notifikasi baru. Jika aturan cocok dengan '
        'jenis yang berbeda atau nominal tidak jelas, transaksi tidak dicatat.',
    en:
        'Rules apply to new notifications. If matching rules have conflicting '
        'types or the amount is unclear, the transaction is not recorded.',
  ),
  'Keterangan / Nama Orang': (
    id: 'Keterangan / Nama Orang',
    en: 'Description / Person',
  ),
  'Kategori (opsional)': (id: 'Kategori (opsional)', en: 'Category (optional)'),
  'Pilih ikon kategori': (
    id: 'Pilih ikon kategori',
    en: 'Choose category icon',
  ),
  'Ubah ikon kategori': (id: 'Ubah ikon kategori', en: 'Change category icon'),
  'Nama kategori lainnya': (
    id: 'Nama kategori lainnya',
    en: 'Other category name',
  ),
  'Simpan Catatan': (id: 'Simpan Catatan', en: 'Save record'),
  'Simpan Perubahan': (id: 'Simpan Perubahan', en: 'Save changes'),
  'Transaksi per Keterangan': (
    id: 'Transaksi per Keterangan',
    en: 'Transactions by description',
  ),
  'Persentase dari total nominal transaksi kas': (
    id: 'Persentase dari total nominal transaksi kas',
    en: 'Share of total cash transaction amount',
  ),
  'Belum ada transaksi pemasukan atau pengeluaran bulan ini.': (
    id: 'Belum ada transaksi pemasukan atau pengeluaran bulan ini.',
    en: 'No income or expense transactions this month.',
  ),
  'Transaksi Bulan Ini': (
    id: 'Transaksi Bulan Ini',
    en: 'Transactions This Month',
  ),
  'Diurutkan dari persentase terbesar.': (
    id: 'Diurutkan dari persentase terbesar.',
    en: 'Sorted by highest percentage.',
  ),
  'Belum ada transaksi pemasukan atau pengeluaran.': (
    id: 'Belum ada transaksi pemasukan atau pengeluaran.',
    en: 'No income or expense transactions.',
  ),
  'Bulan': (id: 'Bulan', en: 'Month'),
  'Realtime': (id: 'Realtime', en: 'Realtime'),
  'Tahunan': (id: 'Tahunan', en: 'Yearly'),
  'Custom': (id: 'Custom', en: 'Custom'),
  'Filter tanggal': (id: 'Filter tanggal', en: 'Filter dates'),
  'Hapus filter tanggal': (id: 'Hapus filter tanggal', en: 'Clear date filter'),
  'Tidak ada transaksi pada rentang tanggal yang dipilih.': (
    id: 'Tidak ada transaksi pada rentang tanggal yang dipilih.',
    en: 'No transactions in the selected date range.',
  ),
  'Saldo Bersih Periode': (
    id: 'Saldo Bersih Periode',
    en: 'Net balance for period',
  ),
  'Pemasukan & Pengeluaran': (
    id: 'Pemasukan & Pengeluaran',
    en: 'Income & expenses',
  ),
  'Posisi Hutang & Piutang': (
    id: 'Posisi Hutang & Piutang',
    en: 'Debt & receivables status',
  ),
  'Pengeluaran Terbesar': (id: 'Pengeluaran Terbesar', en: 'Largest expenses'),
  'Belum ada pengeluaran pada bulan ini.': (
    id: 'Belum ada pengeluaran pada bulan ini.',
    en: 'No expenses this month.',
  ),
  'Berdasarkan Keterangan': (
    id: 'Berdasarkan Keterangan',
    en: 'By description',
  ),
  'Berdasarkan Kategori': (id: 'Berdasarkan Kategori', en: 'By category'),
  'Riwayat cicilan': (id: 'Riwayat cicilan', en: 'Installment history'),
  'Dengan sistem cicilan': (
    id: 'Dengan sistem cicilan',
    en: 'With installment schedule',
  ),
  'Tanpa sistem cicilan': (
    id: 'Tanpa sistem cicilan',
    en: 'Without installment schedule',
  ),
  'Belum ada pembayaran.': (
    id: 'Belum ada pembayaran.',
    en: 'No payments yet.',
  ),
  'Cicil': (id: 'Cicil', en: 'Pay installment'),
  'Belum ada catatan. Tekan + untuk menambah.': (
    id: 'Belum ada catatan. Tekan + untuk menambah.',
    en: 'No records yet. Tap + to add one.',
  ),
  'Ubah transaksi': (id: 'Ubah transaksi', en: 'Edit transaction'),
  'Transaksi ini tidak dapat diubah.': (
    id: 'Transaksi ini tidak dapat diubah.',
    en: 'This transaction cannot be edited.',
  ),
  'Hutang/piutang yang sudah dibayar tidak dapat diubah.': (
    id: 'Hutang/piutang yang sudah dibayar tidak dapat diubah.',
    en: 'Paid debts and receivables cannot be edited.',
  ),
  'Hutang/piutang lebih dari 24 jam tidak dapat diubah menjadi transaksi kas.':
      (
        id: 'Hutang/piutang lebih dari 24 jam tidak dapat diubah menjadi transaksi kas.',
        en: 'Debts and receivables older than 24 hours cannot be changed into cash transactions.',
      ),
  'Nominal tidak boleh kurang dari total cicilan yang sudah dibayar.': (
    id: 'Nominal tidak boleh kurang dari total cicilan yang sudah dibayar.',
    en: 'The amount cannot be less than the total installments paid.',
  ),
  'Ubah saldo awal': (id: 'Ubah saldo awal', en: 'Edit opening balance'),
  'Ubah nama rekening': (id: 'Ubah nama rekening', en: 'Rename account'),
  'Hapus rekening': (id: 'Hapus rekening', en: 'Delete account'),
  'Menu pengguna': (id: 'Menu pengguna', en: 'User menu'),
  'PIN aplikasi aktif': (id: 'PIN aplikasi aktif', en: 'App PIN is enabled'),
  'PIN aplikasi nonaktif': (
    id: 'PIN aplikasi nonaktif',
    en: 'App PIN is disabled',
  ),
  'PIN 6 angka disimpan secara aman di perangkat.': (
    id: 'PIN 6 angka disimpan secara aman di perangkat.',
    en: 'Your 6-digit PIN is stored securely on this device.',
  ),
  'Ubah PIN': (id: 'Ubah PIN', en: 'Change PIN'),
  'Atur PIN': (id: 'Atur PIN', en: 'Set PIN'),
  'Atur PIN aplikasi': (id: 'Atur PIN aplikasi', en: 'Set app PIN'),
  'Hapus PIN?': (id: 'Hapus PIN?', en: 'Remove PIN?'),
  'Hapus PIN': (id: 'Hapus PIN', en: 'Remove PIN'),
  'Simpan PIN': (id: 'Simpan PIN', en: 'Save PIN'),
  'PIN baru': (id: 'PIN baru', en: 'New PIN'),
  'Ulangi PIN baru': (id: 'Ulangi PIN baru', en: 'Confirm new PIN'),
  'PIN harus terdiri dari 6 angka.': (
    id: 'PIN harus terdiri dari 6 angka.',
    en: 'PIN must contain 6 digits.',
  ),
  'Konfirmasi PIN tidak sama.': (
    id: 'Konfirmasi PIN tidak sama.',
    en: 'PIN confirmation does not match.',
  ),
  'Pengaturan keamanan gagal dimuat:': (
    id: 'Pengaturan keamanan gagal dimuat:',
    en: 'Failed to load security settings:',
  ),
  'PIN aplikasi berhasil disimpan.': (
    id: 'PIN aplikasi berhasil disimpan.',
    en: 'App PIN saved.',
  ),
  'PIN aplikasi telah dihapus.': (
    id: 'PIN aplikasi telah dihapus.',
    en: 'App PIN removed.',
  ),
  'Kunci otomatis': (id: 'Kunci otomatis', en: 'Automatic lock'),
  'Aplikasi terkunci setiap kali kembali setelah berpindah ke aplikasi lain.': (
    id: 'Aplikasi terkunci setiap kali kembali setelah berpindah ke aplikasi lain.',
    en: 'The app locks when you return after switching to another app.',
  ),
  'Login Google gagal:': (
    id: 'Login Google gagal:',
    en: 'Google sign-in failed:',
  ),
  'Aplikasi tidak lagi terkunci setelah PIN dihapus.': (
    id: 'Aplikasi tidak lagi terkunci setelah PIN dihapus.',
    en: 'The app will no longer be locked after the PIN is removed.',
  ),
  'Pulihkan backup?': (id: 'Pulihkan backup?', en: 'Restore backup?'),
  'Catatan akan diganti dengan isi backup. Foto profil juga akan diganti jika tersedia di backup.':
      (
        id: 'Catatan akan diganti dengan isi backup. Foto profil juga akan diganti jika tersedia di backup.',
        en: 'Records will be replaced with the backup. The profile photo will also be replaced if included in the backup.',
      ),
  'Pulihkan': (id: 'Pulihkan', en: 'Restore'),
  'Hubungkan akun Google': (
    id: 'Hubungkan akun Google',
    en: 'Connect Google account',
  ),
  'Backup sekarang': (id: 'Backup sekarang', en: 'Back up now'),
  'Cadangan otomatis': (id: 'Cadangan otomatis', en: 'Auto-backup'),
  'Belum ada cadangan otomatis.': (
    id: 'Belum ada cadangan otomatis.',
    en: 'No automatic backup yet.',
  ),
  'Cadangan otomatis terakhir': (
    id: 'Cadangan otomatis terakhir',
    en: 'Last automatic backup',
  ),
  'Pengaturan cadangan otomatis gagal dimuat.': (
    id: 'Pengaturan cadangan otomatis gagal dimuat.',
    en: 'Could not load auto-backup settings.',
  ),
  'Pengaturan cadangan otomatis gagal disimpan.': (
    id: 'Pengaturan cadangan otomatis gagal disimpan.',
    en: 'Could not save auto-backup settings.',
  ),
  'Keluar dari akun Google': (
    id: 'Keluar dari akun Google',
    en: 'Sign out of Google',
  ),
  'Cadangan Google Drive tersedia melalui Android.': (
    id: 'Cadangan Google Drive tersedia melalui Android.',
    en: 'Google Drive backup is available in the Android app.',
  ),
  'Belum ada backup di akun Drive ini.': (
    id: 'Belum ada backup di akun Drive ini.',
    en: 'There is no backup in this Drive account yet.',
  ),
  'Backup disimpan tersembunyi khusus aplikasi. Pulihkan akan mengganti semua catatan lokal.':
      (
        id: 'Backup disimpan tersembunyi khusus aplikasi. Pulihkan akan mengganti semua catatan lokal.',
        en: 'Backups are stored privately for this app. Restoring replaces all local records.',
      ),
  'Backup berhasil disimpan ke Google Drive.': (
    id: 'Backup berhasil disimpan ke Google Drive.',
    en: 'Backup saved to Google Drive.',
  ),
  'Data dari Google Drive berhasil dipulihkan.': (
    id: 'Data dari Google Drive berhasil dipulihkan.',
    en: 'Data restored from Google Drive.',
  ),
  'Buka Catatan Keuangan': (
    id: 'Buka Catatan Keuangan',
    en: 'Unlock Finance Tracker',
  ),
  'Buka dengan PIN': (id: 'Buka dengan PIN', en: 'Unlock with PIN'),
  'Coba lagi': (id: 'Coba lagi', en: 'Try again'),
  'Nama': (id: 'Nama', en: 'Name'),
  'Transaksi berhasil disimpan.': (
    id: 'Transaksi berhasil disimpan.',
    en: 'Transaction saved.',
  ),
  'Transaksi gagal diubah. Coba lagi.': (
    id: 'Transaksi gagal diubah. Coba lagi.',
    en: 'Failed to update transaction. Try again.',
  ),
  'Masukkan keterangan dan nominal yang valid.': (
    id: 'Masukkan keterangan dan nominal yang valid.',
    en: 'Enter a valid description and amount.',
  ),
  'Nominal harus lebih dari 0.': (
    id: 'Nominal harus lebih dari 0.',
    en: 'Amount must be greater than 0.',
  ),
  'Saldo tidak mencukupi.': (
    id: 'Saldo tidak mencukupi.',
    en: 'Insufficient balance.',
  ),
  'Saldo awal belum tersedia.': (
    id: 'Saldo awal belum tersedia.',
    en: 'Opening balance is not available.',
  ),
  'Tanggal': (id: 'Tanggal', en: 'Date'),
  'Pilih tahun laporan': (id: 'Pilih tahun laporan', en: 'Select report year'),
  'Pengaturan akun': (id: 'Pengaturan akun', en: 'Account settings'),
  'Aktifkan pencatatan otomatis': (
    id: 'Aktifkan pencatatan otomatis',
    en: 'Aktifkan pencatatan otomatis',
  ),
  'Android akan memberi aplikasi akses ke notifikasi. '
      'Aplikasi hanya memeriksa notifikasi yang dikenali sebagai transaksi '
      'bank atau dompet digital, memprosesnya di perangkat, dan tidak '
      'menyimpan isi notifikasi secara otomatis. Kata kunci yang Anda '
      'buat disimpan di perangkat. Catatan dibuat hanya jika nominal serta '
      'arah pemasukan/pengeluaran terdeteksi dengan jelas.': (
    id:
        'Android akan memberi aplikasi akses ke notifikasi. '
        'Aplikasi hanya memeriksa notifikasi yang dikenali sebagai transaksi '
        'bank atau dompet digital, memprosesnya di perangkat, dan tidak '
        'menyimpan isi notifikasi secara otomatis. Kata kunci yang Anda '
        'buat disimpan di perangkat. Catatan dibuat hanya jika nominal serta '
        'arah pemasukan/pengeluaran terdeteksi dengan jelas.',
    en:
        'Android akan memberi aplikasi akses ke notifikasi. '
        'Aplikasi hanya memeriksa notifikasi yang dikenali sebagai transaksi '
        'bank atau dompet digital, memprosesnya di perangkat, dan tidak '
        'menyimpan isi notifikasi secara otomatis. Kata kunci yang Anda '
        'buat disimpan di perangkat. Catatan dibuat hanya jika nominal serta '
        'arah pemasukan/pengeluaran terdeteksi dengan jelas.',
  ),
  'Bank dan dompet digital': (
    id: 'Bank dan dompet digital',
    en: 'Bank dan dompet digital',
  ),
  'Bayar atau cicil': (id: 'Bayar atau cicil', en: 'Bayar atau cicil'),
  'Belum ada transaksi pemasukan atau pengeluaran pada periode ini.': (
    id: 'Belum ada transaksi pemasukan atau pengeluaran pada periode ini.',
    en: 'Belum ada transaksi pemasukan atau pengeluaran pada periode ini.',
  ),
  'Belum dibayar': (id: 'Belum dibayar', en: 'Unpaid'),
  'Catat dari notifikasi': (
    id: 'Catat dari notifikasi',
    en: 'Catat dari notifikasi',
  ),
  'Catat transaksi dari notifikasi': (
    id: 'Catat transaksi dari notifikasi',
    en: 'Catat transaksi dari notifikasi',
  ),
  'Contoh: +6281234567890': (
    id: 'Contoh: +6281234567890',
    en: 'Contoh: +6281234567890',
  ),
  'Fitur ini hanya tersedia pada Android.': (
    id: 'Fitur ini hanya tersedia pada Android.',
    en: 'Fitur ini hanya tersedia pada Android.',
  ),
  'Hapus rekening?': (id: 'Hapus rekening?', en: 'Hapus rekening?'),
  'Izinkan pembacaan notifikasi?': (
    id: 'Izinkan pembacaan notifikasi?',
    en: 'Izinkan pembacaan notifikasi?',
  ),
  'Jenis transaksi tidak dapat diubah karena sudah ada cicilan.': (
    id: 'Jenis transaksi tidak dapat diubah karena sudah ada cicilan.',
    en: 'Jenis transaksi tidak dapat diubah karena sudah ada cicilan.',
  ),
  'Lanjutkan': (id: 'Lanjutkan', en: 'Lanjutkan'),
  'Lunasi Sekarang': (id: 'Lunasi Sekarang', en: 'Lunasi Sekarang'),
  'Nama Orang': (id: 'Nama Orang', en: 'Nama Orang'),
  'Pembacaan berjalan di perangkat. Isi notifikasi tidak '
      'disimpan secara otomatis atau dikirim. Hanya notifikasi '
      'yang dikenali dengan nominal dan arah transaksi yang jelas '
      'akan dicatat; periksa kembali transaksi yang terdeteksi.': (
    id:
        'Pembacaan berjalan di perangkat. Isi notifikasi tidak '
        'disimpan secara otomatis atau dikirim. Hanya notifikasi '
        'yang dikenali dengan nominal dan arah transaksi yang jelas '
        'akan dicatat; periksa kembali transaksi yang terdeteksi.',
    en:
        'Pembacaan berjalan di perangkat. Isi notifikasi tidak '
        'disimpan secara otomatis atau dikirim. Hanya notifikasi '
        'yang dikenali dengan nominal dan arah transaksi yang jelas '
        'akan dicatat; periksa kembali transaksi yang terdeteksi.',
  ),
  'Rekening gagal dihapus.': (
    id: 'Rekening gagal dihapus.',
    en: 'Rekening gagal dihapus.',
  ),
  'Ringkasan per bulan': (id: 'Ringkasan per bulan', en: 'Ringkasan per bulan'),
  'Riwayat pembayaran': (id: 'Riwayat pembayaran', en: 'Payment history'),
  'Riwayat pembayaran gagal dimuat.': (
    id: 'Riwayat pembayaran gagal dimuat.',
    en: 'Riwayat pembayaran gagal dimuat.',
  ),
  'Riwayat pemindahan saldo': (
    id: 'Riwayat pemindahan saldo',
    en: 'Riwayat pemindahan saldo',
  ),
  'Tambah Catatan Baru': (id: 'Tambah Catatan Baru', en: 'Tambah Catatan Baru'),
  'Tambah Cicilan': (id: 'Tambah Cicilan', en: 'Tambah Cicilan'),
  'Transaksi bank dan dompet digital': (
    id: 'Transaksi bank dan dompet digital',
    en: 'Transaksi bank dan dompet digital',
  ),
  'Ubah Catatan': (id: 'Ubah Catatan', en: 'Ubah Catatan'),
  'id.co.bri.brimo': (id: 'id.co.bri.brimo', en: 'id.co.bri.brimo'),
  // Pilihan kategori dan ikon.
  'Acara': (id: 'Acara', en: 'Acara'),
  'Air': (id: 'Air', en: 'Air'),
  'Anak': (id: 'Anak', en: 'Anak'),
  'Pertanian': (id: 'Pertanian', en: 'Agriculture'),
  'Perkebunan': (id: 'Perkebunan', en: 'Plantation'),
  'Tanaman': (id: 'Tanaman', en: 'Plants'),
  'Hasil kebun': (id: 'Hasil kebun', en: 'Farm produce'),
  'Asuransi': (id: 'Asuransi', en: 'Asuransi'),
  'Bahan pokok': (id: 'Bahan pokok', en: 'Bahan pokok'),
  'Bangunan': (id: 'Bangunan', en: 'Bangunan'),
  'Bank': (id: 'Bank', en: 'Bank'),
  'Belanja': (id: 'Belanja', en: 'Belanja'),
  'Buku': (id: 'Buku', en: 'Buku'),
  'Bus': (id: 'Bus', en: 'Bus'),
  'Donasi': (id: 'Donasi', en: 'Donasi'),
  'Fotografi': (id: 'Fotografi', en: 'Fotografi'),
  'Furnitur': (id: 'Furnitur', en: 'Furnitur'),
  'Gaji': (id: 'Gaji', en: 'Gaji'),
  'Hadiah': (id: 'Hadiah', en: 'Hadiah'),
  'Hewan': (id: 'Hewan', en: 'Hewan'),
  'Hiburan': (id: 'Hiburan', en: 'Hiburan'),
  'Internet': (id: 'Internet', en: 'Internet'),
  'Investasi': (id: 'Investasi', en: 'Investasi'),
  'Kafe': (id: 'Kafe', en: 'Kafe'),
  'Kebersihan': (id: 'Kebersihan', en: 'Kebersihan'),
  'Kebugaran': (id: 'Kebugaran', en: 'Kebugaran'),
  'Kecantikan': (id: 'Kecantikan', en: 'Kecantikan'),
  'Kereta': (id: 'Kereta', en: 'Kereta'),
  'Kesehatan': (id: 'Kesehatan', en: 'Kesehatan'),
  'Lainnya': (id: 'Lainnya', en: 'Lainnya'),
  'Liburan': (id: 'Liburan', en: 'Liburan'),
  'Listrik': (id: 'Listrik', en: 'Listrik'),
  'Makanan': (id: 'Makanan', en: 'Makanan'),
  'Makanan & Minuman': (id: 'Makanan & Minuman', en: 'Makanan & Minuman'),
  'Makanan cepat saji': (id: 'Makanan cepat saji', en: 'Makanan cepat saji'),
  'Mobil': (id: 'Mobil', en: 'Mobil'),
  'Motor': (id: 'Motor', en: 'Motor'),
  'Musik': (id: 'Musik', en: 'Musik'),
  'Olahraga': (id: 'Olahraga', en: 'Olahraga'),
  'Pekerjaan': (id: 'Pekerjaan', en: 'Pekerjaan'),
  'Pendidikan': (id: 'Pendidikan', en: 'Pendidikan'),
  'Penjualan': (id: 'Penjualan', en: 'Sales'),
  'Kasir': (id: 'Kasir', en: 'Point of sale'),
  'Keranjang belanja': (id: 'Keranjang belanja', en: 'Shopping cart'),
  'Perbaikan': (id: 'Perbaikan', en: 'Perbaikan'),
  'Perlengkapan': (id: 'Perlengkapan', en: 'Perlengkapan'),
  'Pesawat': (id: 'Pesawat', en: 'Pesawat'),
  'Rumah': (id: 'Rumah', en: 'Rumah'),
  'Rumah sakit': (id: 'Rumah sakit', en: 'Rumah sakit'),
  'Sepeda': (id: 'Sepeda', en: 'Sepeda'),
  'Tabungan': (id: 'Tabungan', en: 'Tabungan'),
  'Tagihan': (id: 'Tagihan', en: 'Tagihan'),
  'Taksi': (id: 'Taksi', en: 'Taksi'),
  'Teknologi': (id: 'Teknologi', en: 'Teknologi'),
  'Telepon': (id: 'Telepon', en: 'Telepon'),
  'Transportasi': (id: 'Transportasi', en: 'Transportasi'),
  'Voucher': (id: 'Voucher', en: 'Voucher'),
};
