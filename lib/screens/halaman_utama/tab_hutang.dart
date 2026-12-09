part of '../aplikasi_keuangan.dart';

extension _TabHutang on _HalamanUtamaState {
  Widget _buildGrafikPelunasan() {
    final kelompok = _kelompokkanTagihan(
      _transaksiTagihan
          .where((item) => item['jenis'] == _jenisGrafikTagihan)
          .toList(),
    );
    var total = 0;
    var dibayar = 0;
    var sisa = 0;
    var kredit = 0;
    var lunasManual = 0;
    for (final transaksi in kelompok.values) {
      final ringkasan = _ringkasanPelunasanKelompok(transaksi);
      total += ringkasan.total;
      dibayar += ringkasan.dibayar;
      sisa += ringkasan.sisa;
      kredit += ringkasan.kredit;
      lunasManual += ringkasan.lunasManual;
    }
    final jumlah = dibayar + sisa;
    final porsiDibayar = total == 0 || jumlah == 0 ? 0.0 : dibayar / jumlah;
    final warnaDibayar = _warnaPembayaran(context);
    final warnaSisa = _jenisGrafikTagihan == 'hutang'
        ? _warnaHutang(context)
        : _warnaPiutang(context);

    return Card(
      key: const Key('kartu-grafik-pelunasan'),
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      color: Theme.of(context).colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text.label(
              'Progres pelunasan',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final jenis in ['hutang', 'piutang'])
                  ChoiceChip(
                    key: ValueKey('grafik-pelunasan-jenis-$jenis'),
                    label: Text.label(jenis == 'hutang' ? 'Hutang' : 'Piutang'),
                    selected: _jenisGrafikTagihan == jenis,
                    onSelected: (_) =>
                        _perbaruiTampilan(() => _jenisGrafikTagihan = jenis),
                  ),
              ],
            ),
            Text.label(
              'Semua kelompok dan siklus',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            _AnimasiGrafik(
              data: [_jenisGrafikTagihan, total, dibayar, sisa],
              builder: (context, animasi) => LayoutBuilder(
                builder: (context, constraints) {
                  final sisaPorsi = total == 0 ? 0.0 : 1 - porsiDibayar;
                  final ukuranTeks =
                      [
                            teksLokal(context, 'Sudah dibayar'),
                            teksLokal(context, 'Sisa tagihan'),
                            '${_formatRupiah.format(dibayar)} (${_formatPersen(porsiDibayar)})',
                            '${_formatRupiah.format(sisa)} (${_formatPersen(sisaPorsi)})',
                          ]
                          .map((teks) {
                            final painter = TextPainter(
                              text: TextSpan(
                                text: teks,
                                style: DefaultTextStyle.of(context).style,
                              ),
                              textDirection: Directionality.of(context),
                              textScaler: MediaQuery.textScalerOf(context),
                              locale: Localizations.localeOf(context),
                            )..layout();
                            final lebar = painter.width;
                            painter.dispose();
                            return lebar;
                          })
                          .reduce(math.max);
                  final grafik = SizedBox(
                    width: 96,
                    height: 96,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        AnimatedBuilder(
                          animation: animasi,
                          builder: (context, _) => CustomPaint(
                            key: const Key('grafik-pelunasan'),
                            size: const Size(96, 96),
                            painter: _DiagramLingkarArusKasPainter(
                              porsi: [
                                porsiDibayar,
                                total == 0 ? 0 : 1 - porsiDibayar,
                              ],
                              warna: [warnaDibayar, warnaSisa],
                              adaTransaksi: total > 0,
                              radius: 42,
                              warnaLatar: Theme.of(context).colorScheme.surface,
                              keterangan: const [],
                              progres: animasi.value,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 40,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _formatPersen(porsiDibayar),
                              key: const Key('persentase-pelunasan'),
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                  final keterangan = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _barisGrafikPelunasan(
                        'Sudah dibayar',
                        dibayar,
                        porsiDibayar,
                        warnaDibayar,
                        'dibayar',
                      ),
                      _barisGrafikPelunasan(
                        'Sisa tagihan',
                        sisa,
                        sisaPorsi,
                        warnaSisa,
                        'sisa',
                      ),
                    ],
                  );
                  if (constraints.maxWidth < 96 + 12 + 18 + ukuranTeks) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(child: grafik),
                        const SizedBox(height: 8),
                        keterangan,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      grafik,
                      const SizedBox(width: 12),
                      Expanded(child: keterangan),
                    ],
                  );
                },
              ),
            ),
            if (total == 0)
              const Text.label('Belum ada tagihan untuk ditampilkan.'),
            if (kredit > 0)
              Text(
                '${teksLokal(context, 'Kredit kelompok')}: ${_formatRupiah.format(kredit)}',
              ),
            if (lunasManual > 0)
              const Text.label('Termasuk tagihan yang ditandai lunas manual.'),
          ],
        ),
      ),
    );
  }

  Widget _barisGrafikPelunasan(
    String label,
    int nominal,
    double porsi,
    Color warna,
    String kunci,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.circle, size: 12, color: warna),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.label(label),
                Wrap(
                  spacing: 4,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        _formatRupiah.format(nominal),
                        key: ValueKey('grafik-pelunasan-$kunci'),
                      ),
                    ),
                    Text('(${_formatPersen(porsi)})'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPilihanStatusTagihan({
    required bool lihatLunas,
    required ValueChanged<bool> ubahStatus,
    String belumLunasLabel = 'Belum Lunas',
    String lunasLabel = 'Lunas',
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        children: [
          ChoiceChip(
            key: const Key('tagihan-belum-dibayar'),
            label: Text.label(belumLunasLabel),
            selected: !lihatLunas,
            onSelected: (_) => ubahStatus(false),
          ),
          ChoiceChip(
            key: const Key('tagihan-sudah-dibayar'),
            label: Text.label(lunasLabel),
            selected: lihatLunas,
            onSelected: (_) => ubahStatus(true),
          ),
        ],
      ),
    );
  }

  Widget _buildTabHutang() {
    return _buildDaftarTagihan(
      _transaksiTagihan,
      kepala: [
        Container(
          key: const Key('total-hutang-piutang'),
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _warnaUtamaDashboard(context),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Expanded(
                child: Column(
                  children: [
                    const Text.label(
                      'Hutang',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _formatRupiah.format(_hitungTotal('hutang')),
                        style: TextStyle(
                          color: Colors.orangeAccent,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    const Text.label(
                      'Piutang',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _formatRupiah.format(_hitungTotal('piutang')),
                        style: TextStyle(
                          color: Colors.greenAccent,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        _buildGrafikPelunasan(),
        _buildPilihanStatusTagihan(
          lihatLunas: _lihatTagihanLunas,
          ubahStatus: (lunas) =>
              _perbaruiTampilan(() => _lihatTagihanLunas = lunas),
        ),
      ],
    );
  }
}
