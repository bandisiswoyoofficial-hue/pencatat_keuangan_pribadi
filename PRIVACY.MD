# Kebijakan Privasi (Privacy Policy) — SAH Keuangan

**Terakhir diperbarui:** 3 Desember 2026

Aplikasi **SAH Keuangan** menghargai dan melindungi privasi data keuangan Anda. Dokumen ini menjelaskan bagaimana aplikasi mengelola informasi Anda.

## 1. Penyimpanan Data Lokal (Offline-First)
Seluruh catatan keuangan, pemasukan, pengeluaran, hutang, dan piutang yang Anda masukkan disimpan secara lokal di perangkat Anda menggunakan database SQLite. Pengembang tidak memiliki akses untuk melihat, membaca, atau mengumpulkan catatan keuangan pribadi Anda.

## 2. Integrasi Google Sign-In & Google Drive Backup
Jika Anda mengaktifkan fitur pencadangan (backup) dan pemulihan (restore):
* **Autentikasi Akun:** Aplikasi menggunakan Google Sign-In hanya untuk mengenali identitas akun Google Anda (nama dan alamat email) guna menghubungkan penyimpanan cadangan.
* **Ruang Penyimpanan Khusus (`drive.appdata`):** File cadangan database disimpan secara otomatis ke dalam folder tersembunyi khusus aplikasi (`appDataFolder`) di akun Google Drive pribadi milik Anda sendiri.
* **Batasan Akses:** Aplikasi **SAH Keuangan** tidak dapat melihat, membaca, mengubah, atau menghapus file maupun folder lain yang ada di Google Drive Anda selain file cadangan milik aplikasi ini sendiri.

## 3. Keamanan & Pembagian Data
* Kami tidak menjual, menyewakan, atau membagikan data pribadi maupun data transaksi Anda kepada pihak ketiga mana pun.
* Anda dapat menghapus data cadangan kapan saja melalui pengaturan aplikasi atau menu *Kelola Aplikasi* di akun Google Drive Anda.

## 4. Kontak Pengembang
Jika Anda memiliki pertanyaan mengenai kebijakan privasi ini, silakan hubungi pengembang melalui email: **bandisiswoyo.official@gmail.com**
