part of '../aplikasi_keuangan.dart';

extension _DashboardHalamanUtama on _HalamanUtamaState {
  Widget _buildGrafikCard({
    required String judul,
    required String keterangan,
    required List<_ItemGrafik> data,
    required Animation<double> animasi,
    bool rataKanan = false,
    int? selisih,
  }) {
    final nilaiMaksimum = data.fold<int>(
      0,
      (terbesar, item) => item.nilai > terbesar ? item.nilai : terbesar,
    );

    Widget teksNominal(_ItemGrafik item) => Text(
      _formatRupiah.format(item.nilai),
      key: ValueKey('nominal-grafik-${item.label}'),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.end,
      style: const TextStyle(fontWeight: FontWeight.w600),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text.label(judul, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(keterangan, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 20),
            for (final item in data) ...[
              Row(
                children: [
                  Expanded(child: Text.label(item.label)),
                  const SizedBox(width: 8),
                  if (rataKanan)
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: teksNominal(item),
                      ),
                    )
                  else
                    Flexible(child: teksNominal(item)),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: AnimatedBuilder(
                  animation: animasi,
                  builder: (context, _) => LinearProgressIndicator(
                    value: nilaiMaksimum == 0
                        ? 0
                        : item.nilai / nilaiMaksimum * animasi.value,
                    minHeight: 12,
                    color: item.warna,
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (selisih != null) ...[
              const Divider(),
              Row(
                children: [
                  const Expanded(child: Text.label('Selisih')),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Text(
                        _formatRupiah.format(selisih),
                        key: const Key('selisih-grafik-bulan'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildGrafikLingkarArusKas({
    required List<Map<String, dynamic>> transaksi,
    required Animation<double> animasi,
  }) {
    final ringkasan = _ringkasanGrafikArusKas(transaksi);
    final totalArusKas = _totalGrafikArusKas(ringkasan);
    final porsi = ringkasan
        .map((item) => _porsiGrafikArusKas(item, totalArusKas))
        .toList();
    final warna = List<Color>.generate(
      ringkasan.length,
      (index) =>
          _HalamanUtamaState._warnaDiagram[index %
              _HalamanUtamaState._warnaDiagram.length],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final lebar = constraints.maxWidth;
        final radius = math.min(lebar * 0.235, 90.0);
        var sudutAwal = -math.pi / 2;
        final posisiDasar = <({int index, double sudut, bool kanan})>[];
        for (var index = 0; index < porsi.length; index++) {
          if (porsi[index] == 0) continue;
          final sudut = sudutAwal + porsi[index] * math.pi;
          posisiDasar.add((
            index: index,
            sudut: sudut,
            kanan: math.cos(sudut) >= 0,
          ));
          sudutAwal += porsi[index] * 2 * math.pi;
        }

        final kanan = posisiDasar.where((item) => item.kanan).toList()
          ..sort((a, b) => math.sin(a.sudut).compareTo(math.sin(b.sudut)));
        final kiri = posisiDasar.where((item) => !item.kanan).toList()
          ..sort((a, b) => math.sin(a.sudut).compareTo(math.sin(b.sudut)));
        final jumlahTerbanyak = math.max(kanan.length, kiri.length);
        final tinggi = math.max(2 * radius + 44, jumlahTerbanyak * 28.0 + 16);
        final posisi = <_PosisiKeteranganGrafik>[];
        for (final sisi in [kiri, kanan]) {
          var posisiSebelumnya = 0.0;
          for (var index = 0; index < sisi.length; index++) {
            final posisiIdeal =
                tinggi / 2 + math.sin(sisi[index].sudut) * (radius + 12);
            final posisiY = math
                .max(posisiIdeal, posisiSebelumnya + 28)
                .clamp(14.0, tinggi - 14 - (sisi.length - index - 1) * 28);
            posisiSebelumnya = posisiY;
            posisi.add(
              _PosisiKeteranganGrafik(
                index: sisi[index].index,
                sudut: sisi[index].sudut,
                kanan: sisi[index].kanan,
                posisiY: posisiY,
              ),
            );
          }
        }

        Widget keterangan(_PosisiKeteranganGrafik item) {
          final titik = Icon(
            Icons.circle,
            key: ValueKey('titik-grafik-${ringkasan[item.index].label}'),
            size: 6,
            color: warna[item.index],
          );
          final teks = Flexible(
            child: Text(
              ringkasan[item.index].label,
              key: ValueKey('grafik-keterangan-${ringkasan[item.index].label}'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11),
            ),
          );
          return Row(
            textDirection: ui.TextDirection.ltr,
            mainAxisAlignment: item.kanan
                ? MainAxisAlignment.start
                : MainAxisAlignment.end,
            children: item.kanan
                ? [titik, const SizedBox(width: 4), teks]
                : [teks, const SizedBox(width: 4), titik],
          );
        }

        return SizedBox(
          height: tinggi,
          child: Stack(
            children: [
              AnimatedBuilder(
                animation: animasi,
                builder: (context, _) => CustomPaint(
                  key: const Key('grafik-lingkar-arus-kas'),
                  size: Size(lebar, tinggi),
                  painter: _DiagramLingkarArusKasPainter(
                    porsi: porsi,
                    warna: warna,
                    adaTransaksi: totalArusKas > 0,
                    radius: radius,
                    warnaLatar: Theme.of(context).colorScheme.surface,
                    keterangan: posisi,
                    progres: animasi.value,
                  ),
                ),
              ),
              for (final item in posisi)
                Positioned(
                  left: item.kanan ? lebar / 2 + radius + 22 : 0,
                  right: item.kanan ? 0 : lebar / 2 + radius + 22,
                  top: item.posisiY - 14,
                  height: 28,
                  child: FadeTransition(
                    opacity: animasi,
                    child: keterangan(item),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  List<_RingkasanArusKas> _ringkasanGrafikArusKas(
    List<Map<String, dynamic>> transaksi,
  ) {
    final pemasukan = transaksi
        .where((item) => item['jenis'] == 'pemasukan')
        .toList();
    final pengeluaran = transaksi
        .where((item) => item['jenis'] == 'pengeluaran')
        .toList();
    return <_RingkasanArusKas>[
      if (transaksi.isNotEmpty)
        _RingkasanArusKas(
          label: 'Sisa saldo',
          jumlahTransaksi: pemasukan.length,
          total: _hitungArusKas(pemasukan) - _hitungArusKas(pengeluaran),
        ),
      ..._kelompokkanArusKas(pengeluaran, 'kategori', 'Tanpa kategori'),
    ]..sort((a, b) => b.total.compareTo(a.total));
  }

  int _totalGrafikArusKas(List<_RingkasanArusKas> ringkasan) =>
      ringkasan.fold(0, (total, item) => total + math.max(0, item.total));

  double _porsiGrafikArusKas(_RingkasanArusKas item, int total) =>
      total == 0 ? 0 : math.max(0, item.total) / total;

  Widget _buildDaftarTransaksiBulan({
    required List<Map<String, dynamic>> transaksi,
  }) {
    final ringkasan = _ringkasanGrafikArusKas(transaksi);
    final totalNominal = _totalGrafikArusKas(ringkasan);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (ringkasan.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text.label(
              'Belum ada transaksi pemasukan atau pengeluaran pada periode ini.',
              textAlign: TextAlign.center,
            ),
          )
        else
          for (var index = 0; index < ringkasan.length; index++) ...[
            Padding(
              key: ValueKey('ringkasan-arus-kas-${ringkasan[index].label}'),
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    key: ValueKey('persentase-badge-${ringkasan[index].label}'),
                    width: 42,
                    height: 22,
                    alignment: Alignment.center,
                    color:
                        _HalamanUtamaState._warnaDiagram[index %
                            _HalamanUtamaState._warnaDiagram.length],
                    child: Text(
                      _formatPersen(
                        _porsiGrafikArusKas(ringkasan[index], totalNominal),
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _teksMaksimalKarakter(ringkasan[index].label, 20),
                      key: ValueKey('label-ringkasan-bulan-$index'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _teksMaksimalKarakter(
                      _formatNominalRingkasan(ringkasan[index].total),
                      10,
                    ),
                    key: ValueKey('nominal-ringkasan-bulan-$index'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ],
      ],
    );
  }

  Widget _buildKontenDashboardBulan({
    required String labelPeriode,
    required int totalMasuk,
    required int totalKeluar,
    required List<Map<String, dynamic>> transaksi,
    required Animation<double> animasi,
    bool tampilSelisih = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          labelPeriode,
          key: const Key('label-periode-bulan'),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        _buildGrafikLingkarArusKas(transaksi: transaksi, animasi: animasi),
        const SizedBox(height: 8),
        KeyedSubtree(
          key: const Key('grafik-total-bulan'),
          child: _buildGrafikCard(
            judul: 'Pemasukan & Pengeluaran',
            animasi: animasi,
            keterangan: 'Perbandingan arus kas selama $labelPeriode',
            rataKanan: tampilSelisih,
            selisih: tampilSelisih ? totalMasuk - totalKeluar : null,
            data: [
              _ItemGrafik('Pemasukan', totalMasuk, Colors.green.shade600),
              _ItemGrafik('Pengeluaran', totalKeluar, Colors.deepOrange),
            ],
          ),
        ),
        const SizedBox(height: 4),
        _buildDaftarTransaksiBulan(transaksi: transaksi),
      ],
    );
  }

  Widget _buildDashboard({
    required int totalMasuk,
    required int totalKeluar,
    required int sisaSaldo,
    required int totalHutang,
    required int totalPiutang,
    required List<Map<String, dynamic>> transaksiPemasukan,
    required List<Map<String, dynamic>> transaksiPengeluaran,
    required Animation<double> animasi,
  }) {
    final transaksiKas = [...transaksiPemasukan, ...transaksiPengeluaran];
    final pemilihPeriode = SegmentedButton<_ModePeriodeLaporan>(
      key: const Key('pemilih-mode-periode'),
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(
          value: _ModePeriodeLaporan.bulanan,
          label: Text.label('Realtime'),
        ),
        ButtonSegment(
          value: _ModePeriodeLaporan.tahunan,
          label: Text.label('Tahunan'),
        ),
        ButtonSegment(
          value: _ModePeriodeLaporan.kustom,
          label: Text.label('Custom'),
        ),
      ],
      selected: {_modePeriode},
      onSelectionChanged: (pilihan) {
        _perbaruiTampilan(() => _ubahModePeriode(pilihan.first));
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: pemilihPeriode,
        ),
        Expanded(
          child: SingleChildScrollView(
            key: const Key('isi-dashboard-scroll'),
            controller: _scrollDashboard,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_modePeriode == _ModePeriodeLaporan.bulanan) ...[
                  _buildKontenDashboardBulan(
                    labelPeriode: _labelPeriode,
                    totalMasuk: totalMasuk,
                    totalKeluar: totalKeluar,
                    transaksi: transaksiKas,
                    animasi: animasi,
                    tampilSelisih: true,
                  ),
                ] else ...[
                  OutlinedButton.icon(
                    key: const Key('pilih-periode-laporan'),
                    onPressed: _pilihTanggalPeriode,
                    icon: Icon(
                      Icons.edit_calendar,
                      color: _warnaIkon(context, Colors.blue),
                    ),
                    label: Text(_labelPeriode),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    color: Colors.teal.shade700,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: SizedBox(
                        key: const Key('area-saldo-bersih-periode'),
                        width: double.infinity,
                        child: Column(
                          children: [
                            const Icon(
                              Icons.account_balance_wallet_outlined,
                              key: Key('ikon-saldo-bersih-periode'),
                              color: Colors.white,
                              size: 36,
                            ),
                            const SizedBox(height: 8),
                            const Text.label(
                              'Saldo Bersih Periode',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white70),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _formatRupiah.format(sisaSaldo),
                              key: const Key('saldo-bersih-periode'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildGrafikCard(
                    judul: 'Pemasukan & Pengeluaran',
                    animasi: animasi,
                    keterangan: 'Perbandingan arus kas selama $_labelPeriode',
                    rataKanan: _modePeriode == _ModePeriodeLaporan.tahunan,
                    data: [
                      _ItemGrafik(
                        'Pemasukan',
                        totalMasuk,
                        Colors.green.shade600,
                      ),
                      _ItemGrafik(
                        'Pengeluaran',
                        totalKeluar,
                        Colors.deepOrange,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _buildGrafikCard(
                    judul: 'Posisi Hutang & Piutang',
                    animasi: animasi,
                    keterangan: 'Saldo tersisa pada akhir $_labelPeriode',
                    rataKanan: _modePeriode == _ModePeriodeLaporan.tahunan,
                    data: [
                      _ItemGrafik(
                        'Hutang',
                        totalHutang,
                        Colors.orange.shade700,
                      ),
                      _ItemGrafik(
                        'Piutang',
                        totalPiutang,
                        Colors.teal.shade600,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_modePeriode == _ModePeriodeLaporan.tahunan) ...[
                    _buildRingkasanTahunan(_tahunTerpilih),
                    const SizedBox(height: 8),
                  ],
                  if (_modePeriode == _ModePeriodeLaporan.kustom) ...[
                    _buildDropdownTransaksi(
                      jenis: 'pemasukan',
                      transaksi: transaksiPemasukan,
                    ),
                    const SizedBox(height: 8),
                    _buildDropdownTransaksi(
                      jenis: 'pengeluaran',
                      transaksi: transaksiPengeluaran,
                    ),
                    const SizedBox(height: 8),
                    _buildPengeluaranTerbesarCard(transaksiPengeluaran),
                  ],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPengeluaranTerbesarCard(List<Map<String, dynamic>> pengeluaran) {
    final totalPengeluaran = _hitungArusKas(pengeluaran);
    final perKategori = _kelompokkanArusKas(
      pengeluaran,
      'kategori',
      'Tanpa kategori',
    );
    return Card(
      child: ExpansionTile(
        key: const Key('pengeluaran-terbesar-dropdown'),
        visualDensity: VisualDensity.compact,
        leading: Icon(
          Icons.receipt_long,
          color: _warnaIkon(context, Colors.deepOrange),
        ),
        title: Text.label(
          'Pengeluaran Terbesar',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (pengeluaran.isEmpty)
                  const Text.label('Belum ada pengeluaran pada bulan ini.')
                else ...[
                  Text.label(
                    'Berdasarkan Kategori',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  for (final ringkasan in perKategori)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      visualDensity: VisualDensity.compact,
                      horizontalTitleGap: 8,
                      minLeadingWidth: 0,
                      key: ValueKey(
                        'pengeluaran-terbesar-kategori-${ringkasan.label}',
                      ),
                      leading: Container(
                        key: ValueKey(
                          'persentase-pengeluaran-kategori-${ringkasan.label}',
                        ),
                        width: 42,
                        height: 22,
                        alignment: Alignment.center,
                        color: Colors.deepOrange,
                        child: Text(
                          _formatPersen(
                            totalPengeluaran == 0
                                ? 0
                                : ringkasan.total / totalPengeluaran,
                          ),
                          key: ValueKey(
                            'nilai-persentase-pengeluaran-kategori-${ringkasan.label}',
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
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
