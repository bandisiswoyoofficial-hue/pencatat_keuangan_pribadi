part of '../aplikasi_keuangan.dart';

extension _FormTransaksi on _HalamanUtamaState {
  Future<void> _tampilkanFormUbah(Map<String, dynamic> item) async {
    if (!transaksiDapatDiubah(item)) {
      _laporkanKesalahanNotifikasi('Transaksi ini tidak dapat diubah.');
      return;
    }

    final id = item['id'] as int;
    final judulController = TextEditingController(
      text: item['judul'] as String,
    );
    final namaOrangController = TextEditingController(
      text: item['nama_orang']?.toString() ?? '',
    );
    final nomorHpController = TextEditingController(
      text: item['nomor_hp']?.toString() ?? '',
    );
    final nominalController = TextEditingController(
      text: NumberFormat.decimalPattern('id_ID').format(item['nominal']),
    );
    final kategoriController = TextEditingController(
      text: item['kategori']?.toString() ?? '',
    );
    final kategoriAwal = kategoriController.text.trim();
    var kategoriLainnyaDipilih =
        kategoriAwal.isNotEmpty &&
        (kategoriAwal == 'Lainnya' ||
            (!_kategoriDefault.any((pilihan) => pilihan.key == kategoriAwal) &&
                !_kategoriBuatan.any(
                  (pilihan) => pilihan['nama'] == kategoriAwal,
                )));
    var kategoriDiubah = false;
    var ikonKategoriTerpilih = _kunciIkonKategoriDefault(kategoriAwal);
    final ikonKategoriTersimpan = item['kategori_ikon']?.toString();
    if (_ikonKategoriPilihan.any(
      (pilihan) => pilihan.kunci == ikonKategoriTersimpan,
    )) {
      ikonKategoriTerpilih = ikonKategoriTersimpan!;
    }
    var jenisTerpilih = item['jenis'] as String;
    var rekeningTerpilih =
        item['rekening_id'] as int? ??
        (_rekening.isEmpty ? null : _rekening.first['id'] as int);
    var tanggalTerpilih = _parseTanggal(item['tanggal']) ?? DateTime.now();
    final adaCicilan = (item['total_terbayar'] as int? ?? 0) > 0;
    final jenisAwal = item['jenis'];
    final tagihanAwal = jenisAwal == 'hutang' || jenisAwal == 'piutang';
    var pengaruhiSaldo = item['pengaruhi_saldo'] == 1;
    final bolehUbahMenjadiKas =
        !tagihanAwal || transaksiMasihDalamBatasEdit(item['dibuat_pada']);
    String? pesanError;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setModalState) => SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text.label(
                    tagihanAwal
                        ? (jenisAwal == 'hutang'
                              ? 'Ubah Hutang'
                              : 'Ubah Piutang')
                        : 'Ubah Catatan',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (!tagihanAwal)
                    DropdownButtonFormField<String>(
                      key: const Key('jenis-transaksi'),
                      initialValue: jenisTerpilih,
                      decoration: InputDecoration(
                        labelText: teksLokal(context, 'Jenis transaksi'),
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        if (bolehUbahMenjadiKas && !tagihanAwal) ...[
                          const DropdownMenuItem(
                            value: 'pemasukan',
                            child: Text.label('Pemasukan'),
                          ),
                          const DropdownMenuItem(
                            value: 'pengeluaran',
                            child: Text.label('Pengeluaran'),
                          ),
                        ],
                        const DropdownMenuItem(
                          value: 'hutang',
                          child: Text.label('Hutang (Kita Pinjam)'),
                        ),
                        const DropdownMenuItem(
                          value: 'piutang',
                          child: Text.label('Piutang (Orang Pinjam)'),
                        ),
                      ],
                      onChanged: adaCicilan
                          ? null
                          : (value) {
                              if (value != null) {
                                setModalState(() => jenisTerpilih = value);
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
                  if (tagihanAwal) ...[
                    const SizedBox(height: 12),
                    _PilihanPengaruhSaldo(
                      aktif: pengaruhiSaldo,
                      rekening: _rekening,
                      rekeningTerpilih: rekeningTerpilih,
                      ubahPengaruh: (value) =>
                          setModalState(() => pengaruhiSaldo = value),
                      ubahRekening: (value) =>
                          setModalState(() => rekeningTerpilih = value),
                    ),
                  ],
                  if (adaCicilan && !tagihanAwal) ...[
                    const SizedBox(height: 4),
                    const Text.label(
                      'Jenis transaksi tidak dapat diubah karena sudah ada cicilan.',
                    ),
                  ],
                  if (!bolehUbahMenjadiKas && !adaCicilan && !tagihanAwal) ...[
                    const SizedBox(height: 4),
                    const Text.label(
                      'Hutang/piutang lebih dari 24 jam tidak dapat diubah menjadi transaksi kas.',
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('judul-transaksi'),
                    controller: judulController,
                    decoration: InputDecoration(
                      labelText: teksLokal(
                        context,
                        jenisTerpilih == 'hutang' || jenisTerpilih == 'piutang'
                            ? 'Keterangan / Keperluan'
                            : 'Keterangan',
                      ),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (!tagihanAwal &&
                      (jenisTerpilih == 'hutang' ||
                          jenisTerpilih == 'piutang')) ...[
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
                    decoration: InputDecoration(
                      labelText: teksLokal(context, 'Nominal (Rp)'),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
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
                        aturLainnya: (value) => kategoriLainnyaDipilih = value,
                        aturIkon: (value) => ikonKategoriTerpilih = value,
                        aturPerubahan: (value) => kategoriDiubah = value,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  OutlinedButton.icon(
                    key: const Key('tanggal-edit-transaksi'),
                    onPressed: () async {
                      final tanggal = await showDatePicker(
                        context: context,
                        initialDate: tanggalTerpilih,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (tanggal != null) {
                        if (sheetContext.mounted) {
                          setModalState(() => tanggalTerpilih = tanggal);
                        }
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
                  if (pesanError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      pesanError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    key: const Key('simpan-perubahan-transaksi'),
                    onPressed: () async {
                      final nominal = int.tryParse(
                        nominalController.text.replaceAll('.', ''),
                      );
                      final isHutangPiutang =
                          jenisTerpilih == 'hutang' ||
                          jenisTerpilih == 'piutang';
                      if (judulController.text.trim().isEmpty ||
                          (isHutangPiutang &&
                              !tagihanAwal &&
                              namaOrangController.text.trim().isEmpty) ||
                          nominal == null ||
                          nominal <= 0) {
                        setModalState(
                          () => pesanError = 'Masukkan keterangan, nama orang, dan nominal yang valid.',
                        );
                        return;
                      }
                      if (!transaksiDapatDiubah(item)) {
                        setModalState(
                          () => pesanError = tagihanAwal
                              ? 'Hutang/piutang yang sudah dibayar tidak dapat diubah.'
                              : 'Batas waktu mengubah transaksi sudah lewat.',
                        );
                        return;
                      }
                      if (tagihanAwal &&
                          !isHutangPiutang &&
                          !transaksiMasihDalamBatasEdit(item['dibuat_pada'])) {
                        setModalState(
                          () => pesanError = 'Hutang/piutang lebih dari 24 jam tidak dapat diubah menjadi transaksi kas.',
                        );
                        return;
                      }
                      if (isHutangPiutang &&
                          nominal < (item['total_terbayar'] as int? ?? 0)) {
                        setModalState(
                          () => pesanError = 'Nominal tidak boleh kurang dari total cicilan yang sudah dibayar.',
                        );
                        return;
                      }
                      if (tagihanAwal &&
                          pengaruhiSaldo &&
                          !_rekening.any(
                            (rekening) => rekening['id'] == rekeningTerpilih,
                          )) {
                        setModalState(
                          () => pesanError = teksLokal(
                            context,
                            'Pilih rekening yang valid.',
                          ),
                        );
                        return;
                      }

                      final kategori = kategoriController.text.trim();
                      final perubahan = {
                        'judul': judulController.text.trim(),
                        'nama_orang': isHutangPiutang
                            ? namaOrangController.text.trim()
                            : null,
                        'nomor_hp':
                            isHutangPiutang &&
                                nomorHpController.text.trim().isNotEmpty
                            ? nomorHpController.text.trim()
                            : null,
                        'nominal': nominal,
                        'jenis': jenisTerpilih,
                        'rekening_id':
                            jenisTerpilih == 'pemasukan' ||
                                jenisTerpilih == 'pengeluaran'
                            ? rekeningTerpilih
                            : (tagihanAwal && pengaruhiSaldo
                                  ? rekeningTerpilih
                                  : null),
                        if (tagihanAwal)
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
                      };
                      try {
                        final ubahTransaksi = widget.ubahTransaksi;
                        if (ubahTransaksi != null) {
                          await ubahTransaksi(id, perubahan);
                        } else {
                          await _dbHelper.ubahTransaksi(id, perubahan);
                        }
                        if (widget.muatTransaksi == null) {
                          _autoBackup.jadwalkanAutoBackup();
                        }
                        if (!sheetContext.mounted || !mounted) return;
                        Navigator.pop(sheetContext);
                        _riwayatCicilan.remove(id);
                        await _muatData();
                      } on StateError catch (error) {
                        if (sheetContext.mounted) {
                          setModalState(
                            () => pesanError = teksLokal(
                              context,
                              error.message.toString(),
                            ),
                          );
                        }
                      } on ArgumentError {
                        if (sheetContext.mounted) {
                          setModalState(
                            () => pesanError = 'Data transaksi tidak valid.',
                          );
                        }
                      } on DatabaseException {
                        if (sheetContext.mounted) {
                          setModalState(
                            () => pesanError =
                                'Transaksi gagal diubah. Coba lagi.',
                          );
                        }
                      }
                    },
                    child: const Text.label('Simpan Perubahan'),
                  ),
                  if (tagihanAwal) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      key: const Key('hapus-tagihan-dari-form-ubah'),
                      onPressed: _menghapusTagihan.contains(id)
                          ? null
                          : () async {
                              final berhasil = await _hapusTransaksiTagihan(
                                item,
                              );
                              if (berhasil && sheetContext.mounted) {
                                Navigator.pop(sheetContext);
                              }
                            },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.error,
                      ),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text.label('Hapus transaksi'),
                    ),
                  ],
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
