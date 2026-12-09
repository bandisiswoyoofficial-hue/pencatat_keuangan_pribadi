import 'package:flutter/material.dart' as material;

import 'label_aplikasi.dart';

String terjemahkan(String teks, String bahasa) {
  if (bahasa != 'en') return teks;
  final hasil = _terjemahanBawaan[teks];
  if (hasil != null) return hasil;

  final transaksi = RegExp(r'^Semua Transaksi \((\d+)\)$').firstMatch(teks);
  if (transaksi != null) return 'All Transactions (${transaksi.group(1)})';
  final ringkasan = RegExp(r'^(\d+) transaksi$').firstMatch(teks);
  if (ringkasan != null) return '${ringkasan.group(1)} transactions';
  final cicilan = RegExp(r'^Cicilan (\d+)$').firstMatch(teks);
  if (cicilan != null) return 'Installment ${cicilan.group(1)}';
  if (teks.startsWith('Pengaturan gagal disimpan: ')) {
    return teks.replaceFirst(
      'Pengaturan gagal disimpan: ',
      'Failed to save settings: ',
    );
  }
  const awalanTerjemahan = {
    'Pengaturan gagal dimuat: ': 'Failed to load settings: ',
    'Pengaturan keamanan gagal dimuat: ': 'Failed to load security settings: ',
    'PIN gagal disimpan: ': 'Failed to save PIN: ',
    'Akun pemulihan gagal dihubungkan: ':
        'Failed to connect recovery account: ',
    'Akun pemulihan gagal dibaca: ': 'Failed to read recovery account: ',
    'Pemulihan PIN gagal: ': 'PIN recovery failed: ',
    'Pemulihan gagal dimuat: ': 'Failed to load recovery: ',
    'Tautan gagal dibaca: ': 'Failed to read link: ',
    'Verifikasi email gagal: ': 'Email verification failed: ',
    'Verifikasi akun pemulihan: ': 'Verify recovery account: ',
    'Akun gagal diperiksa: ': 'Failed to check account: ',
    'PIN gagal dihapus: ': 'Failed to remove PIN: ',
    'Login Google gagal: ': 'Google sign-in failed: ',
    'Profil gagal disimpan: ': 'Failed to save profile: ',
    'Nama dan nomor sudah disimpan, tetapi foto lokal gagal disimpan: ':
        'Name and phone were saved, but the local photo could not be saved: ',
    'Foto profil sudah disimpan, tetapi foto lama gagal dihapus: ':
        'Profile photo was saved, but the old photo could not be deleted: ',
    'Google Drive: ': 'Google Drive: ',
    'Backup gagal: ': 'Backup failed: ',
    'Pemulihan gagal: ': 'Restore failed: ',
    'Saldo awal: ': 'Opening balance: ',
    'Bayar cicilan: ': 'Pay installment: ',
    'Cicilan gagal diperbarui. Coba lagi.':
        'Failed to update the installment. Try again.',
    'Isi jadwal cicilan yang valid (maksimal 600 bulan).':
        'Enter a valid installment schedule (maximum 600 months).',
    'Jadwal cicilan tidak ditemukan.': 'Installment schedule not found.',
    'Jadwal cicilan tidak valid.': 'Invalid installment schedule.',
    'Nominal jadwal cicilan melebihi sisa tagihan.':
        'Scheduled installment exceeds the remaining balance.',
    'Total jadwal cicilan harus sama dengan tagihan.':
        'Installment schedule total must match the debt.',
    'Sisa tagihan: ': 'Remaining bill: ',
    'Saldo: ': 'Balance: ',
    'Rekening: ': 'Account: ',
    'Kategori: ': 'Category: ',
  };
  for (final entry in awalanTerjemahan.entries) {
    if (teks.startsWith(entry.key)) {
      return teks.replaceFirst(entry.key, entry.value);
    }
  }

  return teks
      .replaceAll('PEMASUKAN', 'INCOME')
      .replaceAll('PENGELUARAN', 'EXPENSE')
      .replaceAll('Rekening: ', 'Account: ')
      .replaceAll('Kategori: ', 'Category: ')
      .replaceFirst('Pindah saldo', 'Balance transfer')
      .replaceFirst('Nama orang', 'Person');
}

String teksLokal(material.BuildContext context, String teks) =>
    labelUntukBahasa(
      teks,
      material.Localizations.localeOf(context).languageCode,
    );

String labelUntukBahasa(
  String teks,
  String bahasa, {
  Map<String, ({String id, String en})> label = labelAplikasi,
}) {
  final pilihan = label[teks];
  if (pilihan == null) return terjemahkan(teks, bahasa);
  return bahasa == 'en' ? pilihan.en : pilihan.id;
}

// Pertahankan terjemahan teks dinamis saat label tampilan diubah.
const _terjemahanBawaan = <String, String>{
  'Tambah catatan': 'Tambah catatan',
  'Pengguna': 'User',
  'Masuk dengan Google untuk menggunakan fitur ini.':
      'Sign in with Google to use this feature.',
  'Akun pemulihan PIN': 'PIN recovery account',
  'Hubungkan akun Google sebelum Anda lupa PIN.':
      'Connect a Google account before you forget your PIN.',
  'Akun pemulihan berhasil dihubungkan.': 'Recovery account connected.',
  'Hubungkan': 'Connect',
  'Lupa PIN?': 'Forgot PIN?',
  'Lupa PIN': 'Forgot PIN',
  'Akun Google': 'Google account',
  'Kirim tautan email': 'Send email link',
  'Masukkan tautan email': 'Enter email link',
  'Tautan dari email': 'Link from email',
  'Verifikasi': 'Verify',
  'Tautan tidak valid atau tidak diminta.':
      'Link is invalid or was not requested.',
  'Tautan dikirim. Buka email pada perangkat ini.':
      'Link sent. Open your email on this device.',
  'Akun pemulihan belum dihubungkan sebelum PIN terlupa.':
      'A recovery account was not connected before the PIN was forgotten.',
  'Atur PIN baru': 'Set a new PIN',
  'PIN harus 6 angka dan konfirmasinya sama.':
      'PIN must contain 6 digits and match the confirmation.',
  'Data pengguna': 'User profile',
  'Nama, email, dan nomor telepon': 'Name, email, and phone number',
  'Email Google': 'Google email',
  'Nomor telepon': 'Phone number',
  'Ubah nama profil': 'Edit profile name',
  'Nama tidak boleh kosong.': 'Name cannot be empty.',
  'Terapkan': 'Apply',
  'Perubahan belum disimpan': 'Unsaved changes',
  'Buang perubahan profil yang belum disimpan?':
      'Discard unsaved profile changes?',
  'Buang perubahan': 'Discard changes',
  'Ubah foto profil': 'Change profile photo',
  'Foto tersimpan di perangkat dan ikut backup Google Drive':
      'The photo is stored on this device and included in Google Drive backups',
  'Foto akan disimpan saat menyimpan profil':
      'Photo will be saved when you save your profile',
  'Gunakan foto Google': 'Use Google photo',
  'Masuk dengan Google': 'Sign in with Google',
  'Simpan profil': 'Save profile',
  'Keluar dari akun': 'Sign out',
  'Profil berhasil disimpan.': 'Profile saved.',
  'Belum tersedia': 'Not available',
  'About Aplikasi': 'About Aplikasi',
  'Aplikasi Pencatat Keuangan Pribadi': 'Personal Finance Tracker',
  'Aplikasi ini dibuat oleh Bandi Shippuden.':
      'This app was created by Bandi Shippuden.',
  'Versi 1.0': 'Version 1.0',
  'Pengaturan keamanan': 'Security settings',
  'PIN lokal untuk membuka aplikasi': 'Local PIN to unlock the app',
  'Cadangan Google Drive': 'Google Drive backup',
  'Backup dan pulihkan catatan keuangan':
      'Back up and restore your financial records',
  'Pengaturan bahasa dan tampilan': 'Language and appearance settings',
  'Bahasa, font, dan tema': 'Language, font, and theme',
  'Bahasa dan tampilan': 'Language and appearance',
  'Bahasa': 'Language',
  'Ukuran teks': 'Text size',
  'Jenis huruf': 'Font family',
  'Tema': 'Theme',
  'Bahasa Indonesia': 'Bahasa Indonesia',
  'English': 'English',
  'Kecil': 'Small',
  'Normal': 'Normal',
  'Besar': 'Large',
  'Sistem': 'System',
  'Bawaan': 'Default',
  'Serif': 'Serif',
  'Monospace': 'Monospace',
  'Terang': 'Light',
  'Gelap': 'Dark',
  'Ikuti sistem': 'Follow system',
  'Pengaturan tampilan dan bahasa': 'Display and language settings',
  'Simpan pengaturan': 'Save settings',
  'Pengaturan berhasil disimpan.': 'Settings saved.',
  'Pengaturan gagal disimpan: ': 'Failed to save settings: ',
  'Dashboard Laporan': 'Reports dashboard',
  'Arus Kas Harian': 'Daily cash flow',
  'Rekening': 'Accounts',
  'Arus Kas': 'Cash flow',
  'Catatan': 'Records',
  'Dashboard': 'Dashboard',
  'Aplikasi terkunci': 'App locked',
  'Pilih periode': 'Select period',
  'PILIH RENTANG TANGGAL': 'SELECT DATE RANGE',
  'Rincian Pemasukan': 'Income details',
  'Rincian Pengeluaran': 'Expense details',
  'Pemasukan Bulan Lalu': 'Last month income',
  'Hutang & Piutang': 'Debts & receivables',
  'Hutang': 'Debt',
  'Piutang': 'Receivable',
  'Belum lunas': 'Unpaid',
  'Belum ada transaksi': 'No transactions',
  'Sudah dibayar': 'Paid',
  'Pembayaran': 'Payment',
  'Sisa tagihan': 'Remaining balance',
  'Dipinjamkan': 'Lent',
  'Dipinjam': 'Borrowed',
  'Piutang bersih': 'Net receivable',
  'Hutang bersih': 'Net debt',
  'Seimbang': 'Balanced',
  'Terima': 'Receive',
  'Memberi': 'Give',
  'Terima uang': 'Receive money',
  'Memberi uang': 'Give money',
  'Keterangan pinjaman baru': 'New loan description',
  'Isi keterangan untuk pinjaman baru.':
      'Enter a description for the new loan.',
  'Pembayaran otomatis dialokasikan ke transaksi belum lunas yang paling lama.':
      'Payments are automatically applied to the oldest unpaid transactions.',
  'Kelebihan dicatat sebagai pinjaman baru.':
      'Any excess is recorded as a new loan.',
  'Lunas manual mengurangi selisih tanpa mencatat arus uang.':
      'Manual settlement reduces the balance without recording a cash flow.',
  'Kredit kelompok': 'Group credit',
  'Pembayaran kelompok non-cicilan': 'Group payment without installments',
  'Pembayaran kelompok tidak mengubah status tagihan individual.':
      'Group payments do not change the status of individual debts.',
  'Pembayaran mengurangi saldo kelompok non-cicilan tanpa mengubah status tagihan individual.': 'The payment reduces the group balance for non-installment debts without changing individual debt statuses.',
  'Catatan terakhir tidak dapat dipindahkan atau dihapus karena memiliki pembayaran kelompok. Hapus kelompok untuk menghapus seluruh riwayat.': 'The last entry cannot be moved or deleted because it has group payments. Delete the group to remove its entire history.',
  'Tanggal transaksi tidak valid. Perbaiki transaksi sebelum melanjutkan.':
      'The transaction date is invalid. Correct it before continuing.',
  'Arus uang gagal disimpan. Coba lagi.':
      'Failed to save the cash flow. Try again.',
  'Arus uang tersimpan, tetapi data gagal diperbarui.':
      'The cash flow was saved, but the data could not be refreshed.',
  'Ubah cicilan': 'Edit installment',
  'Hapus cicilan': 'Delete installment',
  'Hapus cicilan?': 'Delete installment?',
  'Cicilan ini akan dihapus dan sisa tagihan dihitung ulang.': 'This installment will be deleted and the remaining balance recalculated.',
  'Nominal atau tanggal cicilan tidak valid.':
      'Invalid installment amount or date.',
  'Cicilan tidak ditemukan.': 'Installment not found.',
  'Cicilan gagal diubah atau dihapus. Coba lagi.':
      'Failed to edit or delete the installment. Try again.',
  'Perubahan cicilan tersimpan, tetapi data gagal diperbarui.':
      'The installment change was saved, but the data could not be refreshed.',
  'Ubah nama orang': 'Change person name',
  'Nama orang tidak boleh kosong.': 'Person name cannot be empty.',
  'Nama orang sudah digunakan.': 'Person name is already in use.',
  'Catatan orang ini tidak ditemukan.': 'This person’s records were not found.',
  'Nama orang gagal diubah. Coba lagi.':
      'Failed to change the person’s name. Try again.',
  'Nama berhasil diubah, tetapi data gagal diperbarui.':
      'The name was changed, but the data could not be refreshed.',
  'Nama akan diubah pada semua hutang dan piutang orang ini.':
      'The name will be changed on all debts and receivables for this person.',
  'Hapus semua hutang dan piutang': 'Delete all debts and receivables',
  'Hapus semua hutang dan piutang?': 'Delete all debts and receivables?',
  'Seluruh hutang, piutang, dan riwayat cicilan untuk':
      'All debts, receivables, and payment history for',
  'akan dihapus permanen.': 'will be permanently deleted.',
  'Catatan orang gagal dihapus. Coba lagi.':
      'Failed to delete this person’s records. Try again.',
  'Catatan dihapus, tetapi data gagal diperbarui.':
      'The records were deleted, but the data could not be refreshed.',
  'Ketuk rincian untuk mengubah': 'Tap details to edit',
  'Catatan hutang/piutang tidak ditemukan.': 'Debt or receivable not found.',
  'Hapus transaksi': 'Delete transaction',
  'Hapus transaksi?': 'Delete transaction?',
  'Detail Transaksi': 'Transaction Details',
  'Judul': 'Title',
  'Kategori': 'Category',
  'Tidak diketahui': 'Unknown',
  'Transaksi ini akan dihapus permanen.':
      'This transaction will be permanently deleted.',
  'Transaksi dihapus, tetapi data gagal diperbarui.':
      'The transaction was deleted, but the data could not be refreshed.',
  'Untuk mengelola hutang atau piutang, buka tab Hutang.':
      'To manage debts or receivables, open the Debt tab.',
  'Hapus': 'Delete',
  'Transaksi tidak ditemukan.': 'Transaction not found.',
  'Transaksi gagal dihapus. Coba lagi.':
      'Failed to delete the transaction. Try again.',
  'Transaksi dan seluruh riwayat pembayarannya akan dihapus permanen. '
          'Data yang dihapus tidak lagi masuk ke laporan.':
      'The transaction and all its payment history will be permanently deleted. '
      'Deleted data will no longer appear in reports.',
  'Total': 'Total',
  'Jumlah transaksi': 'Number of transactions',
  'Masuk': 'Income',
  'Keluar': 'Expense',
  'Saldo bersih': 'Net balance',
  'Per Keterangan': 'By description',
  'Per Kategori': 'By category',
  'Sisa saldo': 'Remaining balance',
  'Sisa Saldo Kas': 'Remaining cash balance',
  'Sisa saldo periode': 'Period balance',
  'Hutang Belum Lunas': 'Unpaid debts',
  'Piutang Belum Lunas': 'Unpaid receivables',
  'PILIH TAHUN LAPORAN': 'SELECT REPORT YEAR',
  'Pilih rentang tanggal': 'Select date range',
  'Semua Transaksi': 'All Transactions',
  'Tidak ada transaksi pada periode ini.':
      'There are no transactions in this period.',
  'Tambah rekening': 'Add account',
  'Batal': 'Cancel',
  'Simpan': 'Save',
  'Simpan saldo awal': 'Save opening balance',
  'Nama rekening': 'Account name',
  'Contoh: Tunai, Bank, E-wallet': 'Example: Cash, Bank, E-wallet',
  'Saldo awal (Rp)': 'Opening balance (Rp)',
  'Opsional, isi 0 jika belum ada saldo':
      'Optional, enter 0 if there is no balance yet',
  'Dari rekening': 'From account',
  'Ke rekening': 'To account',
  'Nominal (Rp)': 'Amount (Rp)',
  'Keterangan': 'Description',
  'Masuk ke rekening': 'Deposit to account',
  'Diambil dari rekening': 'Withdraw from account',
  'PIN 6 angka': '6-digit PIN',
  'Nama rekening sudah digunakan.': 'Account name is already in use.',
  'Masukkan saldo awal yang valid.': 'Enter a valid opening balance.',
  'Masukkan nominal yang valid.': 'Enter a valid amount.',
  'Masukkan nominal cicilan yang valid.': 'Enter a valid installment amount.',
  'Nominal cicilan melebihi sisa tagihan.':
      'Installment exceeds the remaining bill.',
  'Nominal cicilan tidak valid.': 'Invalid installment amount.',
  'Pemindahan saldo gagal disimpan. Coba lagi.':
      'Failed to save balance transfer. Try again.',
  'Tanpa keterangan': 'No description',
  'Tanpa kategori': 'No category',
  'Kas': 'Cash',
  'Pindah saldo': 'Balance transfer',
  'Gagal memuat data.': 'Failed to load data.',
  'Data berhasil disimpan.': 'Data saved.',
  'Tambahkan minimal dua rekening.': 'Add at least two accounts.',
  'Pindahkan Saldo': 'Transfer balance',
  'Belum ada rekening. Tambahkan rekening.': 'No accounts yet. Add an account.',
  'Pemasukan': 'Income',
  'Pengeluaran': 'Expense',
  'Hutang (Kita Pinjam)': 'Debt (we borrowed)',
  'Piutang (Orang Pinjam)': 'Receivable (lent to others)',
  'Bayar cicilan': 'Pay installment',
  'Nominal cicilan (Rp)': 'Installment amount (Rp)',
  'Simpan Cicilan': 'Save installment',
  'Jenis transaksi': 'Transaction type',
  'Aturan notifikasi': 'Notification rules',
  'Atur package dan kata kunci transaksi':
      'Set app package and transaction keywords',
  'Tambah aturan': 'Add rule',
  'Tambah aturan notifikasi': 'Add notification rule',
  'Ubah aturan': 'Edit rule',
  'Ubah aturan notifikasi': 'Edit notification rule',
  'Hapus aturan': 'Delete rule',
  'Hapus aturan notifikasi?': 'Delete notification rule?',
  'Transaksi yang sudah dicatat tidak akan dihapus.':
      'Previously recorded transactions will not be deleted.',
  'Belum ada aturan notifikasi.': 'No notification rules yet.',
  'Package aplikasi': 'App package',
  'Pilih aplikasi terpasang': 'Choose an installed app',
  'Pilih aplikasi': 'Choose an app',
  'Cari nama atau package': 'Search name or package',
  'Kemungkinan aplikasi keuangan': 'Possible finance apps',
  'Aplikasi lainnya': 'Other apps',
  'Aplikasi tidak ditemukan.': 'No apps found.',
  'Data aplikasi tidak valid.': 'Invalid app data.',
  'Daftar aplikasi gagal dimuat.': 'Unable to load apps.',
  'Daftar aplikasi tidak dapat diakses.': 'Unable to access apps.',
  'Kata kunci notifikasi': 'Notification keyword',
  'Contoh: masuk ke rekening': 'Example: credited to your account',
  'Masukkan nama package yang valid.': 'Enter a valid package name.',
  'Masukkan kata kunci.': 'Enter a keyword.',
  'Pilih jenis transaksi.': 'Choose a transaction type.',
  'Data aturan notifikasi tidak valid.': 'Invalid notification rule data.',
  'Aturan notifikasi gagal diproses.': 'Unable to process notification rules.',
  'Aturan notifikasi tidak dapat disimpan atau dibaca.':
      'Notification rules could not be saved or read.',
  'Aturan untuk package dan kata kunci ini sudah ada.':
      'A rule for this package and keyword already exists.',
  'Pilih aplikasi atau masukkan package, lalu gunakan kata kunci yang selalu muncul. '
          'Nominal harus tercantum sebagai Rp atau IDR. Jangan masukkan '
          'nomor rekening, nama, OTP, atau informasi pribadi ke kata kunci.':
      'Choose an app or enter its package, then use a keyword that always appears. '
      'The amount must be shown as Rp or IDR. Do not enter account numbers, '
      'names, OTPs, or personal information as keywords.',
  'Aturan diterapkan pada notifikasi baru. Jika aturan cocok dengan '
          'jenis yang berbeda atau nominal tidak jelas, transaksi tidak dicatat.':
      'Rules apply to new notifications. If matching rules have conflicting '
      'types or the amount is unclear, the transaction is not recorded.',
  'Keterangan / Nama Orang': 'Description / Person',
  'Kategori (opsional)': 'Category (optional)',
  'Pilih ikon kategori': 'Choose category icon',
  'Ubah ikon kategori': 'Change category icon',
  'Nama kategori lainnya': 'Other category name',
  'Simpan Catatan': 'Save record',
  'Simpan Perubahan': 'Save changes',
  'Transaksi per Keterangan': 'Transactions by description',
  'Persentase dari total nominal transaksi kas':
      'Share of total cash transaction amount',
  'Belum ada transaksi pemasukan atau pengeluaran bulan ini.':
      'No income or expense transactions this month.',
  'Transaksi Bulan Ini': 'Transactions This Month',
  'Diurutkan dari persentase terbesar.': 'Sorted by highest percentage.',
  'Belum ada transaksi pemasukan atau pengeluaran.':
      'No income or expense transactions.',
  'Bulan': 'Month',
  'Realtime': 'Realtime',
  'Tahunan': 'Yearly',
  'Custom': 'Custom',
  'Filter tanggal': 'Filter dates',
  'Hapus filter tanggal': 'Clear date filter',
  'Tidak ada transaksi pada rentang tanggal yang dipilih.':
      'No transactions in the selected date range.',
  'Saldo Bersih Periode': 'Net balance for period',
  'Pemasukan & Pengeluaran': 'Income & expenses',
  'Posisi Hutang & Piutang': 'Debt & receivables status',
  'Pengeluaran Terbesar': 'Largest expenses',
  'Belum ada pengeluaran pada bulan ini.': 'No expenses this month.',
  'Berdasarkan Keterangan': 'By description',
  'Berdasarkan Kategori': 'By category',
  'Riwayat cicilan': 'Installment history',
  'Belum ada pembayaran.': 'No payments yet.',
  'Cicil': 'Pay installment',
  'Belum ada catatan. Tekan + untuk menambah.':
      'No records yet. Tap + to add one.',
  'Ubah transaksi': 'Edit transaction',
  'Transaksi ini tidak dapat diubah.': 'This transaction cannot be edited.',
  'Hutang/piutang yang sudah dibayar tidak dapat diubah.':
      'Paid debts and receivables cannot be edited.',
  'Hutang/piutang lebih dari 24 jam tidak dapat diubah menjadi transaksi kas.': 'Debts and receivables older than 24 hours cannot be changed into cash transactions.',
  'Nominal tidak boleh kurang dari total cicilan yang sudah dibayar.':
      'The amount cannot be less than the total installments paid.',
  'Ubah saldo awal': 'Edit opening balance',
  'Ubah nama rekening': 'Rename account',
  'Hapus rekening': 'Delete account',
  'Menu pengguna': 'User menu',
  'PIN aplikasi aktif': 'App PIN is enabled',
  'PIN aplikasi nonaktif': 'App PIN is disabled',
  'PIN 6 angka disimpan secara aman di perangkat.':
      'Your 6-digit PIN is stored securely on this device.',
  'Ubah PIN': 'Change PIN',
  'Atur PIN': 'Set PIN',
  'Atur PIN aplikasi': 'Set app PIN',
  'Hapus PIN?': 'Remove PIN?',
  'Hapus PIN': 'Remove PIN',
  'Simpan PIN': 'Save PIN',
  'PIN baru': 'New PIN',
  'Ulangi PIN baru': 'Confirm new PIN',
  'PIN harus terdiri dari 6 angka.': 'PIN must contain 6 digits.',
  'Konfirmasi PIN tidak sama.': 'PIN confirmation does not match.',
  'Pengaturan keamanan gagal dimuat:': 'Failed to load security settings:',
  'PIN aplikasi berhasil disimpan.': 'App PIN saved.',
  'PIN aplikasi telah dihapus.': 'App PIN removed.',
  'Kunci otomatis': 'Automatic lock',
  'Aplikasi terkunci setiap kali kembali setelah berpindah ke aplikasi lain.':
      'The app locks when you return after switching to another app.',
  'Login Google gagal:': 'Google sign-in failed:',
  'Aplikasi tidak lagi terkunci setelah PIN dihapus.':
      'The app will no longer be locked after the PIN is removed.',
  'Pulihkan backup?': 'Restore backup?',
  'Catatan akan diganti dengan isi backup. Foto profil juga akan diganti jika tersedia di backup.': 'Records will be replaced with the backup. The profile photo will also be replaced if included in the backup.',
  'Pulihkan': 'Restore',
  'Hubungkan akun Google': 'Connect Google account',
  'Backup sekarang': 'Back up now',
  'Keluar dari akun Google': 'Sign out of Google',
  'Cadangan Google Drive tersedia melalui Android.':
      'Google Drive backup is available in the Android app.',
  'Belum ada backup di akun Drive ini.':
      'There is no backup in this Drive account yet.',
  'Backup disimpan tersembunyi khusus aplikasi. Pulihkan akan mengganti semua catatan lokal.': 'Backups are stored privately for this app. Restoring replaces all local records.',
  'Backup berhasil disimpan ke Google Drive.': 'Backup saved to Google Drive.',
  'Data dari Google Drive berhasil dipulihkan.':
      'Data restored from Google Drive.',
  'Buka Catatan Keuangan': 'Unlock Finance Tracker',
  'Buka dengan PIN': 'Unlock with PIN',
  'Coba lagi': 'Try again',
  'Nama': 'Name',
  'Transaksi berhasil disimpan.': 'Transaction saved.',
  'Transaksi gagal diubah. Coba lagi.':
      'Failed to update transaction. Try again.',
  'Masukkan keterangan dan nominal yang valid.':
      'Enter a valid description and amount.',
  'Nominal harus lebih dari 0.': 'Amount must be greater than 0.',
  'Saldo tidak mencukupi.': 'Insufficient balance.',
  'Saldo awal belum tersedia.': 'Opening balance is not available.',
  'Tanggal': 'Date',
  'Pilih tahun laporan': 'Select report year',
  'Pengaturan akun': 'Account settings',
  'Aktifkan pencatatan otomatis': 'Aktifkan pencatatan otomatis',
  'Android akan memberi aplikasi akses ke notifikasi. '
          'Aplikasi hanya memeriksa notifikasi yang dikenali sebagai transaksi '
          'bank atau dompet digital, memprosesnya di perangkat, dan tidak '
          'menyimpan isi notifikasi secara otomatis. Kata kunci yang Anda '
          'buat disimpan di perangkat. Catatan dibuat hanya jika nominal serta '
          'arah pemasukan/pengeluaran terdeteksi dengan jelas.':
      'Android akan memberi aplikasi akses ke notifikasi. '
      'Aplikasi hanya memeriksa notifikasi yang dikenali sebagai transaksi '
      'bank atau dompet digital, memprosesnya di perangkat, dan tidak '
      'menyimpan isi notifikasi secara otomatis. Kata kunci yang Anda '
      'buat disimpan di perangkat. Catatan dibuat hanya jika nominal serta '
      'arah pemasukan/pengeluaran terdeteksi dengan jelas.',
  'Bank dan dompet digital': 'Bank dan dompet digital',
  'Bayar atau cicil': 'Bayar atau cicil',
  'Belum ada transaksi pemasukan atau pengeluaran pada periode ini.':
      'Belum ada transaksi pemasukan atau pengeluaran pada periode ini.',
  'Belum dibayar': 'Unpaid',
  'Catat dari notifikasi': 'Catat dari notifikasi',
  'Catat transaksi dari notifikasi': 'Catat transaksi dari notifikasi',
  'Contoh: +6281234567890': 'Contoh: +6281234567890',
  'Fitur ini hanya tersedia pada Android.':
      'Fitur ini hanya tersedia pada Android.',
  'Hapus rekening?': 'Hapus rekening?',
  'Izinkan pembacaan notifikasi?': 'Izinkan pembacaan notifikasi?',
  'Jenis transaksi tidak dapat diubah karena sudah ada cicilan.':
      'Jenis transaksi tidak dapat diubah karena sudah ada cicilan.',
  'Lanjutkan': 'Lanjutkan',
  'Lunasi Sekarang': 'Lunasi Sekarang',
  'Nama Orang': 'Nama Orang',
  'Pembacaan berjalan di perangkat. Isi notifikasi tidak '
          'disimpan secara otomatis atau dikirim. Hanya notifikasi '
          'yang dikenali dengan nominal dan arah transaksi yang jelas '
          'akan dicatat; periksa kembali transaksi yang terdeteksi.':
      'Pembacaan berjalan di perangkat. Isi notifikasi tidak '
      'disimpan secara otomatis atau dikirim. Hanya notifikasi '
      'yang dikenali dengan nominal dan arah transaksi yang jelas '
      'akan dicatat; periksa kembali transaksi yang terdeteksi.',
  'Rekening gagal dihapus.': 'Rekening gagal dihapus.',
  'Ringkasan per bulan': 'Ringkasan per bulan',
  'Riwayat pembayaran': 'Riwayat pembayaran',
  'Riwayat pembayaran gagal dimuat.': 'Riwayat pembayaran gagal dimuat.',
  'Riwayat pemindahan saldo': 'Riwayat pemindahan saldo',
  'Tambah Catatan Baru': 'Tambah Catatan Baru',
  'Tambah Cicilan': 'Tambah Cicilan',
  'Transaksi bank dan dompet digital': 'Transaksi bank dan dompet digital',
  'Ubah Catatan': 'Ubah Catatan',
  'id.co.bri.brimo': 'id.co.bri.brimo',
};

class Text extends material.StatelessWidget {
  const Text(
    this.data, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.textDirection,
    this.locale,
    this.softWrap,
    this.overflow,
    this.maxLines,
    this.semanticsLabel,
    this.textWidthBasis,
    this.textHeightBehavior,
    this.selectionColor,
  }) : _label = false;

  const Text.label(
    this.data, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.textDirection,
    this.locale,
    this.softWrap,
    this.overflow,
    this.maxLines,
    this.semanticsLabel,
    this.textWidthBasis,
    this.textHeightBehavior,
    this.selectionColor,
  }) : _label = true;

  final String data;
  final bool _label;
  final material.TextStyle? style;
  final material.StrutStyle? strutStyle;
  final material.TextAlign? textAlign;
  final material.TextDirection? textDirection;
  final material.Locale? locale;
  final bool? softWrap;
  final material.TextOverflow? overflow;
  final int? maxLines;
  final String? semanticsLabel;
  final material.TextWidthBasis? textWidthBasis;
  final material.TextHeightBehavior? textHeightBehavior;
  final material.Color? selectionColor;

  @override
  material.Widget build(material.BuildContext context) => material.Text(
    _label
        ? teksLokal(context, data)
        : terjemahkan(
            data,
            material.Localizations.localeOf(context).languageCode,
          ),
    style: style,
    strutStyle: strutStyle,
    textAlign: textAlign,
    textDirection: textDirection,
    locale: locale,
    softWrap: softWrap,
    overflow: overflow,
    maxLines: maxLines,
    semanticsLabel: semanticsLabel,
    textWidthBasis: textWidthBasis,
    textHeightBehavior: textHeightBehavior,
    selectionColor: selectionColor,
  );
}
