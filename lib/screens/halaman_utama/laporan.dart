part of '../aplikasi_keuangan.dart';

extension _LaporanHalamanUtama on _HalamanUtamaState {
  String get _labelPeriodeBulan => _formatLabelPeriodeBulan(_bulanTerpilih);

  String _formatLabelPeriodeBulan(DateTime bulan) {
    final awal = DateTime(bulan.year, bulan.month);
    final akhir = DateTime(bulan.year, bulan.month + 1, 0);
    final locale = Localizations.localeOf(context).languageCode;
    return '${DateFormat('dd MMM yyyy', locale).format(awal)} - '
        '${DateFormat('dd MMM yyyy', locale).format(akhir)}';
  }

  DateTime get _tanggalAwalPeriode {
    if (_modePeriode == _ModePeriodeLaporan.bulanan) {
      return DateTime(_bulanTerpilih.year, _bulanTerpilih.month);
    }
    return _modePeriode == _ModePeriodeLaporan.tahunan
        ? DateTime(_tahunTerpilih)
        : _rentangKustom.start;
  }

  DateTime get _tanggalAkhirPeriodeEksklusif {
    if (_modePeriode == _ModePeriodeLaporan.bulanan) {
      return DateTime(_bulanTerpilih.year, _bulanTerpilih.month + 1);
    }
    return _modePeriode == _ModePeriodeLaporan.tahunan
        ? DateTime(_tahunTerpilih + 1)
        : DateTime(
            _rentangKustom.end.year,
            _rentangKustom.end.month,
            _rentangKustom.end.day + 1,
          );
  }

  String get _labelPeriode => switch (_modePeriode) {
    _ModePeriodeLaporan.bulanan => _labelPeriodeBulan,
    _ModePeriodeLaporan.tahunan => _tahunTerpilih.toString(),
    _ModePeriodeLaporan.kustom =>
      '${DateFormat('dd MMM yyyy', Localizations.localeOf(context).languageCode).format(_rentangKustom.start)} – '
          '${DateFormat('dd MMM yyyy', Localizations.localeOf(context).languageCode).format(_rentangKustom.end)}',
  };

  List<Map<String, dynamic>> _transaksiDalamRentang(
    DateTime awal,
    DateTime akhirEksklusif,
  ) {
    return _semuaData.where((item) {
      final tanggal = _parseTanggal(item['tanggal']);
      return item['is_arus_kas_hutang'] != 1 &&
          tanggal != null &&
          !tanggal.isBefore(awal) &&
          tanggal.isBefore(akhirEksklusif);
    }).toList();
  }

  List<Map<String, dynamic>> _transaksiArusKasPeriode(
    List<Map<String, dynamic>> transaksi,
    String jenis,
  ) {
    return transaksi.where((item) => item['jenis'] == jenis).toList();
  }

  int _hitungArusKas(List<Map<String, dynamic>> transaksi) {
    return transaksi.fold(0, (total, item) => total + (item['nominal'] as int));
  }

  List<Object?> _dataAnimasiGrafik(List<Map<String, dynamic>> transaksi) => [
    for (final item in transaksi) ...[
      item['jenis'],
      item['nominal'],
      item['kategori'],
      item['judul'],
    ],
  ];

  List<_RingkasanArusKas> _kelompokkanArusKas(
    List<Map<String, dynamic>> transaksi,
    String kolom,
    String labelKosong,
  ) {
    final kelompok = <String, _RingkasanArusKas>{};
    for (final item in transaksi) {
      final nilai = item[kolom]?.toString().trim() ?? '';
      final label = nilai.isEmpty ? labelKosong : nilai;
      final kunci = nilai.isEmpty ? '' : nilai.toLowerCase();
      final saatIni = kelompok[kunci];
      kelompok[kunci] = _RingkasanArusKas(
        label: saatIni?.label ?? label,
        jumlahTransaksi: (saatIni?.jumlahTransaksi ?? 0) + 1,
        total: (saatIni?.total ?? 0) + (item['nominal'] as int),
      );
    }

    final hasil = kelompok.values.toList()
      ..sort((a, b) => b.total.compareTo(a.total));
    return hasil;
  }

  List<Map<String, dynamic>> _aktivitasDalamRentang(
    DateTime awal,
    DateTime akhirEksklusif,
  ) {
    final aktivitas = _transaksiDalamRentang(awal, akhirEksklusif);
    for (final transfer in _semuaTransfer) {
      final tanggal = _parseTanggal(transfer['tanggal']);
      if (tanggal == null ||
          tanggal.isBefore(awal) ||
          !tanggal.isBefore(akhirEksklusif)) {
        continue;
      }
      aktivitas.add({
        'judul': 'Pindah saldo',
        'nominal': transfer['nominal'],
        'jenis': 'transfer',
        'tanggal': transfer['tanggal'],
        'keterangan': transfer['keterangan'],
        'rekening_asal': transfer['rekening_asal'],
        'rekening_tujuan': transfer['rekening_tujuan'],
      });
    }
    aktivitas.sort((a, b) {
      final tanggalA = _parseTanggal(a['tanggal'])!;
      final tanggalB = _parseTanggal(b['tanggal'])!;
      return tanggalB.compareTo(tanggalA);
    });
    return aktivitas;
  }

  Widget _barisArusKasTahunan(String label, int nilai, Key kunci) {
    return Row(
      children: [
        Expanded(child: Text('${teksLokal(context, label)}:')),
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              _formatRupiah.format(nilai),
              key: kunci,
              textAlign: TextAlign.end,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRingkasanTahunan(int tahun) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text.label(
                'Ringkasan per bulan',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            for (var bulan = 1; bulan <= 12; bulan++)
              Builder(
                builder: (context) {
                  final awal = DateTime(tahun, bulan);
                  final akhir = DateTime(tahun, bulan + 1);
                  final pemasukan = _transaksiDalamRentang(
                    awal,
                    akhir,
                  ).where((item) => item['jenis'] == 'pemasukan').toList();
                  final pengeluaran = _transaksiDalamRentang(
                    awal,
                    akhir,
                  ).where((item) => item['jenis'] == 'pengeluaran').toList();
                  final jumlahAktivitas = _aktivitasDalamRentang(
                    awal,
                    akhir,
                  ).length;
                  final totalMasuk = _hitungArusKas(pemasukan);
                  final totalKeluar = _hitungArusKas(pengeluaran);
                  return ListTile(
                    key: ValueKey('ringkasan-bulan-$tahun-$bulan'),
                    dense: true,
                    title: Text(
                      DateFormat(
                        'MMMM',
                        Localizations.localeOf(context).languageCode,
                      ).format(awal),
                      key: ValueKey('nama-bulan-ringkasan-$tahun-$bulan'),
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '${teksLokal(context, 'Jumlah transaksi')}: '
                          '$jumlahAktivitas',
                          key: ValueKey('jumlah-transaksi-bulan-$tahun-$bulan'),
                        ),
                        _barisArusKasTahunan(
                          'Masuk',
                          totalMasuk,
                          ValueKey('masuk-bulan-$tahun-$bulan'),
                        ),
                        _barisArusKasTahunan(
                          'Keluar',
                          totalKeluar,
                          ValueKey('keluar-bulan-$tahun-$bulan'),
                        ),
                        Divider(
                          key: ValueKey(
                            'pemisah-keluar-saldo-bersih-$tahun-$bulan',
                          ),
                          height: 12,
                          thickness: 1,
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: Text.label(
                                'Saldo bersih',
                                key: ValueKey(
                                  'saldo-bersih-bulan-$tahun-$bulan',
                                ),
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: totalMasuk >= totalKeluar
                                      ? Colors.green.shade700
                                      : Colors.deepOrange,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: Text(
                                  _formatRupiah.format(
                                    totalMasuk - totalKeluar,
                                  ),
                                  key: ValueKey(
                                    'nilai-saldo-bersih-bulan-$tahun-$bulan',
                                  ),
                                  textAlign: TextAlign.end,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: totalMasuk >= totalKeluar
                                        ? Colors.green.shade700
                                        : Colors.deepOrange,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    onTap:
                        awal.isAfter(
                          DateTime(DateTime.now().year, DateTime.now().month),
                        )
                        ? null
                        : () => _bukaDetailRekap(awal),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdownTransaksi({
    required String jenis,
    required List<Map<String, dynamic>> transaksi,
  }) {
    final isPemasukan = jenis == 'pemasukan';
    final judul = teksLokal(context, isPemasukan ? 'Pemasukan' : 'Pengeluaran');
    final totalNominal = _hitungArusKas(transaksi);
    final perKategori = _kelompokkanArusKas(
      transaksi,
      'kategori',
      'Tanpa kategori',
    );
    return Card(
      child: ExpansionTile(
        key: ValueKey('daftar-transaksi-$jenis-periode'),
        visualDensity: VisualDensity.compact,
        leading: Icon(
          isPemasukan ? Icons.savings_outlined : Icons.receipt_long_outlined,
          color: _warnaIkon(
            context,
            isPemasukan ? Colors.green : Colors.deepOrange,
          ),
        ),
        title: Text(judul, style: Theme.of(context).textTheme.titleSmall),
        children: transaksi.isEmpty
            ? [
                const ListTile(
                  dense: true,
                  title: Text.label('Tidak ada transaksi pada periode ini.'),
                ),
              ]
            : [
                for (final ringkasan in perKategori)
                  ListTile(
                    key: ValueKey('kategori-$jenis-periode-${ringkasan.label}'),
                    dense: true,
                    visualDensity: VisualDensity.compact,
                    horizontalTitleGap: 8,
                    minLeadingWidth: 0,
                    leading: Container(
                      key: ValueKey(
                        'persentase-kategori-$jenis-${ringkasan.label}',
                      ),
                      width: 42,
                      height: 22,
                      alignment: Alignment.center,
                      color: isPemasukan ? Colors.green : Colors.deepOrange,
                      child: Text(
                        _formatPersen(
                          totalNominal == 0
                              ? 0
                              : ringkasan.total / totalNominal,
                        ),
                        key: ValueKey(
                          'nilai-persentase-kategori-$jenis-${ringkasan.label}',
                        ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    title: Text(
                      ringkasan.label == 'Tanpa kategori'
                          ? teksLokal(context, ringkasan.label)
                          : ringkasan.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    trailing: Text(
                      _formatRupiah.format(ringkasan.total),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isPemasukan
                            ? Colors.green.shade700
                            : Colors.deepOrange,
                      ),
                    ),
                  ),
              ],
      ),
    );
  }

  int _hitungSaldoTagihanPadaTanggal(
    String jenis,
    DateTime batasAkhirEksklusif,
  ) {
    var total = 0;
    final nonCicilan = <(String, int), int>{};
    for (final transaksi in _semuaData) {
      if (transaksi['jenis'] != jenis) continue;
      final tanggalTransaksi = _parseTanggal(transaksi['tanggal']);
      if (tanggalTransaksi == null ||
          !tanggalTransaksi.isBefore(batasAkhirEksklusif)) {
        continue;
      }

      final transaksiId = transaksi['id'] as int;
      final angsuranTransaksi = _semuaAngsuran
          .where((angsuran) => angsuran['transaksi_id'] == transaksiId)
          .toList();
      if (transaksi['ditandai_lunas'] == 1) {
        final ditandaiLunasPada = _parseTanggal(
          transaksi['ditandai_lunas_pada'],
        );
        if (ditandaiLunasPada != null &&
            ditandaiLunasPada.isBefore(batasAkhirEksklusif)) {
          continue;
        }
      }
      if (transaksi['lunas'] == 1 && angsuranTransaksi.isEmpty) continue;

      var sudahDibayar = 0;
      for (final angsuran in angsuranTransaksi) {
        final tanggalAngsuran = _parseTanggal(angsuran['tanggal']);
        if (tanggalAngsuran != null &&
            tanggalAngsuran.isBefore(batasAkhirEksklusif)) {
          sudahDibayar += angsuran['nominal'] as int;
        }
      }
      final sisa = totalKewajibanTagihan(transaksi) - sudahDibayar;
      if (sisa > 0) {
        if (_memilikiJadwalTagihan(transaksi)) {
          total += sisa;
        } else {
          final kunci = (
            _kunciNamaTagihan(transaksi['nama_orang']?.toString() ?? ''),
            transaksi['siklus_tagihan'] as int? ?? 0,
          );
          nonCicilan[kunci] = (nonCicilan[kunci] ?? 0) + sisa;
        }
      }
    }
    for (final pembayaran in _semuaPembayaranKelompok) {
      if (pembayaran['jenis'] != jenis) continue;
      final tanggal = _parseTanggal(pembayaran['tanggal']);
      if (tanggal == null || !tanggal.isBefore(batasAkhirEksklusif)) continue;
      final kunci = (
        pembayaran['nama_kunci'] as String,
        pembayaran['siklus_tagihan'] as int,
      );
      nonCicilan[kunci] =
          (nonCicilan[kunci] ?? 0) - (pembayaran['nominal'] as int);
    }
    total += nonCicilan.values.fold<int>(
      0,
      (nilai, saldo) => nilai + math.max(0, saldo),
    );
    return total;
  }
}
