import 'package:flutter/material.dart' hide Text;
import 'package:package_info_plus/package_info_plus.dart';

import '../widgets/ikon_judul_appbar.dart';
import '../constants/localization.dart';

// Ubah teks berikut untuk mengisi halaman Tentang Aplikasi.
const namaAplikasi = 'Aplikasi Pencatat Keuangan Pribadi';
const keteranganAplikasi = 'Aplikasi ini dibuat oleh Bandi Shippuden.';
const tanggalRilisUpdate = '';
const emailSaranKritik = 'bandisiswoyo.official@gmail.com';
const _penambahan300 = [
  'Mode Toko opsional dengan penjualan lunas atau kasbon dan piutang terhubung.',
  'Katalog produk digital dan fisik, stok, restock, dan pencatatan biaya kulakan.',
  'Rekap Toko dengan ringkasan, grafik, dan peringkat produk berdasarkan periode.',
  'Cadangan versi 7 menyertakan produk dan penjualan serta mendukung pemulihan cadangan lama.',
];
const _perbaikan300 = [
  'Saran produk dibatasi dan dapat digulir; saran nama pembeli menggunakan nama yang sudah tercatat.',
  'Pembatalan formulir dan pengubahan penjualan dengan jumlah lebih dari satu diperbaiki.',
  'Tanggal riwayat penjualan diselaraskan dengan tampilan arus kas.',
];

class HalamanAboutAplikasi extends StatefulWidget {
  const HalamanAboutAplikasi({super.key});

  @override
  State<HalamanAboutAplikasi> createState() => _HalamanAboutAplikasiState();
}

class _HalamanAboutAplikasiState extends State<HalamanAboutAplikasi> {
  late final Future<PackageInfo> _infoAplikasi = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: judulAppBarBerikon(
          Icons.info_outline,
          const Text.label('About Aplikasi'),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 64,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    namaAplikasi,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  const Text(keteranganAplikasi, textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  FutureBuilder<PackageInfo>(
                    future: _infoAplikasi,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Text.label('Memuat versi aplikasi...');
                      }
                      final info = snapshot.data;
                      if (snapshot.hasError ||
                          info == null ||
                          info.version.isEmpty) {
                        return const Text.label('Versi aplikasi gagal dimuat.');
                      }
                      final build = info.buildNumber.isEmpty
                          ? ''
                          : ' (${teksLokal(context, 'Build')} ${info.buildNumber})';
                      return Text(
                        '${teksLokal(context, 'Versi')} ${info.version}$build',
                        textAlign: TextAlign.center,
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  const Text.label('Rilis update'),
                  Text(
                    tanggalRilisUpdate.isEmpty
                        ? teksLokal(context, 'Belum diisi')
                        : tanggalRilisUpdate,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  const Text.label('Saran & kritik'),
                  const Text(emailSaranKritik, textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.label(
                          'Pembaruan utama versi 3.0.0',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        Text.label(
                          'Penambahan',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        for (final keterangan in _penambahan300)
                          _barisPembaruan(keterangan),
                        const SizedBox(height: 12),
                        Text.label(
                          'Pembaruan: Perbaikan',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        for (final keterangan in _perbaikan300)
                          _barisPembaruan(keterangan),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _barisPembaruan(String keterangan) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('•  '),
        Expanded(child: Text.label(keterangan)),
      ],
    ),
  );
}
