part of '../aplikasi_keuangan.dart';

extension _TabTransaksiHarian on _HalamanUtamaState {
  Widget _buildTabTransaksiHarian() {
    final transaksi = _transaksiHarian;
    final rentangFilter = _rentangFilterTransaksi;
    final transaksiTampil = rentangFilter == null
        ? transaksi
        : transaksi.where((item) {
            final tanggal = _parseTanggal(item['tanggal']);
            if (tanggal == null) return false;
            final tanggalHari = DateTime(
              tanggal.year,
              tanggal.month,
              tanggal.day,
            );
            return !tanggalHari.isBefore(rentangFilter.start) &&
                !tanggalHari.isAfter(rentangFilter.end);
          }).toList();
    final sekarang = DateTime.now();
    final bulanBerjalan = <Map<String, dynamic>>[];
    final tanggalTidakValid = <Map<String, dynamic>>[];
    final riwayat = <int, Map<int, List<Map<String, dynamic>>>>{};
    for (final item in transaksiTampil) {
      final tanggal = _parseTanggal(item['tanggal']);
      if (tanggal == null) {
        tanggalTidakValid.add(item);
      } else if (tanggal.year == sekarang.year &&
          tanggal.month == sekarang.month) {
        bulanBerjalan.add(item);
      } else {
        riwayat
            .putIfAbsent(tanggal.year, () => {})
            .putIfAbsent(tanggal.month, () => [])
            .add(item);
      }
    }
    final tahunRiwayat = riwayat.keys.toList()..sort((a, b) => b.compareTo(a));
    final totalMasuk = transaksiTampil
        .where((item) => item['jenis'] == 'pemasukan')
        .fold<int>(0, (total, item) => total + (item['nominal'] as int));
    final totalKeluar = transaksiTampil
        .where((item) => item['jenis'] == 'pengeluaran')
        .fold<int>(0, (total, item) => total + (item['nominal'] as int));
    final sisaSaldo = rentangFilter == null
        ? _rekening.fold<int>(
            0,
            (total, rekening) => total + (rekening['saldo'] as int? ?? 0),
          )
        : totalMasuk - totalKeluar;

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.teal.shade700,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Text.label(
                rentangFilter == null ? 'Sisa Saldo Kas' : 'Sisa saldo periode',
                style: const TextStyle(color: Colors.white70),
              ),
              Text(
                _formatRupiah.format(sisaSaldo),
                key: const Key('sisa-saldo-transaksi-harian'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Divider(color: Colors.white24, height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        const Text.label(
                          'Pemasukan',
                          style: TextStyle(color: Colors.white70),
                        ),
                        Text(
                          _formatRupiah.format(totalMasuk),
                          key: const Key('total-pemasukan-transaksi-harian'),
                          style: const TextStyle(
                            color: Colors.greenAccent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        const Text.label(
                          'Pengeluaran',
                          style: TextStyle(color: Colors.white70),
                        ),
                        Text(
                          _formatRupiah.format(totalKeluar),
                          key: const Key('total-pengeluaran-transaksi-harian'),
                          style: const TextStyle(
                            color: Colors.orangeAccent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            children: [
              OutlinedButton.icon(
                key: const Key('filter-tanggal-transaksi'),
                onPressed: _pilihRentangFilterTransaksi,
                icon: const Icon(Icons.filter_alt_outlined),
                label: const Text.label('Filter tanggal'),
              ),
              if (rentangFilter != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${DateFormat('dd MMM yyyy', Localizations.localeOf(context).languageCode).format(rentangFilter.start)}'
                    ' – '
                    '${DateFormat('dd MMM yyyy', Localizations.localeOf(context).languageCode).format(rentangFilter.end)}',
                    key: const Key('rentang-filter-transaksi'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  key: const Key('hapus-filter-tanggal-transaksi'),
                  tooltip: teksLokal(context, 'Hapus filter tanggal'),
                  onPressed: () =>
                      _perbaruiTampilan(() => _rentangFilterTransaksi = null),
                  icon: const Icon(Icons.close),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: transaksi.isEmpty
              ? const Center(
                  child: Text.label(
                    'Belum ada catatan. Tekan + untuk menambah.',
                  ),
                )
              : transaksiTampil.isEmpty
              ? Center(
                  child: const Text.label(
                    'Tidak ada transaksi pada rentang tanggal yang dipilih.',
                    textAlign: TextAlign.center,
                  ),
                )
              : ListView(
                  children: [
                    for (final item in bulanBerjalan)
                      _buildKartuTransaksiHarian(
                        item,
                        item['jenis'] == 'pemasukan',
                      ),
                    for (final tahun in tahunRiwayat)
                      if (tahun == sekarang.year)
                        for (final bulan
                            in (riwayat[tahun]!.keys.toList()
                              ..sort((a, b) => b.compareTo(a))))
                          _buildBulanRiwayat(
                            tahun,
                            bulan,
                            riwayat[tahun]![bulan]!,
                            bertingkat: false,
                          )
                      else
                        _buildTahunRiwayat(tahun, riwayat[tahun]!),
                    if (tanggalTidakValid.isNotEmpty) ...[
                      const ListTile(title: Text.label('Tanggal tidak valid')),
                      for (final item in tanggalTidakValid)
                        _buildKartuTransaksiHarian(
                          item,
                          item['jenis'] == 'pemasukan',
                        ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _ringkasanRiwayat(List<Map<String, dynamic>> transaksi) {
    final masuk = transaksi
        .where((item) => item['jenis'] == 'pemasukan')
        .fold<int>(0, (total, item) => total + (item['nominal'] as int));
    final keluar = transaksi
        .where((item) => item['jenis'] == 'pengeluaran')
        .fold<int>(0, (total, item) => total + (item['nominal'] as int));
    Widget baris(IconData ikon, Color warna, String teks) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 18, color: warna),
          const SizedBox(width: 8),
          Expanded(child: Text(teks, textAlign: TextAlign.left)),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          baris(
            Icons.receipt_long_outlined,
            _warnaIkon(context, Colors.blue),
            '${teksLokal(context, 'Jumlah transaksi')}: ${transaksi.length}',
          ),
          baris(
            Icons.arrow_downward,
            _warnaPemasukan(context),
            '${teksLokal(context, 'Masuk')}: ${_formatRupiah.format(masuk)}',
          ),
          baris(
            Icons.arrow_upward,
            _warnaPengeluaran(context),
            '${teksLokal(context, 'Keluar')}: ${_formatRupiah.format(keluar)}',
          ),
        ],
      ),
    );
  }

  Widget _buildTahunRiwayat(
    int tahun,
    Map<int, List<Map<String, dynamic>>> bulan,
  ) {
    final terbuka = _tahunTerbuka == tahun;
    final urutanBulan = bulan.keys.toList()..sort((a, b) => b.compareTo(a));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: terbuka,
          child: ListTile(
            key: ValueKey('riwayat-tahun-$tahun'),
            title: Text('$tahun'),
            subtitle: terbuka
                ? _ringkasanRiwayat(
                    bulan.values.expand((items) => items).toList(),
                  )
                : null,
            trailing: Icon(terbuka ? Icons.expand_less : Icons.expand_more),
            onTap: () => _perbaruiTampilan(() {
              _tahunTerbuka = terbuka ? null : tahun;
              _bulanTerbukaKey = null;
            }),
          ),
        ),
        if (terbuka)
          for (final nomorBulan in urutanBulan)
            _buildBulanRiwayat(tahun, nomorBulan, bulan[nomorBulan]!),
      ],
    );
  }

  Widget _buildBulanRiwayat(
    int tahun,
    int bulan,
    List<Map<String, dynamic>> transaksi, {
    bool bertingkat = true,
  }) {
    final kunci =
        '${tahun.toString().padLeft(4, '0')}-${bulan.toString().padLeft(2, '0')}';
    final terbuka = _bulanTerbukaKey == kunci;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: terbuka,
          child: ListTile(
            key: ValueKey('riwayat-bulan-$kunci'),
            contentPadding: EdgeInsets.only(
              left: bertingkat ? 32 : 16,
              right: 16,
            ),
            title: Text(
              DateFormat(
                'MMMM',
                Localizations.localeOf(context).languageCode,
              ).format(DateTime(tahun, bulan)),
            ),
            subtitle: terbuka ? _ringkasanRiwayat(transaksi) : null,
            trailing: Icon(terbuka ? Icons.expand_less : Icons.expand_more),
            onTap: () => _perbaruiTampilan(
              () => _bulanTerbukaKey = terbuka ? null : kunci,
            ),
          ),
        ),
        if (terbuka)
          for (final item in transaksi)
            _buildKartuTransaksiHarian(item, item['jenis'] == 'pemasukan'),
      ],
    );
  }

  Future<void> _pilihRentangFilterTransaksi() async {
    final rentang = await showDateRangePicker(
      context: context,
      initialDateRange: _rentangFilterTransaksi,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      helpText: teksLokal(context, 'Pilih rentang tanggal'),
    );
    if (rentang != null && mounted) {
      _perbaruiTampilan(
        () => _rentangFilterTransaksi = DateTimeRange(
          start: DateUtils.dateOnly(rentang.start),
          end: DateUtils.dateOnly(rentang.end),
        ),
      );
    }
  }
}
