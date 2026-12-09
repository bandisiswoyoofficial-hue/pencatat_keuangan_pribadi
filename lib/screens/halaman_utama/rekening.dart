part of '../aplikasi_keuangan.dart';

extension _RekeningHalamanUtama on _HalamanUtamaState {
  Future<void> _tampilkanFormRekening() async {
    final namaController = TextEditingController();
    final saldoAwalController = TextEditingController();
    String? pesanError;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text.label('Tambah rekening'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const Key('nama-rekening'),
                controller: namaController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: teksLokal(context, 'Nama rekening'),
                  hintText: teksLokal(context, 'Contoh: Tunai, Bank, E-wallet'),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('saldo-awal-rekening'),
                controller: saldoAwalController,
                keyboardType: TextInputType.number,
                inputFormatters: const [_PemformatNominalInput()],
                decoration: InputDecoration(
                  labelText: teksLokal(context, 'Saldo awal (Rp)'),
                  hintText: teksLokal(
                    context,
                    'Opsional, isi 0 jika belum ada saldo',
                  ),
                  border: OutlineInputBorder(),
                ),
              ),
              if (pesanError != null) ...[
                const SizedBox(height: 8),
                Text(
                  pesanError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text.label('Batal'),
            ),
            FilledButton(
              key: const Key('simpan-rekening'),
              onPressed: () async {
                final saldoAwal = saldoAwalController.text.trim().isEmpty
                    ? 0
                    : int.tryParse(
                        saldoAwalController.text.replaceAll('.', '').trim(),
                      );
                if (saldoAwal == null) {
                  setDialogState(
                    () => pesanError = 'Masukkan saldo awal yang valid.',
                  );
                  return;
                }
                try {
                  await _dbHelper.tambahRekening(
                    namaController.text,
                    saldoAwal: saldoAwal,
                  );
                  _autoBackup.jadwalkanAutoBackup();
                  if (!mounted || !dialogContext.mounted) return;
                  Navigator.pop(dialogContext);
                  await _muatData();
                } on ArgumentError catch (error) {
                  if (dialogContext.mounted) {
                    setDialogState(() => pesanError = error.message.toString());
                  }
                } on DatabaseException {
                  if (dialogContext.mounted) {
                    setDialogState(
                      () => pesanError = 'Nama rekening sudah digunakan.',
                    );
                  }
                }
              },
              child: const Text.label('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _tampilkanFormSaldoAwal(Map<String, dynamic> rekening) async {
    final rekeningId = rekening['id'] as int;
    final saldoAwalController = TextEditingController(
      text: NumberFormat.decimalPattern('id_ID')
          .format(rekening['saldo_awal'] as int? ?? 0),
    );
    String? pesanError;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Saldo awal: ${rekening['nama']}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const Key('ubah-saldo-awal-rekening'),
                controller: saldoAwalController,
                keyboardType: TextInputType.number,
                inputFormatters: const [_PemformatNominalInput()],
                decoration: InputDecoration(
                  labelText: teksLokal(context, 'Saldo awal (Rp)'),
                  border: OutlineInputBorder(),
                ),
              ),
              if (pesanError != null) ...[
                const SizedBox(height: 8),
                Text(
                  pesanError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text.label('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                final saldoAwal = int.tryParse(
                  saldoAwalController.text.replaceAll('.', '').trim(),
                );
                if (saldoAwal == null) {
                  setDialogState(
                    () => pesanError = 'Masukkan saldo awal yang valid.',
                  );
                  return;
                }
                try {
                  await _dbHelper.ubahSaldoAwalRekening(rekeningId, saldoAwal);
                  _autoBackup.jadwalkanAutoBackup();
                  if (!mounted || !dialogContext.mounted) return;
                  Navigator.pop(dialogContext);
                  await _muatData();
                } on ArgumentError catch (error) {
                  if (dialogContext.mounted) {
                    setDialogState(() => pesanError = error.message.toString());
                  }
                } on StateError catch (error) {
                  if (dialogContext.mounted) {
                    setDialogState(() => pesanError = error.message.toString());
                  }
                }
              },
              child: const Text.label('Simpan saldo awal'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _tampilkanFormUbahNamaRekening(
    Map<String, dynamic> rekening,
  ) async {
    final rekeningId = rekening['id'] as int;
    final namaController = TextEditingController(
      text: rekening['nama'].toString(),
    );
    String? pesanError;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text.label('Ubah nama rekening'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const Key('nama-rekening-ubah'),
                controller: namaController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: teksLokal(context, 'Ubah rekening: Nama rekening'),
                  border: const OutlineInputBorder(),
                ),
              ),
              if (pesanError != null) ...[
                const SizedBox(height: 8),
                Text(
                  pesanError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text.label('Batal'),
            ),
            FilledButton(
              key: const Key('simpan-nama-rekening'),
              onPressed: () async {
                try {
                  await _dbHelper.ubahNamaRekening(
                    rekeningId,
                    namaController.text,
                  );
                  _autoBackup.jadwalkanAutoBackup();
                  if (!mounted || !dialogContext.mounted) return;
                  Navigator.pop(dialogContext);
                  await _muatData();
                } on ArgumentError catch (error) {
                  if (dialogContext.mounted) {
                    setDialogState(() => pesanError = error.message.toString());
                  }
                } on StateError catch (error) {
                  if (dialogContext.mounted) {
                    setDialogState(() => pesanError = error.message.toString());
                  }
                } on DatabaseException {
                  if (dialogContext.mounted) {
                    setDialogState(
                      () => pesanError = 'Nama rekening sudah digunakan.',
                    );
                  }
                }
              },
              child: const Text.label('Simpan'),
            ),
          ],
        ),
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => namaController.dispose(),
    );
  }

  Future<void> _konfirmasiHapusRekening(Map<String, dynamic> rekening) async {
    final rekeningId = rekening['id'] as int;
    final namaRekening = rekening['nama'].toString();
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text.label('Hapus rekening?'),
        content: Text('Rekening "$namaRekening" akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text.label('Batal'),
          ),
          FilledButton(
            key: ValueKey('konfirmasi-hapus-rekening-$rekeningId'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text.label('Hapus'),
          ),
        ],
      ),
    );
    if (konfirmasi != true) return;

    try {
      await _dbHelper.hapusRekening(rekeningId);
      await _muatDataSetelahPerubahan();
    } on StateError catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message.toString())));
      }
    } on DatabaseException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text.label('Rekening gagal dihapus.')),
        );
      }
    }
  }

  Future<void> _tampilkanFormTransfer() async {
    if (_rekening.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text.label('Tambahkan minimal dua rekening.')),
      );
      return;
    }

    final nominalController = TextEditingController();
    final keteranganController = TextEditingController(text: 'Pindah saldo');
    var rekeningAsalId = _rekening.first['id'] as int;
    var rekeningTujuanId = _rekening[1]['id'] as int;
    var tanggalTerpilih = DateTime.now();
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
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text.label(
                      'Pindahkan Saldo',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      key: const Key('rekening-asal-transfer'),
                      initialValue: rekeningAsalId,
                      decoration: InputDecoration(
                        labelText: teksLokal(context, 'Dari rekening'),
                        border: OutlineInputBorder(),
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
                        if (value == null) return;
                        setModalState(() {
                          rekeningAsalId = value;
                          if (rekeningTujuanId == value) {
                            rekeningTujuanId =
                                _rekening.firstWhere(
                                      (rekening) => rekening['id'] != value,
                                    )['id']
                                    as int;
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      key: ValueKey('rekening-tujuan-transfer-$rekeningAsalId'),
                      initialValue: rekeningTujuanId,
                      decoration: InputDecoration(
                        labelText: teksLokal(context, 'Ke rekening'),
                        border: OutlineInputBorder(),
                      ),
                      items: _rekening
                          .where((rekening) => rekening['id'] != rekeningAsalId)
                          .map(
                            (rekening) => DropdownMenuItem(
                              value: rekening['id'] as int,
                              child: Text(rekening['nama'].toString()),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setModalState(() => rekeningTujuanId = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('nominal-transfer'),
                      controller: nominalController,
                      keyboardType: TextInputType.number,
                      inputFormatters: const [_PemformatNominalInput()],
                      decoration: InputDecoration(
                        labelText: teksLokal(context, 'Nominal (Rp)'),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: keteranganController,
                      decoration: InputDecoration(
                        labelText: teksLokal(context, 'Keterangan'),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      key: const Key('tanggal-transfer'),
                      onPressed: () async {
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
                    if (pesanError != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        pesanError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    FilledButton(
                      key: const Key('simpan-transfer'),
                      onPressed: () async {
                        final nominal = int.tryParse(
                          nominalController.text.replaceAll('.', '').trim(),
                        );
                        if (nominal == null || nominal <= 0) {
                          setModalState(
                            () => pesanError = 'Masukkan nominal yang valid.',
                          );
                          return;
                        }
                        try {
                          await _dbHelper.pindahkanSaldo(
                            rekeningAsalId: rekeningAsalId,
                            rekeningTujuanId: rekeningTujuanId,
                            nominal: nominal,
                            tanggal: DateFormat('yyyy-MM-dd')
                                .format(tanggalTerpilih),
                            keterangan: keteranganController.text,
                          );
                          _autoBackup.jadwalkanAutoBackup();
                          if (!mounted || !sheetContext.mounted) return;
                          Navigator.pop(sheetContext);
                          await _muatData();
                        } on ArgumentError catch (error) {
                          if (sheetContext.mounted) {
                            setModalState(
                              () => pesanError = error.message.toString(),
                            );
                          }
                        } on StateError catch (error) {
                          if (sheetContext.mounted) {
                            setModalState(
                              () => pesanError = error.message.toString(),
                            );
                          }
                        } on DatabaseException {
                          if (sheetContext.mounted) {
                            setModalState(
                              () => pesanError =
                                  'Pemindahan saldo gagal disimpan. Coba lagi.',
                            );
                          }
                        }
                      },
                      child: const Text.label('Pindahkan Saldo'),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    nominalController.dispose();
    keteranganController.dispose();
  }
}
