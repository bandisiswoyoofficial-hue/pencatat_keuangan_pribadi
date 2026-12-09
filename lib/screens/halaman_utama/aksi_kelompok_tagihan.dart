part of '../aplikasi_keuangan.dart';

extension _AksiKelompokTagihan on _HalamanUtamaState {
  Future<void> _ubahKontakKelompok(
    BuildContext halaman,
    String kunci,
    String nama,
  ) async {
    final nomorAwal = _transaksiTagihan
        .where(
          (item) =>
              _kunciNamaTagihan(item['nama_orang']?.toString() ?? '') == kunci,
        )
        .map((item) => item['nomor_hp']?.toString().trim() ?? '')
        .firstWhere((item) => item.isNotEmpty, orElse: () => '');
    final nomorController = TextEditingController(text: nomorAwal);
    var menyimpan = false;
    String? pesanError;
    await showDialog<void>(
      context: halaman,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => PopScope(
          canPop: !menyimpan,
          child: AlertDialog(
            title: Text('${teksLokal(context, 'Kontak')} $nama'),
            content: TextField(
              key: const Key('nomor-hp-transaksi'),
              controller: nomorController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: teksLokal(context, 'Nomor HP / WhatsApp'),
                errorText: pesanError,
                suffixIcon: IconButton(
                  key: const Key('pilih-kontak-transaksi'),
                  tooltip: teksLokal(context, 'Pilih dari kontak'),
                  onPressed: () async {
                    final hasil = await _pilihKontak(dialogContext);
                    if (hasil == null) return;
                    nomorController.text = hasil.nomor ?? '';
                    setDialogState(
                      () => pesanError = hasil.nomor == null
                          ? 'Kontak ini tidak memiliki nomor HP.'
                          : null,
                    );
                  },
                  icon: const Icon(Icons.contacts_outlined),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: menyimpan
                    ? null
                    : () => Navigator.pop(dialogContext),
                child: const Text.label('Batal'),
              ),
              FilledButton(
                key: const Key('simpan-kontak-kelompok-tagihan'),
                onPressed: menyimpan
                    ? null
                    : () async {
                        final nomor = nomorController.text.trim();
                        if (nomor.isNotEmpty && !nomorWhatsappValid(nomor)) {
                          setDialogState(
                            () => pesanError = 'Nomor HP tidak valid.',
                          );
                          return;
                        }
                        setDialogState(() {
                          menyimpan = true;
                          pesanError = null;
                        });
                        try {
                          await _dbHelper.simpanNomorOrangTagihan(nama, nomor);
                          await _muatDataSetelahPerubahan();
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext);
                          }
                        } catch (_) {
                          if (dialogContext.mounted) {
                            setDialogState(() {
                              menyimpan = false;
                              pesanError = 'Nomor gagal disimpan. Coba lagi.';
                            });
                          }
                        }
                      },
                child: const Text.label('Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<String?> _ubahNamaKelompok(
    BuildContext halaman,
    String kunci,
    String nama,
  ) async {
    var namaInput = kunci.isEmpty ? '' : nama;
    final namaController = TextEditingController(text: namaInput);
    var menyimpan = false;
    String? pesanError;
    final hasil = await showDialog<String>(
      context: halaman,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => PopScope(
          canPop: !menyimpan,
          child: AlertDialog(
            title: const Text.label('Ubah nama orang'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    key: const Key('nama-kelompok-tagihan'),
                    controller: namaController,
                    onChanged: (value) => namaInput = value,
                    decoration: InputDecoration(
                      labelText: teksLokal(context, 'Nama Orang'),
                      errorText: pesanError,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text.label(
                    'Nama akan diubah pada semua hutang dan piutang orang ini.',
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: menyimpan
                    ? null
                    : () => Navigator.pop(dialogContext),
                child: const Text.label('Batal'),
              ),
              FilledButton(
                key: const Key('simpan-nama-kelompok-tagihan'),
                onPressed: menyimpan
                    ? null
                    : () async {
                        final namaBaru = namaInput.trim();
                        final kunciBaru = _kunciNamaTagihan(namaBaru);
                        if (namaBaru.isEmpty) {
                          setDialogState(
                            () => pesanError = 'Nama orang tidak boleh kosong.',
                          );
                          return;
                        }
                        if (kunciBaru != kunci &&
                            _transaksiTagihan.any(
                              (item) =>
                                  _kunciNamaTagihan(
                                    item['nama_orang']?.toString() ?? '',
                                  ) ==
                                  kunciBaru,
                            )) {
                          setDialogState(
                            () => pesanError = 'Nama orang sudah digunakan.',
                          );
                          return;
                        }
                        setDialogState(() {
                          menyimpan = true;
                          pesanError = null;
                        });
                        var tersimpan = false;
                        try {
                          final ubah =
                              widget.ubahNamaOrangTagihan ??
                              _dbHelper.ubahNamaOrangTagihan;
                          if (await ubah(kunci, namaBaru) < 1) {
                            throw StateError(
                              'Catatan orang ini tidak ditemukan.',
                            );
                          }
                          tersimpan = true;
                          if (widget.muatTransaksi == null) {
                            _autoBackup.jadwalkanAutoBackup();
                          }
                          if (!mounted) return;
                          _perbaruiTampilan(() {
                            _semuaData = _semuaData.map((item) {
                              final tagihan =
                                  item['jenis'] == 'hutang' ||
                                  item['jenis'] == 'piutang';
                              return tagihan &&
                                      _kunciNamaTagihan(
                                            item['nama_orang']?.toString() ??
                                                '',
                                          ) ==
                                          kunci
                                  ? {...item, 'nama_orang': namaBaru}
                                  : item;
                            }).toList();
                          });
                          await _muatData();
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext, namaBaru);
                          }
                        } on ArgumentError catch (error) {
                          if (dialogContext.mounted) {
                            if (tersimpan) {
                              Navigator.pop(dialogContext, namaBaru);
                              _laporkanKesalahanNotifikasi(
                                'Nama berhasil diubah, tetapi data gagal diperbarui.',
                              );
                            } else {
                              setDialogState(
                                () => pesanError = error.message.toString(),
                              );
                            }
                          }
                        } on StateError catch (error) {
                          if (dialogContext.mounted) {
                            if (tersimpan) {
                              Navigator.pop(dialogContext, namaBaru);
                              _laporkanKesalahanNotifikasi(
                                'Nama berhasil diubah, tetapi data gagal diperbarui.',
                              );
                            } else {
                              setDialogState(
                                () => pesanError = error.message.toString(),
                              );
                            }
                          }
                        } on DatabaseException {
                          if (dialogContext.mounted) {
                            if (tersimpan) {
                              Navigator.pop(dialogContext, namaBaru);
                              _laporkanKesalahanNotifikasi(
                                'Nama berhasil diubah, tetapi data gagal diperbarui.',
                              );
                            } else {
                              setDialogState(
                                () => pesanError =
                                    'Nama orang gagal diubah. Coba lagi.',
                              );
                            }
                          }
                        } finally {
                          if (dialogContext.mounted) {
                            setDialogState(() => menyimpan = false);
                          }
                        }
                      },
                child: const Text.label('Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
    return hasil;
  }

  Future<void> _hapusKelompokTagihan(
    BuildContext halaman,
    String kunci,
    String nama,
    String jenis,
    int siklus,
  ) async {
    if (_kelompokTagihanDiproses.contains(kunci)) return;
    _perbaruiTampilan(() => _kelompokTagihanDiproses.add(kunci));
    var dihapus = false;
    try {
      final konfirmasi = await showDialog<bool>(
        context: halaman,
        builder: (context) => AlertDialog(
          title: const Text.label('Hapus kelompok tagihan?'),
          content: Text(
            '${teksLokal(context, 'Seluruh transaksi dan riwayat pembayaran pada kelompok ini untuk')} '
            '$nama ${teksLokal(context, 'akan dihapus permanen.')}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text.label('Batal'),
            ),
            TextButton(
              key: const Key('konfirmasi-hapus-kelompok-tagihan'),
              onPressed: () => Navigator.pop(context, true),
              child: const Text.label('Hapus'),
            ),
          ],
        ),
      );
      if (konfirmasi != true || !mounted || !halaman.mounted) return;
      final hapus = widget.hapusTagihanOrang ?? _dbHelper.hapusSiklusTagihan;
      if (await hapus(kunci, jenis, siklus) < 1) {
        throw StateError('Catatan orang ini tidak ditemukan.');
      }
      dihapus = true;
      if (widget.muatTransaksi == null) {
        _autoBackup.jadwalkanAutoBackup();
      }
      if (!mounted) return;
      _perbaruiTampilan(() {
        final ids = _transaksiTagihan
            .where(
              (item) =>
                  _kunciNamaTagihan(item['nama_orang']?.toString() ?? '') ==
                      kunci &&
                  item['jenis'] == jenis &&
                  (item['siklus_tagihan'] as int? ?? 0) == siklus,
            )
            .map((item) => item['id'])
            .whereType<int>()
            .toSet();
        _semuaData = _semuaData
            .where((item) => !ids.contains(item['id']))
            .toList();
        _semuaAngsuran = _semuaAngsuran
            .where((item) => !ids.contains(item['transaksi_id']))
            .toList();
        _riwayatCicilan.removeWhere((id, _) => ids.contains(id));
      });
      await _muatData();
    } on ArgumentError catch (error) {
      if (mounted) {
        _laporkanKesalahanNotifikasi(
          dihapus
              ? 'Catatan dihapus, tetapi data gagal diperbarui.'
              : error.message.toString(),
        );
      }
    } on StateError catch (error) {
      if (mounted) {
        _laporkanKesalahanNotifikasi(
          dihapus
              ? 'Catatan dihapus, tetapi data gagal diperbarui.'
              : error.message.toString(),
        );
      }
    } on DatabaseException {
      if (mounted) {
        _laporkanKesalahanNotifikasi(
          dihapus
              ? 'Catatan dihapus, tetapi data gagal diperbarui.'
              : 'Catatan orang gagal dihapus. Coba lagi.',
        );
      }
    } finally {
      if (mounted) {
        _perbaruiTampilan(() => _kelompokTagihanDiproses.remove(kunci));
      }
      if (dihapus &&
          halaman.mounted &&
          ModalRoute.of(halaman)?.isCurrent == true) {
        Navigator.of(halaman).pop();
      }
    }
  }
}
