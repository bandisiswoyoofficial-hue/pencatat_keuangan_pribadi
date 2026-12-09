part of '../aplikasi_keuangan.dart';

extension _KomponenTransaksi on _HalamanUtamaState {
  DateTime? _parseTanggal(Object? value) {
    return parseTanggalTransaksi(value);
  }

  String _formatTanggal(Object? value) {
    final tanggal = _parseTanggal(value);
    return tanggal == null
        ? value?.toString() ?? ''
        : DateFormat(
            'dd MMM yyyy',
            Localizations.localeOf(context).languageCode,
          ).format(tanggal);
  }

  String _formatPersen(double porsi) =>
      '${_formatPersentase.format(porsi * 100)}%';

  Widget _teksKeteranganSatuBaris(Map<String, dynamic> item) {
    return Text(
      item['judul']?.toString().trim() ?? '',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.right,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.2),
    );
  }

  String _teksMaksimalKarakter(String teks, int maksimal) =>
      teks.length <= maksimal ? teks : '${teks.substring(0, maksimal - 1)}…';

  Widget _tanggalRiwayat(
    Object? nilai, {
    required String jenis,
    required int id,
  }) {
    final tanggal = _parseTanggal(nilai);
    final locale = Localizations.localeOf(context).languageCode;
    return Row(
      children: [
        if (tanggal != null) ...[
          _kotakAngka(
            context,
            DateFormat('dd', locale).format(tanggal),
            key: ValueKey('kotak-tanggal-$jenis-$id'),
            kunciTeks: ValueKey('tanggal-$jenis-$id'),
          ),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (tanggal != null)
                Text(
                  DateFormat('EEEE', locale).format(tanggal),
                  key: ValueKey('hari-$jenis-$id'),
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              Text(
                tanggal == null
                    ? _formatTanggal(nilai)
                    : DateFormat(
                        'MMM yyyy',
                        locale,
                      ).format(tanggal).toUpperCase(),
                key: ValueKey('bulan-tahun-$jenis-$id'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _ikonJenisTagihan(String jenis, {required double ukuran, Key? key}) {
    final asset = switch (jenis) {
      'hutang' => 'assets/icons/hutang_menerima_uang.png',
      'piutang' => 'assets/icons/piutang_memberi_uang.png',
      _ => throw ArgumentError.value(jenis, 'jenis'),
    };
    return Image.asset(
      asset,
      key: key,
      width: ukuran,
      height: ukuran,
      fit: BoxFit.contain,
    );
  }

  Widget _buildKartuTransaksiHarian(Map<String, dynamic> item, bool isPositif) {
    final id = item['id'] as int;
    return Card(
      key: ValueKey('transaksi-harian-$id'),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _bukaDetailTransaksiHarian(id),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: _tanggalRiwayat(
                  item['tanggal'],
                  jenis: 'transaksi-harian',
                  id: id,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 6,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _judulKategoriTransaksi(item),
                    _teksKeteranganSatuBaris(item),
                    Text(
                      _formatRupiah.format(item['nominal']),
                      key: ValueKey('nominal-transaksi-harian-$id'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        height: 1.2,
                        color: isPositif
                            ? _warnaPemasukan(context)
                            : _warnaPengeluaran(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              CircleAvatar(
                radius: 16,
                backgroundColor: _paletIkonKategori(
                  _ikonKategoriTransaksi(item),
                ).shade900,
                child: Icon(_ikonKategoriTransaksi(item), color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatNominalRingkasan(int nominal) =>
      NumberFormat.decimalPattern(Localizations.localeOf(context).languageCode)
          .format(nominal);

  Widget _buildInputKategori(
    BuildContext modalContext,
    TextEditingController controller,
    StateSetter setModalState, {
    required bool lainnyaDipilih,
    required String ikonTerpilih,
    required void Function(bool) aturLainnya,
    required void Function(String) aturIkon,
    required void Function(bool) aturPerubahan,
  }) {
    final ikonDipilih =
        _ikonKategoriPilihan
            .where((pilihan) => pilihan.kunci == ikonTerpilih)
            .map((pilihan) => pilihan.ikon)
            .firstOrNull ??
        Icons.category;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KeyedSubtree(
          key: ValueKey('daftar-kategori-$_versiKategori'),
          child: DropdownButtonFormField<String>(
            key: const Key('dropdown-kategori-transaksi'),
            initialValue: lainnyaDipilih
                ? 'Lainnya'
                : _kategoriDefault.any(
                        (kategori) => kategori.key == controller.text,
                      ) ||
                      _kategoriBuatan.any(
                        (kategori) => kategori['nama'] == controller.text,
                      )
                ? controller.text
                : null,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: teksLokal(context, 'Kategori (opsional)'),
              border: const OutlineInputBorder(),
            ),
            items: [
              for (final kategori in _kategoriDefault.where(
                (kategori) => kategori.key != 'Lainnya',
              ))
                DropdownMenuItem(
                  key: ValueKey('pilih-kategori-${kategori.key}'),
                  value: kategori.key,
                  child: Row(
                    children: [
                      Icon(
                        kategori.value,
                        size: 18,
                        color: _warnaIkon(
                          context,
                          _paletIkonKategori(kategori.value),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text.label(kategori.key)),
                    ],
                  ),
                ),
              for (final kategori in _kategoriBuatan)
                DropdownMenuItem(
                  key: ValueKey('pilih-kategori-buatan-${kategori['kunci']}'),
                  value: kategori['nama'] as String,
                  child: Row(
                    children: [
                      Icon(
                        _ikonKategoriPilihan
                                .where((ikon) => ikon.kunci == kategori['ikon'])
                                .map((ikon) => ikon.ikon)
                                .firstOrNull ??
                            Icons.category,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(kategori['nama'] as String)),
                    ],
                  ),
                ),
              DropdownMenuItem(
                key: const ValueKey('pilih-kategori-Lainnya'),
                value: 'Lainnya',
                child: Row(
                  children: [
                    Icon(
                      Icons.category,
                      size: 18,
                      color: _warnaIkon(
                        context,
                        _paletIkonKategori(Icons.category),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(child: Text.label('Lainnya')),
                  ],
                ),
              ),
            ],
            onChanged: (kategori) async {
              if (kategori == null) return;
              if (kategori == 'Lainnya') {
                final sebelumnyaDipilih = lainnyaDipilih;
                setModalState(() {
                  if (!sebelumnyaDipilih) {
                    controller.clear();
                    aturIkon('category');
                  }
                  aturLainnya(true);
                  aturPerubahan(true);
                });
                final ikon = await _dialogPilihIkonKategori(
                  sebelumnyaDipilih ? ikonTerpilih : 'category',
                );
                if (ikon != null && modalContext.mounted) {
                  setModalState(() {
                    aturIkon(ikon);
                    aturPerubahan(true);
                  });
                }
                return;
              }
              setModalState(() {
                controller.text = kategori;
                aturLainnya(false);
                aturPerubahan(false);
                final buatan = _kategoriBuatan
                    .where((item) => item['nama'] == kategori)
                    .firstOrNull;
                aturIkon(
                  buatan?['ikon'] as String? ??
                      _kunciIkonKategoriDefault(kategori),
                );
              });
            },
          ),
        ),
        if (_kategoriBuatan.isNotEmpty)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: const Key('kelola-kategori-buatan'),
              onPressed: () => _kelolaKategoriBuatan(
                modalContext,
                controller,
                setModalState,
                aturLainnya,
                aturPerubahan,
              ),
              icon: const Icon(Icons.delete_outline),
              label: const Text.label('Kelola kategori buatan'),
            ),
          ),
        if (lainnyaDipilih) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('ubah-ikon-kategori'),
            onPressed: () async {
              final ikon = await _dialogPilihIkonKategori(ikonTerpilih);
              if (ikon != null && modalContext.mounted) {
                setModalState(() {
                  aturIkon(ikon);
                  aturPerubahan(true);
                });
              }
            },
            icon: Icon(
              ikonDipilih,
              color: _warnaIkon(context, _paletIkonKategori(ikonDipilih)),
            ),
            label: const Text.label('Ubah ikon kategori'),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('kategori-transaksi'),
            controller: controller,
            onChanged: (_) => setModalState(() => aturPerubahan(true)),
            decoration: InputDecoration(
              labelText: teksLokal(context, 'Nama kategori lainnya'),
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _kelolaKategoriBuatan(
    BuildContext modalContext,
    TextEditingController controller,
    StateSetter setModalState,
    void Function(bool) aturLainnya,
    void Function(bool) aturPerubahan,
  ) async {
    var menghapus = false;
    String? error;
    await showDialog<void>(
      context: modalContext,
      builder: (dialog) => StatefulBuilder(
        builder: (context, setDialogState) => PopScope(
          canPop: !menghapus,
          child: AlertDialog(
            title: const Text.label('Kelola kategori buatan'),
            content: SizedBox(
              width: 360,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text.label(
                      'Menghapus kategori tidak mengubah transaksi yang sudah dicatat.',
                    ),
                    if (_kategoriBuatan.isEmpty)
                      const Text.label('Belum ada kategori buatan.'),
                    for (final kategori in _kategoriBuatan)
                      ListTile(
                        title: Text(kategori['nama'] as String),
                        trailing: IconButton(
                          key: ValueKey('hapus-kategori-${kategori['kunci']}'),
                          tooltip: teksLokal(context, 'Hapus kategori'),
                          onPressed: menghapus
                              ? null
                              : () async {
                                  final konfirmasi = await showDialog<bool>(
                                    context: context,
                                    builder: (konfirmasiContext) => AlertDialog(
                                      title: const Text.label(
                                        'Hapus kategori?',
                                      ),
                                      content: const Text.label(
                                        'Menghapus kategori tidak mengubah transaksi yang sudah dicatat.',
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(
                                            konfirmasiContext,
                                            false,
                                          ),
                                          child: const Text.label('Batal'),
                                        ),
                                        TextButton(
                                          key: const Key(
                                            'konfirmasi-hapus-kategori',
                                          ),
                                          onPressed: () => Navigator.pop(
                                            konfirmasiContext,
                                            true,
                                          ),
                                          child: const Text.label('Hapus'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (konfirmasi != true || !dialog.mounted) {
                                    return;
                                  }
                                  setDialogState(() {
                                    menghapus = true;
                                    error = null;
                                  });
                                  try {
                                    final kunci = kategori['kunci'] as String;
                                    await _dbHelper.hapusKategoriBuatan(kunci);
                                    _autoBackup.jadwalkanAutoBackup();
                                    if (!mounted) return;
                                    _perbaruiTampilan(() {
                                      _kategoriBuatan = _kategoriBuatan
                                          .where(
                                            (item) => item['kunci'] != kunci,
                                          )
                                          .toList();
                                      _versiKategori++;
                                    });
                                    if (modalContext.mounted) {
                                      setModalState(() {
                                        if (kunciKategori(controller.text) ==
                                            kunci) {
                                          aturLainnya(true);
                                          aturPerubahan(false);
                                        }
                                      });
                                    }
                                    if (dialog.mounted) setDialogState(() {});
                                  } on StateError catch (exception) {
                                    if (dialog.mounted) {
                                      setDialogState(
                                        () => error = exception.message
                                            .toString(),
                                      );
                                    }
                                  } on DatabaseException {
                                    if (dialog.mounted) {
                                      setDialogState(
                                        () => error = 'Kategori gagal dihapus. Coba lagi.',
                                      );
                                    }
                                  } on PlatformException {
                                    if (dialog.mounted) {
                                      setDialogState(
                                        () => error = 'Kategori gagal dihapus. Coba lagi.',
                                      );
                                    }
                                  } finally {
                                    if (dialog.mounted) {
                                      setDialogState(() => menghapus = false);
                                    }
                                  }
                                },
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ),
                    if (error != null)
                      Text(
                        teksLokal(context, error!),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: menghapus ? null : () => Navigator.pop(dialog),
                child: const Text.label('Tutup'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<String?> _dialogPilihIkonKategori(String ikonTerpilih) {
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text.label('Pilih ikon kategori'),
        content: SizedBox(
          width: 300,
          height: 360,
          child: SingleChildScrollView(
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final pilihan in _ikonKategoriPilihan)
                  IconButton(
                    key: ValueKey('pilih-ikon-kategori-${pilihan.kunci}'),
                    tooltip: teksLokal(dialogContext, pilihan.label),
                    style: IconButton.styleFrom(
                      backgroundColor: ikonTerpilih == pilihan.kunci
                          ? Theme.of(dialogContext)
                                .colorScheme
                                .secondaryContainer
                          : null,
                    ),
                    onPressed: () =>
                        Navigator.of(dialogContext).pop(pilihan.kunci),
                    icon: Icon(
                      pilihan.ikon,
                      color: _warnaIkon(
                        dialogContext,
                        _paletIkonKategori(pilihan.ikon),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _kunciIkonKategoriDefault(String kategori) {
    final ikon = _kategoriDefault
        .where((pilihan) => pilihan.key == kategori)
        .map((pilihan) => pilihan.value)
        .firstOrNull;
    return _ikonKategoriPilihan
            .where((pilihan) => pilihan.ikon == ikon)
            .map((pilihan) => pilihan.kunci)
            .firstOrNull ??
        'category';
  }

  IconData _ikonKategoriTransaksi(Map<String, dynamic> item) {
    final jenis = item['jenis']?.toString();
    if (jenis == 'hutang') return Icons.back_hand_rounded;
    if (jenis == 'piutang') return Icons.volunteer_activism_rounded;

    final kategori = item['kategori']?.toString().trim() ?? '';
    final ikonSimpan = item['kategori_ikon']?.toString();
    return _ikonKategoriPilihan
            .where((pilihan) => pilihan.kunci == ikonSimpan)
            .map((pilihan) => pilihan.ikon)
            .firstOrNull ??
        _kategoriDefault
            .where((pilihan) => pilihan.key == kategori)
            .map((pilihan) => pilihan.value)
            .firstOrNull ??
        Icons.category;
  }

  Widget _judulKategoriTransaksi(Map<String, dynamic> item) {
    final kategori = item['kategori']?.toString().trim() ?? '';
    final style = Theme.of(context).textTheme.titleSmall
        ?.copyWith(fontSize: 12, height: 1.2);
    return Row(
      children: [
        Expanded(
          child: kategori.isEmpty
              ? Text.label(
                  'Tanpa kategori',
                  style: style,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                )
              : item['is_arus_kas_hutang'] == 1 &&
                    ['Hutang', 'Piutang', 'Hutang/Piutang'].contains(kategori)
              ? Text.label(
                  kategori,
                  style: style,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                )
              : Text(
                  kategori,
                  style: style,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                ),
        ),
      ],
    );
  }
}
