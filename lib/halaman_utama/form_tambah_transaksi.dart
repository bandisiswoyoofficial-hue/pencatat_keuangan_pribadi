part of '../aplikasi_keuangan.dart';

DateTime _tanggalBulanBerikutnya(DateTime tanggal, int jumlahBulan) {
  final bulan = DateTime(tanggal.year, tanggal.month + jumlahBulan, 1);
  final hariTerakhir = DateTime(bulan.year, bulan.month + 1, 0).day;
  return DateTime(bulan.year, bulan.month, math.min(tanggal.day, hariTerakhir));
}

List<Map<String, dynamic>> _buatRencanaCicilan({
  required int nominalTotal,
  required String metode,
  required int jumlahBulan,
  required int nominalBulanan,
  required int uangMuka,
  required DateTime tanggalPertama,
}) {
  if (nominalTotal <= 0 || uangMuka < 0 || uangMuka > nominalTotal) {
    return [];
  }

  final otomatis = metode == 'otomatis';
  final jumlah = jumlahBulan;
  if (jumlah <= 0 || jumlah > 600) {
    return [];
  }

  final totalJadwal = otomatis
      ? nominalTotal - uangMuka
      : jumlah * nominalBulanan;
  if (otomatis) {
    if (uangMuka == nominalTotal || jumlah > totalJadwal) return [];
  } else if (nominalBulanan <= 0 || uangMuka > jumlah * (nominalBulanan - 1)) {
    return [];
  }
  final nominalRata = totalJadwal ~/ jumlah;
  final sisaPembagian = totalJadwal % jumlah;
  final penguranganPerBulan = uangMuka ~/ jumlah;
  final sisaPengurangan = uangMuka % jumlah;
  return List.generate(jumlah, (index) {
    final nominal = otomatis
        ? nominalRata + (index == jumlah - 1 ? sisaPembagian : 0)
        : nominalBulanan -
              penguranganPerBulan -
              (index < sisaPengurangan ? 1 : 0);
    return {
      'nominal': nominal,
      'tanggal_jatuh_tempo': DateFormat('yyyy-MM-dd')
          .format(_tanggalBulanBerikutnya(tanggalPertama, index)),
    };
  });
}

class _PengaturanCicilan extends StatefulWidget {
  const _PengaturanCicilan({
    super.key,
    required this.nominalTotal,
    this.enabled = true,
  });

  final int nominalTotal;
  final bool enabled;

  @override
  State<_PengaturanCicilan> createState() => _PengaturanCicilanState();
}

class _PilihanPengaruhSaldo extends StatelessWidget {
  const _PilihanPengaruhSaldo({
    required this.aktif,
    required this.rekening,
    required this.rekeningTerpilih,
    required this.ubahPengaruh,
    required this.ubahRekening,
    this.enabled = true,
  });

  final bool aktif;
  final List<Map<String, dynamic>> rekening;
  final int? rekeningTerpilih;
  final ValueChanged<bool> ubahPengaruh;
  final ValueChanged<int> ubahRekening;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final pilihanValid = rekening.any((item) => item['id'] == rekeningTerpilih);
    return Column(
      children: [
        SwitchListTile(
          key: const Key('pengaruhi-saldo-tagihan'),
          contentPadding: EdgeInsets.zero,
          title: const Text.label('Pengaruhi saldo rekening / arus kas'),
          value: aktif,
          onChanged: enabled ? ubahPengaruh : null,
        ),
        if (aktif) ...[
          DropdownButtonFormField<int>(
            key: const Key('rekening-tagihan'),
            initialValue: pilihanValid ? rekeningTerpilih : null,
            decoration: InputDecoration(
              labelText: teksLokal(context, 'Rekening'),
              border: const OutlineInputBorder(),
            ),
            items: rekening
                .map(
                  (item) => DropdownMenuItem<int>(
                    value: item['id'] as int,
                    child: Text(item['nama'].toString()),
                  ),
                )
                .toList(),
            onChanged: enabled
                ? (value) {
                    if (value != null) ubahRekening(value);
                  }
                : null,
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _PengaturanCicilanState extends State<_PengaturanCicilan> {
  final _jumlahBulan = TextEditingController();
  final _nominalBulanan = TextEditingController();
  final _uangMuka = TextEditingController();
  final _formatRupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  bool aktif = false;
  var _metode = 'otomatis';
  var _tanggalPertama = _tanggalBulanBerikutnya(DateTime.now(), 1);

  int _baca(TextEditingController controller) =>
      int.tryParse(controller.text.replaceAll('.', '')) ?? 0;

  ({int uangMuka, int bunga, List<Map<String, dynamic>> jadwal}) hitung(
    int nominalTotal,
  ) {
    if (!aktif) return (uangMuka: 0, bunga: 0, jadwal: []);
    final jumlah = _baca(_jumlahBulan);
    final bulanan = _baca(_nominalBulanan);
    final uangMuka = _baca(_uangMuka);
    final totalManual = jumlah * bulanan;
    final bunga = _metode == 'tentukan_sendiri' && totalManual > nominalTotal
        ? totalManual - nominalTotal
        : 0;
    return (
      uangMuka: uangMuka,
      bunga: bunga,
      jadwal: _buatRencanaCicilan(
        nominalTotal: nominalTotal,
        metode: _metode,
        jumlahBulan: jumlah,
        nominalBulanan: bulanan,
        uangMuka: uangMuka,
        tanggalPertama: _tanggalPertama,
      ),
    );
  }

  @override
  void dispose() {
    _jumlahBulan.dispose();
    _nominalBulanan.dispose();
    _uangMuka.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rencana = hitung(widget.nominalTotal);
    final totalJadwal = rencana.jadwal.fold<int>(
      0,
      (total, cicilan) => total + (cicilan['nominal'] as int),
    );
    final sisaPokok = widget.nominalTotal - totalJadwal - rencana.uangMuka;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CheckboxListTile(
          key: const Key('sistem-cicilan'),
          contentPadding: EdgeInsets.zero,
          value: aktif,
          title: const Text.label('Gunakan sistem cicilan'),
          onChanged: widget.enabled
              ? (value) => setState(() => aktif = value ?? false)
              : null,
        ),
        if (aktif) ...[
          TextField(
            key: const Key('uang-muka-transaksi'),
            controller: _uangMuka,
            enabled: widget.enabled,
            keyboardType: TextInputType.number,
            inputFormatters: const [_PemformatNominalInput()],
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: teksLokal(context, 'Uang muka (opsional)'),
              helperText: teksLokal(
                context,
                'Uang muka dicatat sebagai pembayaran saat menyimpan.',
              ),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            key: const Key('metode-jadwal-cicilan'),
            initialValue: _metode,
            decoration: InputDecoration(
              labelText: teksLokal(context, 'Atur cicilan dengan'),
              border: const OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(
                value: 'otomatis',
                child: Text.label('Otomatis'),
              ),
              DropdownMenuItem(
                value: 'tentukan_sendiri',
                child: Text.label('Tentukan sendiri'),
              ),
            ],
            onChanged: widget.enabled
                ? (value) {
                    if (value != null) setState(() => _metode = value);
                  }
                : null,
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('jumlah-bulan-cicilan'),
            controller: _jumlahBulan,
            enabled: widget.enabled,
            keyboardType: TextInputType.number,
            inputFormatters: const [_PemformatNominalInput()],
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: teksLokal(context, 'Jumlah bulan'),
              border: const OutlineInputBorder(),
            ),
          ),
          if (_metode == 'tentukan_sendiri') ...[
            const SizedBox(height: 8),
            TextField(
              key: const Key('nominal-cicilan-bulanan'),
              controller: _nominalBulanan,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              inputFormatters: const [_PemformatNominalInput()],
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: teksLokal(
                  context,
                  'Nominal per bulan sebelum DP (Rp)',
                ),
                border: const OutlineInputBorder(),
              ),
            ),
          ],
          if (rencana.bunga > 0) ...[
            const SizedBox(height: 8),
            Text(
              '${teksLokal(context, 'Bunga cicilan')}: '
              '${_formatRupiah.format(rencana.bunga)}',
            ),
            const SizedBox(height: 8),
            Text(
              '${teksLokal(context, 'Total tagihan')}: '
              '${_formatRupiah.format(widget.nominalTotal + rencana.bunga)}',
            ),
          ],
          if (rencana.jadwal.isNotEmpty && sisaPokok > 0) ...[
            const SizedBox(height: 8),
            Text(
              '${teksLokal(context, 'Sisa pokok setelah jadwal')}: '
              '${_formatRupiah.format(sisaPokok)}',
            ),
          ],
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('tanggal-cicilan-pertama'),
            onPressed: widget.enabled
                ? () async {
                    final tanggal = await showDatePicker(
                      context: context,
                      initialDate: _tanggalPertama,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (tanggal != null && mounted) {
                      setState(() => _tanggalPertama = tanggal);
                    }
                  }
                : null,
            icon: const Icon(Icons.calendar_today),
            label: Text(
              '${teksLokal(context, 'Cicilan pertama')}: '
              '${DateFormat('dd MMM yyyy', Localizations.localeOf(context).languageCode).format(_tanggalPertama)}',
            ),
          ),
          if (rencana.jadwal.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text.label(
              'Jadwal cicilan (${rencana.jadwal.length} bulan)',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            for (var index = 0; index < rencana.jadwal.length; index++)
              ListTile(
                key: ValueKey('pratinjau-jadwal-${index + 1}'),
                dense: true,
                title: Text.label('Cicilan ${index + 1}'),
                subtitle: Text(
                  DateFormat(
                    'dd MMM yyyy',
                    Localizations.localeOf(context).languageCode,
                  ).format(
                    DateTime.parse(
                      rencana.jadwal[index]['tanggal_jatuh_tempo'] as String,
                    ),
                  ),
                ),
                trailing: Text(
                  _formatRupiah.format(rencana.jadwal[index]['nominal']),
                ),
              ),
          ],
        ],
      ],
    );
  }
}

extension _FormTambahTransaksi on _HalamanUtamaState {
  // Form popup tambah data
  void _tampilkanFormTambah({String? namaOrangAwal, String? jenisAwal}) {
    final judulController = TextEditingController();
    final namaOrangController = TextEditingController(text: namaOrangAwal);
    final nomorHpController = TextEditingController();
    final nominalController = TextEditingController();
    final kategoriController = TextEditingController();
    final kunciCicilan = GlobalKey<_PengaturanCicilanState>();
    String? pesanError;
    var kategoriLainnyaDipilih = false;
    var kategoriDiubah = false;
    var pengaruhiSaldo = true;
    var sedangMenyimpan = false;
    var ikonKategoriTerpilih = 'category';
    String jenisTerpilih =
        jenisAwal ?? (_tabAktif == 2 ? 'hutang' : 'pengeluaran');
    var rekeningTerpilih = _rekening.isEmpty
        ? null
        : _rekening.first['id'] as int;
    var tanggalTerpilih = DateTime.now();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            int bacaNominal(TextEditingController controller) =>
                int.tryParse(controller.text.replaceAll('.', '')) ?? 0;

            final nominalTotal = bacaNominal(nominalController);
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text.label(
                      'Tambah Catatan Baru',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      key: const Key('jenis-transaksi'),
                      initialValue: jenisTerpilih,
                      decoration: InputDecoration(
                        labelText: teksLokal(context, 'Jenis transaksi'),
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'pemasukan',
                          child: Text.label('Pemasukan'),
                        ),
                        DropdownMenuItem(
                          value: 'pengeluaran',
                          child: Text.label('Pengeluaran'),
                        ),
                        DropdownMenuItem(
                          value: 'hutang',
                          child: Text.label('Hutang (Kita Pinjam)'),
                        ),
                        DropdownMenuItem(
                          value: 'piutang',
                          child: Text.label('Piutang (Orang Pinjam)'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() {
                            jenisTerpilih = val;
                          });
                        }
                      },
                    ),
                    if (jenisTerpilih == 'pemasukan' ||
                        jenisTerpilih == 'pengeluaran') ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        key: const Key('rekening-transaksi'),
                        initialValue: rekeningTerpilih,
                        decoration: InputDecoration(
                          labelText: teksLokal(
                            context,
                            jenisTerpilih == 'pemasukan'
                                ? 'Masuk ke rekening'
                                : 'Diambil dari rekening',
                          ),
                          border: const OutlineInputBorder(),
                        ),
                        items: _rekening
                            .map(
                              (rekening) => DropdownMenuItem(
                                value: rekening['id'] as int,
                                child: Text(rekening['nama'].toString()),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setModalState(() => rekeningTerpilih = value);
                          }
                        },
                      ),
                    ],
                    if (jenisTerpilih == 'hutang' || jenisTerpilih == 'piutang')
                      _PilihanPengaruhSaldo(
                        aktif: pengaruhiSaldo,
                        rekening: _rekening,
                        rekeningTerpilih: rekeningTerpilih,
                        enabled: !sedangMenyimpan,
                        ubahPengaruh: (value) =>
                            setModalState(() => pengaruhiSaldo = value),
                        ubahRekening: (value) =>
                            setModalState(() => rekeningTerpilih = value),
                      ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('judul-transaksi'),
                      controller: judulController,
                      decoration: InputDecoration(
                        labelText: teksLokal(
                          context,
                          jenisTerpilih == 'hutang' ||
                                  jenisTerpilih == 'piutang'
                              ? 'Keterangan / Keperluan'
                              : 'Keterangan',
                        ),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (jenisTerpilih == 'hutang' ||
                        jenisTerpilih == 'piutang') ...[
                      const SizedBox(height: 12),
                      TextField(
                        key: const Key('nama-orang-transaksi'),
                        controller: namaOrangController,
                        decoration: InputDecoration(
                          labelText: teksLokal(context, 'Nama Orang'),
                          border: const OutlineInputBorder(),
                          suffixIcon: _tombolPilihKontak(
                            konteks: context,
                            namaController: namaOrangController,
                            nomorController: nomorHpController,
                          ),
                        ),
                      ),
                      _bagianKontakTagihan(nomorController: nomorHpController),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('nominal-transaksi'),
                      controller: nominalController,
                      keyboardType: TextInputType.number,
                      inputFormatters: const [_PemformatNominalInput()],
                      onChanged: (_) => setModalState(() {}),
                      decoration: InputDecoration(
                        labelText: teksLokal(context, 'Nominal (Rp)'),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (jenisTerpilih == 'hutang' ||
                        jenisTerpilih == 'piutang') ...[
                      const SizedBox(height: 8),
                      _PengaturanCicilan(
                        key: kunciCicilan,
                        nominalTotal: nominalTotal,
                      ),
                    ],
                    if (jenisTerpilih == 'pemasukan' ||
                        jenisTerpilih == 'pengeluaran') ...[
                      ListenableBuilder(
                        listenable: _versiData,
                        builder: (context, _) => _buildInputKategori(
                          context,
                          kategoriController,
                          setModalState,
                          lainnyaDipilih: kategoriLainnyaDipilih,
                          ikonTerpilih: ikonKategoriTerpilih,
                          aturLainnya: (value) =>
                              kategoriLainnyaDipilih = value,
                          aturIkon: (value) => ikonKategoriTerpilih = value,
                          aturPerubahan: (value) => kategoriDiubah = value,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (pesanError != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        teksLokal(context, pesanError!),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    OutlinedButton.icon(
                      key: const Key('tanggal-transaksi'),
                      onPressed: sedangMenyimpan
                          ? null
                          : () async {
                              final tanggal = await showDatePicker(
                                context: context,
                                initialDate: tanggalTerpilih,
                                firstDate: DateTime(2000),
                                lastDate: DateTime.now(),
                              );
                              if (tanggal != null) {
                                setModalState(() => tanggalTerpilih = tanggal);
                              }
                            },
                      icon: Icon(
                        Icons.calendar_today,
                        color: _warnaIkon(context, Colors.blue),
                      ),
                      label: Text(
                        DateFormat(
                          'dd MMM yyyy',
                          Localizations.localeOf(context).languageCode,
                        ).format(tanggalTerpilih),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () async {
                        if (sedangMenyimpan) return;
                        final isHutangPiutang =
                            jenisTerpilih == 'hutang' ||
                            jenisTerpilih == 'piutang';
                        final nominalTotalAktif = bacaNominal(
                          nominalController,
                        );
                        final pengaturanCicilan = kunciCicilan.currentState;
                        final sistemCicilanAktif =
                            pengaturanCicilan?.aktif == true;
                        final rencana = pengaturanCicilan?.hitung(
                          nominalTotalAktif,
                        );
                        final jadwalCicilanAktif =
                            rencana?.jadwal ?? <Map<String, dynamic>>[];
                        if (judulController.text.trim().isEmpty ||
                            (isHutangPiutang &&
                                namaOrangController.text.trim().isEmpty) ||
                            nominalController.text.isEmpty ||
                            nominalTotalAktif <= 0 ||
                            (sistemCicilanAktif &&
                                jadwalCicilanAktif.isEmpty)) {
                          setModalState(
                            () => pesanError =
                                sistemCicilanAktif && jadwalCicilanAktif.isEmpty
                                ? 'Isi jadwal cicilan yang valid (maksimal 600 bulan).'
                                : isHutangPiutang
                                ? 'Isi keterangan, nama orang, dan nominal.'
                                : 'Isi keterangan dan nominal.',
                          );
                          return;
                        }
                        if ((isHutangPiutang ? pengaruhiSaldo : true) &&
                            !_rekening.any(
                              (item) => item['id'] == rekeningTerpilih,
                            )) {
                          setModalState(
                            () => pesanError = 'Pilih rekening yang valid.',
                          );
                          return;
                        }
                        final kategori = kategoriController.text.trim();
                        final transaksi = {
                          'judul': judulController.text.trim(),
                          'nama_orang': isHutangPiutang
                              ? namaOrangController.text.trim()
                              : null,
                          'nomor_hp':
                              isHutangPiutang &&
                                  nomorHpController.text.trim().isNotEmpty
                              ? nomorHpController.text.trim()
                              : null,
                          'nominal': nominalTotalAktif,
                          'uang_muka': rencana?.uangMuka ?? 0,
                          'catat_uang_muka': (rencana?.uangMuka ?? 0) > 0,
                          'bunga_cicilan': rencana?.bunga ?? 0,
                          'jenis': jenisTerpilih,
                          'rekening_id': !isHutangPiutang || pengaruhiSaldo
                              ? rekeningTerpilih
                              : null,
                          if (isHutangPiutang)
                            'pengaruhi_saldo': pengaruhiSaldo ? 1 : 0,
                          'kategori':
                              jenisTerpilih == 'pemasukan' ||
                                  jenisTerpilih == 'pengeluaran'
                              ? (kategori.isEmpty ? null : kategori)
                              : null,
                          'kategori_ikon':
                              jenisTerpilih == 'pemasukan' ||
                                  jenisTerpilih == 'pengeluaran'
                              ? (kategori.isEmpty ? null : ikonKategoriTerpilih)
                              : null,
                          'simpan_kategori_baru':
                              !isHutangPiutang &&
                              kategoriLainnyaDipilih &&
                              kategoriDiubah &&
                              kategori.isNotEmpty,
                          'tanggal': DateFormat('yyyy-MM-dd')
                              .format(tanggalTerpilih),
                          'jadwal_angsuran': jadwalCicilanAktif,
                          'dibuat_pada': DateTime.now()
                              .toUtc()
                              .toIso8601String(),
                          'lunas': 0,
                        };
                        setModalState(() {
                          sedangMenyimpan = true;
                          pesanError = null;
                        });
                        var tersimpan = false;
                        void laporkanGagal(String pesan) {
                          if (!mounted) return;
                          if (tersimpan) {
                            _laporkanKesalahanNotifikasi(
                              teksLokal(
                                this.context,
                                'Catatan tersimpan, tetapi data gagal diperbarui.',
                              ),
                            );
                          } else if (context.mounted) {
                            setModalState(() => pesanError = pesan);
                          } else {
                            _laporkanKesalahanNotifikasi(
                              teksLokal(this.context, pesan),
                            );
                          }
                        }

                        try {
                          if ((rencana?.uangMuka ?? 0) > 0) {
                            final konfirmasi = await _konfirmasiPembayaran(
                              context,
                              pertanyaan: 'Apakah Anda yakin ingin mencatat pembayaran uang muka ini?',
                            );
                            if (konfirmasi == null || !context.mounted) return;
                            if (konfirmasi.bukti != null) {
                              transaksi['bukti_uang_muka'] = konfirmasi.bukti;
                            }
                          }
                          final simpanTransaksi = widget.simpanTransaksi;
                          if (simpanTransaksi != null) {
                            await simpanTransaksi(transaksi);
                          } else {
                            await _dbHelper.tambahTransaksi(transaksi);
                          }
                          tersimpan = true;
                          if (widget.muatTransaksi == null) {
                            _autoBackup.jadwalkanAutoBackup();
                          }
                          if (!mounted) return;
                          if (context.mounted) Navigator.pop(context);
                          await _muatData();
                        } on ArgumentError catch (error) {
                          laporkanGagal(error.message.toString());
                        } on StateError catch (error) {
                          laporkanGagal(error.message);
                        } on DatabaseException {
                          laporkanGagal('Catatan gagal disimpan. Coba lagi.');
                        } on PlatformException {
                          laporkanGagal('Catatan gagal disimpan. Coba lagi.');
                        } on FormatException {
                          laporkanGagal('Catatan gagal disimpan. Coba lagi.');
                        } finally {
                          if (context.mounted) {
                            setModalState(() => sedangMenyimpan = false);
                          }
                        }
                      },
                      child: const Text.label('Simpan Catatan'),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
