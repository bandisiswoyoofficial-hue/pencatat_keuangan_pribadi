part of '../aplikasi_keuangan.dart';

extension _DetailRekapHalamanUtama on _HalamanUtamaState {
  void _bukaDetailRekap(DateTime bulan) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => ListenableBuilder(
          listenable: _versiData,
          builder: (context, _) => _buildDetailRekap(bulan),
        ),
      ),
    );
  }

  Widget _buildDetailRekap(DateTime bulan) {
    final awal = DateTime(bulan.year, bulan.month);
    final akhir = DateTime(bulan.year, bulan.month + 1);
    final transaksi = _transaksiDalamRentang(awal, akhir);
    final pemasukan = _transaksiArusKasPeriode(transaksi, 'pemasukan');
    final pengeluaran = _transaksiArusKasPeriode(transaksi, 'pengeluaran');
    final totalMasuk = _hitungArusKas(pemasukan);
    final totalKeluar = _hitungArusKas(pengeluaran);
    final warna = Theme.of(context).colorScheme;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        key: const Key('halaman-detail-rekap'),
        backgroundColor: warna.surfaceContainerLow,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: warna.primaryContainer,
          foregroundColor: warna.onPrimaryContainer,
          title: judulAppBarBerikon(
            Icons.analytics_outlined,
            const Text.label('Detail Rekap'),
          ),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: warna.onPrimaryContainer,
            unselectedLabelColor: warna.onPrimaryContainer,
            labelStyle: const TextStyle(fontWeight: FontWeight.bold),
            indicatorColor: warna.primary,
            tabs: const [
              Tab(key: Key('tab-rekap-grafik'), child: Text.label('Grafik')),
              Tab(
                key: Key('tab-rekap-kategori'),
                child: Text.label('Kategori'),
              ),
              Tab(
                key: Key('tab-rekap-judul'),
                child: Text.label('Judul/Keterangan'),
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _AnimasiGrafik(
              tabIndex: 0,
              data: _dataAnimasiGrafik(transaksi),
              builder: (context, animasi) => SingleChildScrollView(
                key: const Key('rekap-grafik'),
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                child: _buildKontenDashboardBulan(
                  labelPeriode: _formatLabelPeriodeBulan(bulan),
                  totalMasuk: totalMasuk,
                  totalKeluar: totalKeluar,
                  transaksi: [...pemasukan, ...pengeluaran],
                  animasi: animasi,
                ),
              ),
            ),
            _AnimasiGrafik(
              tabIndex: 1,
              data: _dataAnimasiGrafik(transaksi),
              builder: (context, animasi) => _buildRincianRekap(
                kolom: 'kategori',
                pemasukan: pemasukan,
                pengeluaran: pengeluaran,
                animasi: animasi,
              ),
            ),
            _AnimasiGrafik(
              tabIndex: 2,
              data: _dataAnimasiGrafik(transaksi),
              builder: (context, animasi) => _buildRincianRekap(
                kolom: 'judul',
                pemasukan: pemasukan,
                pengeluaran: pengeluaran,
                animasi: animasi,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRincianRekap({
    required String kolom,
    required List<Map<String, dynamic>> pemasukan,
    required List<Map<String, dynamic>> pengeluaran,
    required Animation<double> animasi,
  }) {
    final totalMasuk = _hitungArusKas(pemasukan);
    final totalKeluar = _hitungArusKas(pengeluaran);
    final hariPemasukan = _jumlahHariTransaksi(pemasukan);
    final hariPengeluaran = _jumlahHariTransaksi(pengeluaran);
    final kategori = kolom == 'kategori';
    final labelKosong = kategori ? 'Tanpa kategori' : 'Tanpa keterangan';
    return SingleChildScrollView(
      key: ValueKey('rekap-$kolom'),
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _panelJumlahRekap(
                    label: 'Pemasukan',
                    total: totalMasuk,
                    jumlahHari: hariPemasukan,
                    kunci: '$kolom-pemasukan',
                    warna: Colors.green,
                    ikon: Icons.south_west_rounded,
                  ),
                  const SizedBox(height: 2),
                  _panelJumlahRekap(
                    label: 'Pengeluaran',
                    total: totalKeluar,
                    jumlahHari: hariPengeluaran,
                    kunci: '$kolom-pengeluaran',
                    warna: Colors.deepOrange,
                    ikon: Icons.north_east_rounded,
                  ),
                  const SizedBox(height: 2),
                  _panelJumlahRekap(
                    label: 'Selisih',
                    total: totalMasuk - totalKeluar,
                    kunci: '$kolom-selisih',
                    warna: Colors.purple,
                    ikon: Icons.balance_rounded,
                  ),
                ],
              ),
            ),
          ),
          _daftarKelompokRekap(
            judul: kategori
                ? 'Rincian Pemasukan per Kategori'
                : 'Rincian Pemasukan per Judul/Keterangan',
            jenis: 'pemasukan',
            kolom: kolom,
            kelompok: _kelompokkanArusKas(pemasukan, kolom, labelKosong),
            labelKosong: labelKosong,
            animasi: animasi,
          ),
          _daftarKelompokRekap(
            judul: kategori
                ? 'Rincian Pengeluaran per Kategori'
                : 'Rincian Pengeluaran per Judul/Keterangan',
            jenis: 'pengeluaran',
            kolom: kolom,
            kelompok: _kelompokkanArusKas(pengeluaran, kolom, labelKosong),
            labelKosong: labelKosong,
            animasi: animasi,
          ),
        ],
      ),
    );
  }

  int _jumlahHariTransaksi(List<Map<String, dynamic>> transaksi) => transaksi
      .map((item) => _parseTanggal(item['tanggal'])!.day)
      .toSet()
      .length;

  Color _warnaRekap(MaterialColor warna) =>
      Theme.of(context).brightness == Brightness.dark
      ? warna.shade200
      : warna.shade900;

  Color _latarRekap(MaterialColor warna) =>
      Theme.of(context).brightness == Brightness.dark
      ? Color.alphaBlend(
          warna.shade900.withValues(alpha: 0.3),
          Theme.of(context).colorScheme.surface,
        )
      : warna.shade50;

  Widget _panelJumlahRekap({
    required String label,
    required int total,
    required String kunci,
    required MaterialColor warna,
    required IconData ikon,
    int? jumlahHari,
  }) {
    final warnaTeks = _warnaRekap(warna);
    return Container(
      key: ValueKey('rekap-panel-$kunci'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: _latarRekap(warna),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(ikon, size: 20, color: warnaTeks),
              const SizedBox(width: 8),
              Expanded(
                child: Text.label(
                  label,
                  style: TextStyle(
                    color: warnaTeks,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    _formatRupiah.format(total),
                    key: ValueKey('rekap-total-$kunci'),
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      color: warnaTeks,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (jumlahHari != null) ...[
            const SizedBox(height: 1),
            _rataRataRekap(total, jumlahHari, kunci),
          ],
        ],
      ),
    );
  }

  Widget _rataRataRekap(int total, int jumlahHari, String jenis) {
    return Padding(
      padding: const EdgeInsets.only(left: 28),
      child: Row(
        children: [
          Expanded(child: Text.label('Rata-rata per hari')),
          const SizedBox(width: 8),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                _formatRupiah.format(jumlahHari == 0 ? 0 : total / jumlahHari),
                key: ValueKey('rekap-rata-rata-$jenis'),
                textAlign: TextAlign.end,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _daftarKelompokRekap({
    required String judul,
    required String jenis,
    required String kolom,
    required List<_RingkasanArusKas> kelompok,
    required String labelKosong,
    required Animation<double> animasi,
  }) {
    final terbesar = kelompok.fold<int>(
      0,
      (nilai, item) => math.max(nilai, item.total),
    );
    final palet = jenis == 'pemasukan' ? Colors.green : Colors.deepOrange;
    final warna = _warnaRekap(palet);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: _latarRekap(palet),
                  child: Icon(
                    jenis == 'pemasukan'
                        ? Icons.south_west_rounded
                        : Icons.north_east_rounded,
                    color: warna,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text.label(
                    judul,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(color: warna, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            if (kelompok.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text.label('Belum ada data.'),
              )
            else
              for (final item in kelompok)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      key: ValueKey('rekap-$kolom-$jenis-${item.label}'),
                      padding: const EdgeInsets.fromLTRB(0, 2, 12, 2),
                      child: Row(
                        children: [
                          Expanded(
                            child: item.label == labelKosong
                                ? Text.label(labelKosong)
                                : Text(item.label),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: Text(
                                _formatRupiah.format(item.total),
                                textAlign: TextAlign.end,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: AnimatedBuilder(
                        animation: animasi,
                        builder: (context, _) => LinearProgressIndicator(
                          key: ValueKey(
                            'grafik-bar-$kolom-$jenis-${item.label}',
                          ),
                          value: terbesar == 0
                              ? 0
                              : (item.total / terbesar).clamp(0.0, 1.0) *
                                    animasi.value,
                          minHeight: 8,
                          color: warna,
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          semanticsLabel: item.label == labelKosong
                              ? teksLokal(context, labelKosong)
                              : item.label,
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                  ],
                ),
          ],
        ),
      ),
    );
  }
}
