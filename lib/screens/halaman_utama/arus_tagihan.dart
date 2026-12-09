part of '../aplikasi_keuangan.dart';

extension _ArusTagihan on _HalamanUtamaState {
  Future<bool> _tampilkanFormArusTagihan(
    String nama, {
    required String jenis,
    required bool terima,
    required int siklusTagihan,
  }) async {
    final membayar = terima == (jenis == 'piutang');
    var keterangan = '';
    var nominalInput = '';
    var tanggal = DateTime.now();
    var menyimpan = false;
    var bolehKeluar = false;
    var pengaruhiSaldo = true;
    int? rekeningTerpilih = _rekening.isEmpty
        ? null
        : _rekening.first['id'] as int;
    String? error;
    final kunciCicilan = GlobalKey<_PengaturanCicilanState>();

    final berhasil = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      builder: (modal) => StatefulBuilder(
        builder: (context, setModalState) => PopScope(
          canPop: !menyimpan || bolehKeluar,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(context).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text.label(
                    membayar
                        ? (jenis == 'hutang'
                              ? 'Bayar Hutang non-cicilan'
                              : 'Bayar Piutang non-cicilan')
                        : (jenis == 'hutang'
                              ? 'Tambah Hutang'
                              : 'Tambah Piutang'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(nama),
                  const SizedBox(height: 12),
                  _PilihanPengaruhSaldo(
                    aktif: pengaruhiSaldo,
                    rekening: _rekening,
                    rekeningTerpilih: rekeningTerpilih,
                    enabled: !menyimpan,
                    ubahPengaruh: (value) =>
                        setModalState(() => pengaruhiSaldo = value),
                    ubahRekening: (value) =>
                        setModalState(() => rekeningTerpilih = value),
                  ),
                  TextFormField(
                    key: const Key('keterangan-arus-tagihan'),
                    initialValue: keterangan,
                    enabled: !menyimpan,
                    onChanged: (value) => keterangan = value,
                    decoration: InputDecoration(
                      labelText: teksLokal(
                        context,
                        membayar
                            ? 'Keterangan pembayaran (opsional)'
                            : jenis == 'hutang'
                            ? 'Keterangan hutang baru'
                            : 'Keterangan piutang baru',
                      ),
                      hintText: membayar
                          ? teksLokal(context, 'Pembayaran')
                          : null,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const Key('nominal-arus-tagihan'),
                    initialValue: nominalInput,
                    enabled: !menyimpan,
                    onChanged: (value) =>
                        setModalState(() => nominalInput = value),
                    keyboardType: TextInputType.number,
                    inputFormatters: const [_PemformatNominalInput()],
                    decoration: InputDecoration(
                      labelText: teksLokal(context, 'Nominal (Rp)'),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  if (!membayar)
                    _PengaturanCicilan(
                      key: kunciCicilan,
                      enabled: !menyimpan,
                      nominalTotal:
                          int.tryParse(nominalInput.replaceAll('.', '')) ?? 0,
                    ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    key: const Key('tanggal-arus-tagihan'),
                    onPressed: menyimpan
                        ? null
                        : () async {
                            final dipilih = await showDatePicker(
                              context: context,
                              initialDate: tanggal,
                              firstDate: DateTime(2000),
                              lastDate: DateTime.now(),
                            );
                            if (dipilih != null && context.mounted) {
                              setModalState(() => tanggal = dipilih);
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
                  if (!membayar)
                    Text.label(
                      jenis == 'hutang'
                          ? 'Hutang baru akan ditambahkan. Cicilan terjadwal tidak berubah.'
                          : 'Piutang baru akan ditambahkan. Cicilan terjadwal tidak berubah.',
                    ),
                  if (membayar)
                    Text.label(
                      jenis == 'hutang'
                          ? 'Pembayaran tidak dapat melebihi sisa Hutang non-cicilan.'
                          : 'Pembayaran tidak dapat melebihi sisa Piutang non-cicilan.',
                    ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  FilledButton(
                    key: const Key('simpan-arus-tagihan'),
                    onPressed: menyimpan
                        ? null
                        : () async {
                            final nominal =
                                int.tryParse(
                                  nominalInput.replaceAll('.', ''),
                                ) ??
                                0;
                            if (nominal <= 0) {
                              setModalState(
                                () => error = 'Masukkan nominal yang valid.',
                              );
                              return;
                            }
                            final pengaturanCicilan = kunciCicilan.currentState;
                            final cicilanAktif =
                                pengaturanCicilan?.aktif == true;
                            final rencana = pengaturanCicilan?.hitung(nominal);
                            if (cicilanAktif &&
                                (rencana == null || rencana.jadwal.isEmpty)) {
                              setModalState(
                                () => error = 'Isi jadwal cicilan yang valid (maksimal 600 bulan).',
                              );
                              return;
                            }
                            if (!membayar && keterangan.trim().isEmpty) {
                              setModalState(
                                () => error = jenis == 'hutang'
                                    ? 'Isi keterangan untuk hutang baru.'
                                    : 'Isi keterangan untuk piutang baru.',
                              );
                              return;
                            }
                            if (pengaruhiSaldo &&
                                !_rekening.any(
                                  (item) => item['id'] == rekeningTerpilih,
                                )) {
                              setModalState(
                                () => error = teksLokal(
                                  context,
                                  'Pilih rekening yang valid.',
                                ),
                              );
                              return;
                            }
                            setModalState(() {
                              menyimpan = true;
                              error = null;
                            });
                            var tersimpan = false;
                            Future<void> tutupForm() async {
                              if (!modal.mounted) return;
                              setModalState(() => bolehKeluar = true);
                              await WidgetsBinding.instance.endOfFrame;
                              if (modal.mounted) Navigator.pop(modal, true);
                            }

                            Future<void> laporkanGagal(String pesan) async {
                              if (tersimpan) {
                                await tutupForm();
                                _laporkanKesalahanNotifikasi(
                                  'Arus uang tersimpan, tetapi data gagal diperbarui.',
                                );
                              } else if (modal.mounted) {
                                setModalState(
                                  () => error = teksLokal(context, pesan),
                                );
                              }
                            }

                            try {
                              String? buktiPembayaran;
                              if (membayar || (rencana?.uangMuka ?? 0) > 0) {
                                final konfirmasi = await _konfirmasiPembayaran(
                                  context,
                                  pertanyaan: membayar
                                      ? 'Apakah Anda yakin ingin mencatat pembayaran ini?'
                                      : 'Apakah Anda yakin ingin mencatat pembayaran uang muka ini?',
                                );
                                if (konfirmasi == null || !modal.mounted) {
                                  return;
                                }
                                buktiPembayaran = konfirmasi.bukti;
                              }
                              if (cicilanAktif && rencana != null) {
                                final transaksi = <String, dynamic>{
                                  'judul': keterangan.trim(),
                                  'nama_orang': nama,
                                  'jenis': jenis,
                                  'nominal': nominal,
                                  'tanggal': DateFormat('yyyy-MM-dd')
                                      .format(tanggal),
                                  'uang_muka': rencana.uangMuka,
                                  'catat_uang_muka': rencana.uangMuka > 0,
                                  'bukti_uang_muka': ?buktiPembayaran,
                                  'bunga_cicilan': rencana.bunga,
                                  'jadwal_angsuran': rencana.jadwal,
                                  'pengaruhi_saldo': pengaruhiSaldo ? 1 : 0,
                                  'rekening_id': pengaruhiSaldo
                                      ? rekeningTerpilih
                                      : null,
                                  'lunas': 0,
                                };
                                final simpan = widget.simpanTransaksi;
                                if (simpan != null) {
                                  await simpan(transaksi);
                                } else {
                                  await _dbHelper.tambahTransaksi(
                                    transaksi,
                                    siklusTagihan: siklusTagihan,
                                  );
                                }
                              } else {
                                final simpan =
                                    widget.catatArusTagihan ??
                                    _dbHelper.catatArusTagihan;
                                await simpan(
                                  namaOrang: nama,
                                  jenis: jenis,
                                  terima: terima,
                                  nominal: nominal,
                                  tanggal: DateFormat('yyyy-MM-dd')
                                      .format(tanggal),
                                  keterangan:
                                      membayar && keterangan.trim().isEmpty
                                      ? 'Pembayaran'
                                      : keterangan.trim(),
                                  siklusTagihan: siklusTagihan,
                                  pengaruhiSaldo: pengaruhiSaldo ? 1 : 0,
                                  rekeningId: pengaruhiSaldo
                                      ? rekeningTerpilih
                                      : null,
                                  buktiPembayaran: buktiPembayaran,
                                );
                              }
                              tersimpan = true;
                              if (widget.muatTransaksi == null) {
                                _autoBackup.jadwalkanAutoBackup();
                              }
                              if (!mounted) return;
                              for (final item in _transaksiTagihan) {
                                if (_kunciNamaTagihan(
                                      item['nama_orang']?.toString() ?? '',
                                    ) ==
                                    _kunciNamaTagihan(nama)) {
                                  _riwayatCicilan.remove(item['id']);
                                }
                              }
                              await _muatData();
                              await tutupForm();
                            } on ArgumentError catch (exception) {
                              await laporkanGagal(exception.message.toString());
                            } on StateError catch (exception) {
                              await laporkanGagal(exception.message.toString());
                            } on DatabaseException {
                              await laporkanGagal(
                                'Arus uang gagal disimpan. Coba lagi.',
                              );
                            } on PlatformException {
                              await laporkanGagal(
                                'Arus uang gagal disimpan. Coba lagi.',
                              );
                            } on FormatException {
                              await laporkanGagal(
                                'Arus uang gagal disimpan. Coba lagi.',
                              );
                            } finally {
                              if (modal.mounted) {
                                setModalState(() => menyimpan = false);
                              }
                            }
                          },
                    child: const Text.label('Simpan'),
                  ),
                  TextButton(
                    onPressed: menyimpan ? null : () => Navigator.pop(modal),
                    child: const Text.label('Batal'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return berhasil ?? false;
  }
}
