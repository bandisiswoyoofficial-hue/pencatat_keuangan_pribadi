part of 'aplikasi_keuangan.dart';

enum _AksiCicilan { ubah, hapus }

class _HalamanDetailHutangPiutang extends StatefulWidget {
  const _HalamanDetailHutangPiutang({
    required this.item,
    required this.rekening,
    required this.sisaTagihan,
    required this.jadwal,
    required this.ambilRiwayat,
    required this.ubahPembayaran,
    required this.hapusPembayaran,
    required this.aturJadwal,
  });

  final Map<String, dynamic> item;
  final List<Map<String, dynamic>> rekening;
  final int sisaTagihan;
  final List<Map<String, dynamic>> jadwal;
  final Future<List<Map<String, dynamic>>> Function(int transaksiId)
  ambilRiwayat;
  final Future<void> Function(int id, int nominal, DateTime tanggal)
  ubahPembayaran;
  final Future<void> Function(int id) hapusPembayaran;
  final Future<void> Function(
    int id,
    bool sudahDibayar,
    int pengaruhiSaldo,
    int? rekeningId,
    String? buktiPembayaran,
  )
  aturJadwal;

  @override
  State<_HalamanDetailHutangPiutang> createState() =>
      _HalamanDetailHutangPiutangState();
}

class _HalamanDetailHutangPiutangState
    extends State<_HalamanDetailHutangPiutang> {
  late int _totalTerbayar;
  late int _sisaTagihan;
  late Future<List<Map<String, dynamic>>> _riwayatPembayaran;
  var _sedangMenyimpan = false;
  var _pengaruhiSaldo = true;
  int? _rekeningTerpilih;
  String? _pesanError;

  int get _nominalAwal => widget.item['nominal'] as int;
  int get _bungaAwal => widget.item['bunga_cicilan'] as int? ?? 0;
  int get _totalTagihanAwal => _nominalAwal + _bungaAwal;
  int get _transaksiId => widget.item['id'] as int;
  Future<List<Map<String, dynamic>>> _muatRiwayat() {
    if (widget.jadwal.isEmpty) return Future.value([]);
    final future = widget.ambilRiwayat(_transaksiId);
    // FutureBuilder displays errors once the next frame attaches its listener.
    future.ignore();
    return future;
  }

  String get _namaOrang {
    final nama = widget.item['nama_orang']?.toString().trim() ?? '';
    return nama.isEmpty ? 'Belum dicatat' : nama;
  }

  final NumberFormat _formatRupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _totalTerbayar = widget.item['total_terbayar'] as int? ?? 0;
    _sisaTagihan = widget.sisaTagihan;
    final rekeningTagihan = widget.item['rekening_id'];
    _rekeningTerpilih =
        widget.rekening.any((rekening) => rekening['id'] == rekeningTagihan)
        ? rekeningTagihan as int
        : widget.rekening.firstOrNull?['id'] as int?;
    _riwayatPembayaran = _muatRiwayat();
  }

  @override
  void didUpdateWidget(covariant _HalamanDetailHutangPiutang oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_sedangMenyimpan) {
      _totalTerbayar = widget.item['total_terbayar'] as int? ?? 0;
      _sisaTagihan = widget.sisaTagihan;
    }
  }

  Future<void> _aturJadwal(Map<String, dynamic> item, bool sudahDibayar) async {
    if (_sedangMenyimpan) return;
    if (sudahDibayar && !_validasiRekening()) return;
    setState(() {
      _sedangMenyimpan = true;
      _pesanError = null;
    });
    try {
      final konfirmasi = await _konfirmasiPembayaran(
        context,
        pertanyaan: sudahDibayar
            ? 'Apakah Anda yakin cicilan ini telah dibayar?'
            : 'Batalkan pembayaran cicilan ini? Bukti pembayarannya juga akan dihapus.',
        batalkan: !sudahDibayar,
      );
      if (konfirmasi == null || !mounted) return;
      await widget.aturJadwal(
        item['id'] as int,
        sudahDibayar,
        sudahDibayar && _pengaruhiSaldo ? 1 : 0,
        sudahDibayar && _pengaruhiSaldo ? _rekeningTerpilih : null,
        konfirmasi.bukti,
      );
      if (!mounted) return;
      setState(() {
        final nominal = item['nominal'] as int;
        _totalTerbayar += sudahDibayar ? nominal : -nominal;
        _sisaTagihan = _totalTagihanAwal > _totalTerbayar
            ? _totalTagihanAwal - _totalTerbayar
            : 0;
        _riwayatPembayaran = _muatRiwayat();
      });
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _pesanError = error.message.toString());
    } on StateError catch (error) {
      if (mounted) setState(() => _pesanError = error.message.toString());
    } on DatabaseException {
      if (mounted) {
        setState(() => _pesanError = 'Cicilan gagal diperbarui. Coba lagi.');
      }
    } on PlatformException {
      if (mounted) {
        setState(() => _pesanError = 'Cicilan gagal diperbarui. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _sedangMenyimpan = false);
    }
  }

  bool _validasiRekening() {
    if (!_pengaruhiSaldo ||
        widget.rekening.any(
          (rekening) => rekening['id'] == _rekeningTerpilih,
        )) {
      return true;
    }
    setState(
      () => _pesanError = teksLokal(context, 'Pilih rekening yang valid.'),
    );
    return false;
  }

  Future<void> _ubahCicilan(Map<String, dynamic> item) async {
    var nominalInput = item['nominal'].toString();
    var tanggal =
        DateTime.tryParse(item['tanggal']?.toString() ?? '') ?? DateTime.now();
    String? error;
    final hasil = await showDialog<(int, DateTime)>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text.label('Ubah cicilan'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                key: const Key('ubah-nominal-cicilan'),
                initialValue: nominalInput,
                onChanged: (value) => nominalInput = value,
                keyboardType: TextInputType.number,
                inputFormatters: const [_PemformatNominalInput()],
                decoration: InputDecoration(
                  labelText: teksLokal(context, 'Nominal cicilan (Rp)'),
                  errorText: error == null ? null : teksLokal(context, error!),
                ),
              ),
              OutlinedButton.icon(
                key: const Key('ubah-tanggal-cicilan'),
                onPressed: () async {
                  final now = DateTime.now();
                  final awal = DateTime(1900);
                  final dipilih = await showDatePicker(
                    context: context,
                    initialDate: tanggal.isAfter(now)
                        ? now
                        : tanggal.isBefore(awal)
                        ? awal
                        : tanggal,
                    firstDate: awal,
                    lastDate: now,
                  );
                  if (dipilih != null && context.mounted) {
                    setDialogState(() => tanggal = dipilih);
                  }
                },
                icon: const Icon(Icons.calendar_today),
                label: Text(
                  DateFormat(
                    'dd MMM yyyy',
                    Localizations.localeOf(context).languageCode,
                  ).format(tanggal),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text.label('Batal'),
            ),
            FilledButton(
              key: const Key('simpan-ubah-cicilan'),
              onPressed: () {
                final nominal =
                    int.tryParse(nominalInput.replaceAll('.', '')) ?? 0;
                if (nominal <= 0) {
                  setDialogState(
                    () => error = 'Masukkan nominal cicilan yang valid.',
                  );
                } else if (_totalTerbayar - (item['nominal'] as int) + nominal >
                    _totalTagihanAwal) {
                  setDialogState(
                    () => error = 'Nominal cicilan melebihi sisa tagihan.',
                  );
                } else {
                  Navigator.pop(dialog, (nominal, tanggal));
                }
              },
              child: const Text.label('Simpan'),
            ),
          ],
        ),
      ),
    );
    if (hasil == null || !mounted) return;
    await _prosesPerubahanCicilan(
      () => widget.ubahPembayaran(item['id'] as int, hasil.$1, hasil.$2),
      hasil.$1 - (item['nominal'] as int),
    );
  }

  Future<void> _hapusCicilan(Map<String, dynamic> item) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text.label('Hapus cicilan?'),
        content: const Text.label(
          'Cicilan ini akan dihapus dan sisa tagihan dihitung ulang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text.label('Batal'),
          ),
          TextButton(
            key: const Key('konfirmasi-hapus-cicilan'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text.label('Hapus'),
          ),
        ],
      ),
    );
    if (konfirmasi != true || !mounted) return;
    await _prosesPerubahanCicilan(
      () => widget.hapusPembayaran(item['id'] as int),
      -(item['nominal'] as int),
    );
  }

  Future<void> _prosesPerubahanCicilan(
    Future<void> Function() proses,
    int selisih,
  ) async {
    if (_sedangMenyimpan) return;
    setState(() {
      _sedangMenyimpan = true;
      _pesanError = null;
    });
    try {
      await proses();
      if (!mounted) return;
      setState(() {
        _totalTerbayar += selisih;
        _sisaTagihan = widget.item['ditandai_lunas'] == 1
            ? 0
            : math.max(0, _totalTagihanAwal - _totalTerbayar);
        _riwayatPembayaran = _muatRiwayat();
      });
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _pesanError = error.message.toString());
    } on StateError catch (error) {
      if (mounted) setState(() => _pesanError = error.message.toString());
    } on DatabaseException {
      if (mounted) {
        setState(
          () => _pesanError = 'Cicilan gagal diubah atau dihapus. Coba lagi.',
        );
      }
    } on PlatformException {
      if (mounted) {
        setState(
          () => _pesanError = 'Cicilan gagal diubah atau dihapus. Coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _sedangMenyimpan = false);
    }
  }

  Widget _buildTabJadwal(String locale) {
    final jadwalTerurut = [...widget.jadwal]
      ..sort((a, b) {
        final aSudahDibayar = a['angsuran_id'] != null;
        final bSudahDibayar = b['angsuran_id'] != null;
        if (aSudahDibayar != bSudahDibayar) {
          return aSudahDibayar ? 1 : -1;
        }
        return (a['nomor'] as int).compareTo(b['nomor'] as int);
      });
    return ListView.builder(
      key: const Key('tab-jadwal-content'),
      padding: const EdgeInsets.all(12),
      itemCount: jadwalTerurut.length,
      itemBuilder: (context, index) {
        final jadwal = jadwalTerurut[index];
        final sudahDibayar = jadwal['angsuran_id'] != null;
        final dekorasiTeks = sudahDibayar ? TextDecoration.lineThrough : null;
        return CheckboxListTile(
          key: ValueKey('jadwal-cicilan-${jadwal['id']}'),
          value: sudahDibayar,
          onChanged:
              _sedangMenyimpan ||
                  (jadwal['angsuran_id'] == null && _sisaTagihan <= 0)
              ? null
              : (value) {
                  if (value != null) _aturJadwal(jadwal, value);
                },
          title: Text.label(
            'Cicilan ${jadwal['nomor']}',
            style: TextStyle(decoration: dekorasiTeks),
          ),
          subtitle: Text(
            DateFormat(
              'dd MMM yyyy',
              locale,
            ).format(DateTime.parse(jadwal['tanggal_jatuh_tempo'] as String)),
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(decoration: dekorasiTeks),
          ),
          secondary: Text(
            _formatRupiah.format(jadwal['nominal']),
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(decoration: dekorasiTeks),
          ),
        );
      },
    );
  }

  Widget _buildTabRiwayat(String locale) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      key: const Key('tab-riwayat-content'),
      future: _riwayatPembayaran,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Center(
            child: Text.label('Riwayat pembayaran gagal dimuat.'),
          );
        }
        final pembayaran = snapshot.data ?? [];
        if (pembayaran.isEmpty) {
          return const Center(child: Text.label('Belum ada pembayaran.'));
        }
        return ListView(
          padding: const EdgeInsets.all(12),
          children: pembayaran.asMap().entries.map((entry) {
            final item = entry.value;
            final tanggal = DateTime.tryParse(
              item['tanggal']?.toString() ?? '',
            );
            return Card(
              margin: const EdgeInsets.symmetric(vertical: 2),
              child: ListTile(
                dense: true,
                visualDensity: const VisualDensity(vertical: -3),
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                minVerticalPadding: 2,
                leading: item['gunakan_nomor_urut'] == 0
                    ? null
                    : _kotakAngka(
                        context,
                        '${pembayaran.skip(entry.key).where((bayar) => bayar['gunakan_nomor_urut'] != 0).length}',
                        kunciTeks: ValueKey('nomor-cicilan-${item['id']}'),
                      ),
                title: Text(
                  _formatRupiah.format(item['nominal']),
                  style: TextStyle(
                    fontSize: 13,
                    color: _warnaPembayaran(context),
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tanggal == null
                          ? item['tanggal'].toString()
                          : DateFormat('dd MMM yyyy', locale).format(tanggal),
                      style: const TextStyle(fontSize: 11),
                    ),
                    if ((item['keterangan']?.toString().trim() ?? '')
                        .isNotEmpty)
                      Text(
                        item['keterangan'].toString(),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    if (item['bukti_pembayaran'] is String)
                      TextButton(
                        key: ValueKey('lihat-bukti-angsuran-${item['id']}'),
                        onPressed: () => _lihatBuktiPembayaran(
                          context,
                          item['bukti_pembayaran'] as String,
                        ),
                        child: const Text.label('Lihat bukti pembayaran'),
                      ),
                  ],
                ),
                trailing: PopupMenuButton<_AksiCicilan>(
                  key: ValueKey('menu-cicilan-${item['id']}'),
                  enabled: !_sedangMenyimpan,
                  onSelected: (aksi) {
                    switch (aksi) {
                      case _AksiCicilan.ubah:
                        _ubahCicilan(item);
                      case _AksiCicilan.hapus:
                        _hapusCicilan(item);
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      key: ValueKey('ubah-cicilan-${item['id']}'),
                      value: _AksiCicilan.ubah,
                      child: const Text.label('Ubah cicilan'),
                    ),
                    PopupMenuItem(
                      key: ValueKey('hapus-cicilan-${item['id']}'),
                      value: _AksiCicilan.hapus,
                      child: const Text.label('Hapus cicilan'),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tanggalTransaksi = DateTime.tryParse(
      widget.item['tanggal']?.toString() ?? '',
    );
    final locale = Localizations.localeOf(context).languageCode;
    final adaJadwal = widget.jadwal.isNotEmpty;
    return DefaultTabController(
      length: adaJadwal ? 2 : 1,
      child: Scaffold(
        key: const Key('detail-hutang-piutang'),
        appBar: AppBar(
          key: const Key('appbar-detail-hutang-piutang'),
          automaticallyImplyLeading: false,
          backgroundColor: _warnaUtamaDashboard(context),
          foregroundColor: Colors.white,
          title: judulAppBarBerikon(
            Icons.person_outline,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _namaOrang,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${teksLokal(context, widget.item['jenis'] == 'hutang' ? 'Hutang' : 'Piutang')} • '
                  '${_sisaTagihan == 0 ? 'Lunas' : 'Belum lunas'}',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: Colors.white),
                ),
              ],
            ),
            ikonKustom: ikonProfilBerbingkai(
              key: const Key('ikon-profil-detail-hutang-piutang'),
            ),
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Material(
                color: Colors.transparent,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      widget.item['judul'].toString(),
                      key: const Key('detail-keterangan'),
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    if (tanggalTransaksi != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        DateFormat(
                          'dd MMM yyyy',
                          locale,
                        ).format(tanggalTransaksi),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 10),
                    Card(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.blueGrey.shade900
                          : Colors.teal.shade50,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: Colors.teal.shade700.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Total: ${_formatRupiah.format(_nominalAwal)}',
                              style: TextStyle(
                                color: widget.item['jenis'] == 'piutang'
                                    ? _warnaPiutang(context)
                                    : _warnaHutang(context),
                              ),
                            ),
                            if (_bungaAwal > 0) ...[
                              const SizedBox(height: 8),
                              Text(
                                '${teksLokal(context, 'Bunga cicilan')}: '
                                '${_formatRupiah.format(_bungaAwal)}',
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${teksLokal(context, 'Total tagihan')}: '
                                '${_formatRupiah.format(_totalTagihanAwal)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            if ((widget.item['uang_muka'] as int? ?? 0) >
                                0) ...[
                              const SizedBox(height: 8),
                              Text.label(
                                'Periksa riwayat pembayaran untuk status uang muka.',
                              ),
                            ],
                            const SizedBox(height: 8),
                            Text(
                              'Sudah dibayar: '
                              '${_formatRupiah.format(_totalTerbayar)}',
                              style: TextStyle(
                                color: _warnaPembayaran(context),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text.label(
                              _sisaTagihan == 0
                                  ? 'Lunas'
                                  : 'Sisa tagihan: '
                                        '${_formatRupiah.format(_sisaTagihan)}',
                              key: const Key('detail-sisa-tagihan'),
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: _sisaTagihan == 0
                                    ? _warnaPembayaran(context)
                                    : _warnaTagihan(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_sisaTagihan > 0) ...[
                _PilihanPengaruhSaldo(
                  aktif: _pengaruhiSaldo,
                  rekening: widget.rekening,
                  rekeningTerpilih: _rekeningTerpilih,
                  enabled: !_sedangMenyimpan,
                  ubahPengaruh: (value) =>
                      setState(() => _pengaruhiSaldo = value),
                  ubahRekening: (value) =>
                      setState(() => _rekeningTerpilih = value),
                ),
              ],
              const SizedBox(height: 16),
              if (_pesanError != null) ...[
                Text(
                  _pesanError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                const SizedBox(height: 4),
              ],
              if (adaJadwal) ...[
                TabBar(
                  tabs: [
                    const Tab(
                      key: Key('tab-jadwal'),
                      child: Text.label('Jadwal'),
                    ),
                    const Tab(
                      key: Key('tab-riwayat'),
                      child: Text.label('Riwayat'),
                    ),
                  ],
                ),
                SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.45,
                  child: TabBarView(
                    children: [
                      _buildTabJadwal(locale),
                      _buildTabRiwayat(locale),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
