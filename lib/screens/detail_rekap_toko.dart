part of 'aplikasi_keuangan.dart';

class _HalamanDetailRekapToko extends StatefulWidget {
  const _HalamanDetailRekapToko({required this.penjualan});

  final List<Map<String, dynamic>> penjualan;

  @override
  State<_HalamanDetailRekapToko> createState() =>
      _HalamanDetailRekapTokoState();
}

class _TotalRekapToko {
  int omzet = 0;
  int modal = 0;
  int lunas = 0;
  int kasbon = 0;
  int jumlah = 0;

  int get laba => omzet - modal;

  void tambah(Map<String, dynamic> item) {
    final jual = item['harga_jual'] as int;
    omzet += jual;
    modal += item['harga_modal'] as int;
    if (item['status_lunas'] == 1) {
      lunas += jual;
    } else {
      kasbon += jual;
    }
    jumlah++;
  }
}

class _ProdukRekapToko {
  _ProdukRekapToko(this.nama);

  final String nama;
  final total = _TotalRekapToko();
  int jumlahTerjual = 0;
}

class _HalamanDetailRekapTokoState extends State<_HalamanDetailRekapToko> {
  final _formatRupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  _ModePeriodeLaporan _mode = _ModePeriodeLaporan.bulanan;
  DateTime _bulan = DateTime(DateTime.now().year, DateTime.now().month);
  int _tahun = DateTime.now().year;
  late DateTimeRange _rentang = DateTimeRange(
    start: DateTime(DateTime.now().year, DateTime.now().month),
    end: DateTime.now(),
  );

  DateTime get _awal => switch (_mode) {
    _ModePeriodeLaporan.bulanan => DateTime(_bulan.year, _bulan.month),
    _ModePeriodeLaporan.tahunan => DateTime(_tahun),
    _ModePeriodeLaporan.kustom => DateTime(
      _rentang.start.year,
      _rentang.start.month,
      _rentang.start.day,
    ),
  };

  DateTime get _akhirEksklusif => switch (_mode) {
    _ModePeriodeLaporan.bulanan => DateTime(_bulan.year, _bulan.month + 1),
    _ModePeriodeLaporan.tahunan => DateTime(_tahun + 1),
    _ModePeriodeLaporan.kustom => DateTime(
      _rentang.end.year,
      _rentang.end.month,
      _rentang.end.day + 1,
    ),
  };

  String get _labelPeriode {
    final locale = Localizations.localeOf(context).languageCode;
    if (_mode == _ModePeriodeLaporan.bulanan) {
      return DateFormat('MMMM yyyy', locale).format(_bulan);
    }
    if (_mode == _ModePeriodeLaporan.tahunan) return '$_tahun';
    final format = DateFormat('dd MMM yyyy', locale);
    return '${format.format(_rentang.start)} – ${format.format(_rentang.end)}';
  }

  Future<void> _pilihPeriode() async {
    if (_mode == _ModePeriodeLaporan.kustom) {
      final pilihan = await showDateRangePicker(
        context: context,
        initialDateRange: _rentang,
        firstDate: DateTime(1900),
        lastDate: DateTime(2100, 12, 31),
        helpText: teksLokal(context, 'PILIH RENTANG TANGGAL'),
      );
      if (pilihan != null && mounted) setState(() => _rentang = pilihan);
      return;
    }
    final pilihan = await showDatePicker(
      context: context,
      initialDate: _mode == _ModePeriodeLaporan.bulanan
          ? _bulan
          : DateTime(_tahun),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100, 12, 31),
      initialDatePickerMode: _mode == _ModePeriodeLaporan.tahunan
          ? DatePickerMode.year
          : DatePickerMode.day,
    );
    if (pilihan == null || !mounted) return;
    setState(() {
      if (_mode == _ModePeriodeLaporan.bulanan) {
        _bulan = DateTime(pilihan.year, pilihan.month);
      } else {
        _tahun = pilihan.year;
      }
    });
  }

  void _geserPeriode(int arah) {
    setState(() {
      if (_mode == _ModePeriodeLaporan.bulanan) {
        _bulan = DateTime(_bulan.year, _bulan.month + arah);
      } else {
        _tahun += arah;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final total = _TotalRekapToko();
    final hariAktif = <DateTime>{};
    final periode = <DateTime, _TotalRekapToko>{};
    final produk = <String, _ProdukRekapToko>{};
    final dataAnimasi = <Object?>[];
    for (final item in widget.penjualan) {
      final tanggal = parseTanggalTransaksi(item['tanggal']);
      if (tanggal == null ||
          tanggal.isBefore(_awal) ||
          !tanggal.isBefore(_akhirEksklusif)) {
        continue;
      }
      total.tambah(item);
      final hari = DateTime(tanggal.year, tanggal.month, tanggal.day);
      hariAktif.add(hari);
      final kunciPeriode = _mode == _ModePeriodeLaporan.tahunan
          ? DateTime(tanggal.year, tanggal.month)
          : hari;
      periode.putIfAbsent(kunciPeriode, _TotalRekapToko.new).tambah(item);
      final nama = (item['produk'] as String).trim();
      final ringkasanProduk = produk.putIfAbsent(
        kunciNamaTagihan(nama),
        () => _ProdukRekapToko(nama),
      );
      ringkasanProduk.total.tambah(item);
      ringkasanProduk.jumlahTerjual += item['qty'] as int;
      dataAnimasi.addAll([
        item['tanggal'],
        item['produk'],
        item['harga_jual'],
        item['harga_modal'],
        item['qty'],
      ]);
    }
    final urutanPeriode = periode.keys.toList()..sort();
    final urutanProduk = produk.values.toList()
      ..sort((a, b) {
        final jumlah = b.jumlahTerjual.compareTo(a.jumlahTerjual);
        if (jumlah != 0) return jumlah;
        final laba = b.total.laba.compareTo(a.total.laba);
        if (laba != 0) return laba;
        return kunciNamaTagihan(a.nama).compareTo(kunciNamaTagihan(b.nama));
      });
    final warna = Theme.of(context).colorScheme;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        key: const Key('halaman-rekap-toko'),
        backgroundColor: warna.surfaceContainerLow,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: warna.primaryContainer,
          foregroundColor: warna.onPrimaryContainer,
          title: judulAppBarBerikon(
            Icons.analytics_outlined,
            const Text.label('Detail Rekap Toko'),
          ),
          bottom: TabBar(
            labelColor: warna.onPrimaryContainer,
            unselectedLabelColor: warna.onPrimaryContainer,
            indicatorColor: warna.primary,
            tabs: const [
              Tab(key: Key('tab-grafik-toko'), child: Text.label('Grafik')),
              Tab(key: Key('tab-produk-toko'), child: Text.label('Produk')),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _AnimasiGrafik(
              tabIndex: 0,
              data: [_mode, ...dataAnimasi],
              builder: (context, animasi) => _konten(
                total,
                _grafik(
                  periode,
                  urutanPeriode,
                  hariAktif.length,
                  total,
                  animasi,
                ),
              ),
            ),
            _AnimasiGrafik(
              tabIndex: 1,
              data: [_mode, ...dataAnimasi],
              builder: (context, animasi) =>
                  _konten(total, _peringkatProduk(urutanProduk, animasi)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _konten(_TotalRekapToko total, Widget visualisasi) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButton<_ModePeriodeLaporan>(
            key: const Key('mode-rekap-toko'),
            value: _mode,
            isExpanded: true,
            items: const [
              DropdownMenuItem(
                value: _ModePeriodeLaporan.bulanan,
                child: Text.label('Bulanan'),
              ),
              DropdownMenuItem(
                value: _ModePeriodeLaporan.tahunan,
                child: Text.label('Tahunan'),
              ),
              DropdownMenuItem(
                value: _ModePeriodeLaporan.kustom,
                child: Text.label('Custom Rentang Tanggal'),
              ),
            ],
            onChanged: (mode) {
              if (mode != null) setState(() => _mode = mode);
            },
          ),
          Row(
            children: [
              if (_mode != _ModePeriodeLaporan.kustom)
                IconButton(
                  key: const Key('rekap-toko-periode-sebelumnya'),
                  tooltip: teksLokal(context, 'Periode sebelumnya'),
                  onPressed:
                      _awal.year == 1900 &&
                          (_mode == _ModePeriodeLaporan.tahunan ||
                              _bulan.month == 1)
                      ? null
                      : () => _geserPeriode(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('pilih-periode-rekap-toko'),
                  onPressed: _pilihPeriode,
                  icon: const Icon(Icons.edit_calendar),
                  label: Text(_labelPeriode, textAlign: TextAlign.center),
                ),
              ),
              if (_mode != _ModePeriodeLaporan.kustom)
                IconButton(
                  key: const Key('rekap-toko-periode-berikutnya'),
                  tooltip: teksLokal(context, 'Periode berikutnya'),
                  onPressed:
                      _awal.year == 2100 &&
                          (_mode == _ModePeriodeLaporan.tahunan ||
                              _bulan.month == 12)
                      ? null
                      : () => _geserPeriode(1),
                  icon: const Icon(Icons.chevron_right),
                ),
            ],
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _barisNilai(
                    'Total Omzet',
                    _formatRupiah.format(total.omzet),
                    'omzet',
                  ),
                  _barisNilai(
                    'Total Modal',
                    _formatRupiah.format(total.modal),
                    'modal',
                  ),
                  _barisNilai(
                    'Laba Bersih',
                    _formatRupiah.format(total.laba),
                    'laba',
                  ),
                  _barisNilai('Jumlah transaksi', '${total.jumlah}', 'jumlah'),
                  const Divider(),
                  Text.label(
                    'Status saat penjualan',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  _barisNilai(
                    'Lunas',
                    _formatRupiah.format(total.lunas),
                    'lunas',
                  ),
                  _barisNilai(
                    'Kasbon',
                    _formatRupiah.format(total.kasbon),
                    'kasbon',
                  ),
                ],
              ),
            ),
          ),
          visualisasi,
        ],
      ),
    );
  }

  Widget _barisNilai(String label, String nilai, String kunci) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text.label(label)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              nilai,
              key: ValueKey('rekap-toko-$kunci'),
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _grafik(
    Map<DateTime, _TotalRekapToko> periode,
    List<DateTime> urutan,
    int hariAktif,
    _TotalRekapToko total,
    Animation<double> animasi,
  ) {
    final terbesar = periode.values.fold<int>(
      0,
      (maks, nilai) => math.max(
        maks,
        math.max(nilai.omzet, math.max(nilai.modal, nilai.laba.abs())),
      ),
    );
    final locale = Localizations.localeOf(context).languageCode;
    final format = DateFormat(
      _mode == _ModePeriodeLaporan.tahunan ? 'MMM yyyy' : 'dd MMM yyyy',
      locale,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text.label(
              _mode == _ModePeriodeLaporan.tahunan
                  ? 'Perbandingan per bulan'
                  : 'Perbandingan per hari aktif',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            _barisNilai(
              'Rata-rata laba per hari aktif',
              _formatRupiah.format(hariAktif == 0 ? 0 : total.laba / hariAktif),
              'rata-laba',
            ),
            if (urutan.isEmpty) const Text.label('Belum ada data.'),
            for (final tanggal in urutan) ...[
              const Divider(),
              Text(
                format.format(tanggal),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              for (final item in [
                _ItemGrafik(
                  'Omzet',
                  periode[tanggal]!.omzet,
                  _warnaPemasukan(context),
                ),
                _ItemGrafik(
                  'Total Modal',
                  periode[tanggal]!.modal,
                  _warnaPengeluaran(context),
                ),
                _ItemGrafik(
                  'Laba Bersih',
                  periode[tanggal]!.laba,
                  _warnaLaba(periode[tanggal]!.laba),
                ),
              ]) ...[
                _barisNilai(
                  item.label,
                  _formatRupiah.format(item.nilai),
                  'grafik-${tanggal.toIso8601String()}-${item.label}',
                ),
                _batang(item.nilai.abs(), terbesar, item.warna, animasi),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Color _warnaLaba(int laba) =>
      laba < 0 ? _warnaPengeluaran(context) : _warnaPiutang(context);

  Widget _peringkatProduk(
    List<_ProdukRekapToko> produk,
    Animation<double> animasi,
  ) {
    final terbesar = produk.isEmpty ? 0 : produk.first.jumlahTerjual;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text.label(
              'Peringkat produk',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (produk.isEmpty) const Text.label('Belum ada data.'),
            for (var index = 0; index < produk.length; index++) ...[
              const Divider(),
              Column(
                key: ValueKey('peringkat-produk-$index'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${index + 1}. ${produk[index].nama}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  _barisNilai(
                    'Jumlah terjual',
                    '${produk[index].jumlahTerjual}',
                    'produk-$index-jumlah',
                  ),
                  _barisNilai(
                    'Laba Bersih',
                    _formatRupiah.format(produk[index].total.laba),
                    'produk-$index-laba',
                  ),
                  _batang(
                    produk[index].jumlahTerjual,
                    terbesar,
                    _warnaPiutang(context),
                    animasi,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _batang(
    int nilai,
    int maksimum,
    Color warna,
    Animation<double> animasi,
  ) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: AnimatedBuilder(
        animation: animasi,
        builder: (context, _) => LinearProgressIndicator(
          value: maksimum == 0 ? 0 : nilai / maksimum * animasi.value,
          minHeight: 8,
          color: warna,
          backgroundColor: Theme.of(context)
              .colorScheme
              .surfaceContainerHighest,
        ),
      ),
    );
  }
}
