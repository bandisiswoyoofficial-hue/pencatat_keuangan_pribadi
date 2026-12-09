part of '../aplikasi_keuangan.dart';

enum _AksiMenuDetailOrang { kirimWhatsapp, ubahKontak, ubahNama, hapus }

extension _DetailOrang on _HalamanUtamaState {
  void _bukaDetailOrang(
    String kunciNama,
    String namaOrang,
    String jenisAktif,
    int siklusTagihan,
  ) {
    var kunciAktif = kunciNama;
    var namaAktif = namaOrang;
    var lihatLunas = _lihatTagihanLunas;
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => StatefulBuilder(
          builder: (halaman, setHalamanState) => ListenableBuilder(
            listenable: _versiData,
            builder: (context, _) {
              final semuaTagihan = _transaksiTagihan.where((item) {
                final nama = item['nama_orang']?.toString() ?? '';
                return _kunciNamaTagihan(nama) == kunciAktif &&
                    item['jenis'] == jenisAktif &&
                    (item['siklus_tagihan'] as int? ?? 0) == siklusTagihan;
              }).toList();
              final transaksi = lihatLunas
                  ? semuaTagihan
                        .where((item) => _sisaTagihan(item) == 0)
                        .toList()
                  : semuaTagihan
                        .where((item) => _sisaTagihan(item) > 0)
                        .toList();
              final pembayaranKelompok = _pembayaranUntukKelompok(
                kunciAktif,
                jenisAktif,
                siklusTagihan,
              );
              final nonCicilan = {
                for (final item in semuaTagihan)
                  if (!_memilikiJadwalTagihan(item)) item['id']: item,
              };
              final rincianNonCicilan = lihatLunas
                  ? _semuaAngsuran
                        .where(
                          (bayar) =>
                              nonCicilan.containsKey(bayar['transaksi_id']),
                        )
                        .toList()
                  : <Map<String, dynamic>>[];
              final kelompokPembayaran = <(bool, int), Map<String, dynamic>>{};
              for (final bayar in rincianNonCicilan) {
                final arusId = bayar['arus_pembayaran_id'] as int?;
                final kunci = (arusId != null, arusId ?? bayar['id'] as int);
                final sebelumnya = kelompokPembayaran[kunci];
                if (sebelumnya == null) {
                  kelompokPembayaran[kunci] = {
                    ...bayar,
                    'dapat_dihapus': transaksiMasihDalamBatasEdit(
                      bayar['dibuat_pada'],
                    ),
                  };
                } else {
                  sebelumnya['nominal'] =
                      (sebelumnya['nominal'] as int) +
                      (bayar['nominal'] as int);
                  sebelumnya['dapat_dihapus'] =
                      sebelumnya['dapat_dihapus'] == true &&
                      transaksiMasihDalamBatasEdit(bayar['dibuat_pada']);
                }
              }
              final pembayaranNonCicilan = kelompokPembayaran.values.toList();
              final cicilan = {
                for (final item in semuaTagihan)
                  if (_memilikiJadwalTagihan(item)) item['id']: item,
              };
              final pembayaranCicilan = lihatLunas
                  ? _semuaAngsuran
                        .where(
                          (bayar) => cicilan.containsKey(bayar['transaksi_id']),
                        )
                        .toList()
                  : <Map<String, dynamic>>[];
              int urutPembayaran(
                Map<String, dynamic> a,
                Map<String, dynamic> b,
              ) {
                final tanggal = b['tanggal'].toString().compareTo(
                  a['tanggal'].toString(),
                );
                return tanggal != 0
                    ? tanggal
                    : (b['id'] as int).compareTo(a['id'] as int);
              }

              pembayaranNonCicilan.sort(urutPembayaran);
              pembayaranCicilan.sort(urutPembayaran);
              pembayaranKelompok.sort(urutPembayaran);
              final transaksiCicilan = transaksi
                  .where(
                    (item) => _semuaJadwalAngsuran.any(
                      (jadwal) => jadwal['transaksi_id'] == item['id'],
                    ),
                  )
                  .toList();
              final transaksiTanpaCicilan = transaksi
                  .where(
                    (item) => !_semuaJadwalAngsuran.any(
                      (jadwal) => jadwal['transaksi_id'] == item['id'],
                    ),
                  )
                  .toList();
              final totalTagihan = semuaTagihan.fold<int>(
                0,
                (nilai, item) => nilai + totalKewajibanTagihan(item),
              );
              final totalTerbayar =
                  semuaTagihan.fold<int>(
                    0,
                    (nilai, item) =>
                        nilai + (item['total_terbayar'] as int? ?? 0),
                  ) +
                  pembayaranKelompok.fold<int>(
                    0,
                    (nilai, item) => nilai + (item['nominal'] as int),
                  );
              final (sisaTagihan, kreditKelompok) = _saldoKelompok(
                semuaTagihan,
              );
              final pelunasan = _ringkasanPelunasanKelompok(semuaTagihan);
              final belumLunas = sisaTagihan > 0;
              final sisaNonCicilan = _saldoKelompok(
                semuaTagihan
                    .where((item) => !_memilikiJadwalTagihan(item))
                    .toList(),
              ).$1;
              final diproses = _kelompokTagihanDiproses.contains(kunciAktif);

              Future<void> catatArus(bool terima) async {
                final berhasil = await _tampilkanFormArusTagihan(
                  namaAktif,
                  jenis: jenisAktif,
                  terima: terima,
                  siklusTagihan: siklusTagihan,
                );
                final menambahTagihan = terima != (jenisAktif == 'piutang');
                if (berhasil &&
                    menambahTagihan &&
                    !belumLunas &&
                    halaman.mounted) {
                  _perbaruiTampilan(() => _lihatTagihanLunas = false);
                  Navigator.of(halaman).pop();
                }
              }

              return Scaffold(
                key: ValueKey('detail-orang-$kunciAktif-$jenisAktif'),
                appBar: AppBar(
                  key: const Key('appbar-detail-orang'),
                  automaticallyImplyLeading: false,
                  backgroundColor: _warnaUtamaDashboard(context),
                  foregroundColor: Colors.white,
                  title: judulAppBarBerikon(
                    Icons.person_outline,
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          namaAktif,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        Text(
                          '${teksLokal(context, jenisAktif == 'hutang' ? 'Hutang' : 'Piutang')} • '
                          '${teksLokal(context, semuaTagihan.isEmpty
                              ? 'Belum ada transaksi'
                              : belumLunas
                              ? 'Belum dibayar'
                              : 'Lunas')}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: Colors.white),
                        ),
                      ],
                    ),
                    ikonKustom: IconButton(
                      key: const Key('lunasi-kelompok-tagihan'),
                      tooltip: teksLokal(
                        context,
                        'Lunasi hutang/piutang non-cicilan',
                      ),
                      padding: EdgeInsets.zero,
                      onPressed:
                          sisaNonCicilan > 0 &&
                              !diproses &&
                              kunciAktif.isNotEmpty
                          ? () => _lunasiKelompok(
                              namaAktif,
                              jenisAktif,
                              siklusTagihan,
                              sisaNonCicilan,
                            )
                          : null,
                      icon: ikonProfilBerbingkai(
                        key: const Key('ikon-profil-detail-orang'),
                      ),
                    ),
                  ),
                  actions: [
                    PopupMenuButton<_AksiMenuDetailOrang>(
                      key: const Key('menu-aksi-kelompok-tagihan'),
                      enabled: semuaTagihan.isNotEmpty && !diproses,
                      tooltip: teksLokal(context, 'Aksi lainnya'),
                      onSelected: (aksi) async {
                        switch (aksi) {
                          case _AksiMenuDetailOrang.kirimWhatsapp:
                            await _kirimTagihanWhatsapp(
                              namaAktif,
                              semuaTagihan,
                            );
                          case _AksiMenuDetailOrang.ubahKontak:
                            await _ubahKontakKelompok(
                              halaman,
                              kunciAktif,
                              namaAktif,
                            );
                          case _AksiMenuDetailOrang.ubahNama:
                            final namaBaru = await _ubahNamaKelompok(
                              halaman,
                              kunciAktif,
                              namaAktif,
                            );
                            if (namaBaru != null && halaman.mounted) {
                              setHalamanState(() {
                                namaAktif = namaBaru;
                                kunciAktif = _kunciNamaTagihan(namaBaru);
                              });
                            }
                          case _AksiMenuDetailOrang.hapus:
                            await _hapusKelompokTagihan(
                              halaman,
                              kunciAktif,
                              namaAktif,
                              jenisAktif,
                              siklusTagihan,
                            );
                        }
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          key: const Key('kirim-tagihan-whatsapp'),
                          value: _AksiMenuDetailOrang.kirimWhatsapp,
                          child: Row(
                            children: [
                              const Icon(Icons.send_outlined, size: 20),
                              const SizedBox(width: 12),
                              Flexible(
                                child: Text(
                                  teksLokal(
                                    context,
                                    'Kirim tagihan via WhatsApp',
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          key: const Key('ubah-kontak-kelompok-tagihan'),
                          value: _AksiMenuDetailOrang.ubahKontak,
                          child: Row(
                            children: [
                              const Icon(Icons.person_outline, size: 20),
                              const SizedBox(width: 12),
                              Flexible(
                                child: Text(
                                  teksLokal(
                                    context,
                                    'Tambah/ganti nomor kontak',
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          key: const Key('ubah-nama-kelompok-tagihan'),
                          value: _AksiMenuDetailOrang.ubahNama,
                          child: Row(
                            children: [
                              const Icon(Icons.edit_outlined, size: 20),
                              const SizedBox(width: 12),
                              Flexible(
                                child: Text(
                                  teksLokal(context, 'Ubah nama orang'),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          key: const Key('hapus-kelompok-tagihan'),
                          value: _AksiMenuDetailOrang.hapus,
                          child: Row(
                            children: [
                              const Icon(Icons.delete_outline, size: 20),
                              const SizedBox(width: 12),
                              Flexible(
                                child: Text(
                                  teksLokal(context, 'Hapus kelompok tagihan'),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                body: Column(
                  children: [
                    _buildRingkasanOrang(
                      context,
                      jenisAktif,
                      totalTagihan,
                      totalTerbayar,
                      sisaTagihan,
                      pelunasan.total == 0 ||
                              pelunasan.dibayar + pelunasan.sisa == 0
                          ? 0
                          : pelunasan.dibayar /
                                (pelunasan.dibayar + pelunasan.sisa),
                    ),
                    if (kreditKelompok > 0)
                      Text(
                        '${teksLokal(context, 'Kredit kelompok')}: ${_formatRupiah.format(kreditKelompok)}',
                      ),
                    if (semuaTagihan.any(
                      (item) =>
                          item['ditandai_lunas'] == 1 &&
                          (item['nominal'] as int) >
                              (item['total_terbayar'] as int? ?? 0),
                    ))
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        child: Text.label(
                          'Lunas manual mengurangi selisih tanpa mencatat arus uang.',
                        ),
                      ),
                    _buildPilihanStatusTagihan(
                      lihatLunas: lihatLunas,
                      belumLunasLabel: 'Belum dibayar',
                      lunasLabel: 'Pembayaran',
                      ubahStatus: (lunas) =>
                          setHalamanState(() => lihatLunas = lunas),
                    ),
                    Expanded(
                      child:
                          transaksi.isEmpty &&
                              pembayaranNonCicilan.isEmpty &&
                              pembayaranCicilan.isEmpty &&
                              (!lihatLunas || pembayaranKelompok.isEmpty)
                          ? Center(
                              child: Text(
                                lihatLunas
                                    ? 'Belum ada transaksi yang sudah dibayar.'
                                    : 'Belum ada hutang atau piutang yang belum dibayar.',
                              ),
                            )
                          : ListView(
                              children: [
                                if (lihatLunas &&
                                    pembayaranKelompok.isNotEmpty) ...[
                                  for (final bayar in pembayaranKelompok)
                                    _buildPembayaranKelompok(bayar),
                                ],
                                if (pembayaranNonCicilan.isNotEmpty) ...[
                                  const ListTile(
                                    leading: Icon(Icons.payments_outlined),
                                    title: Text.label('Pembayaran non-cicilan'),
                                  ),
                                  for (final bayar in pembayaranNonCicilan)
                                    _buildPembayaranOrang(
                                      bayar,
                                      nonCicilan[bayar['transaksi_id']]!,
                                      cicilan: false,
                                    ),
                                ],
                                if (pembayaranCicilan.isNotEmpty) ...[
                                  const ListTile(
                                    leading: Icon(Icons.payments_outlined),
                                    title: Text.label('Pembayaran cicilan'),
                                  ),
                                  for (final bayar in pembayaranCicilan)
                                    _buildPembayaranOrang(
                                      bayar,
                                      cicilan[bayar['transaksi_id']]!,
                                      cicilan: true,
                                    ),
                                ],
                                if (transaksiCicilan.isNotEmpty) ...[
                                  const ListTile(
                                    leading: Icon(Icons.event_repeat_outlined),
                                    title: Text.label('Dengan sistem cicilan'),
                                  ),
                                  for (final item in transaksiCicilan)
                                    _buildBarisTagihan(
                                      item,
                                      lihatLunas: lihatLunas,
                                    ),
                                ],
                                if (transaksiTanpaCicilan.isNotEmpty) ...[
                                  const ListTile(
                                    leading: Icon(Icons.receipt_long_outlined),
                                    title: Text.label('Tanpa sistem cicilan'),
                                  ),
                                  for (final item in transaksiTanpaCicilan)
                                    _buildBarisTagihan(
                                      item,
                                      lihatLunas: lihatLunas,
                                    ),
                                ],
                              ],
                            ),
                    ),
                    if (kunciAktif.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              key: ValueKey('terima-tagihan-$kunciAktif'),
                              onPressed: diproses
                                  ? null
                                  : () => catatArus(true),
                              icon: Icon(
                                Icons.add,
                                color: _warnaIkon(context, Colors.deepOrange),
                              ),
                              label: const Text.label('Terima'),
                            ),
                            OutlinedButton.icon(
                              key: ValueKey('memberi-tagihan-$kunciAktif'),
                              onPressed: diproses
                                  ? null
                                  : () => catatArus(false),
                              icon: Icon(
                                Icons.add,
                                color: _warnaIkon(context, Colors.green),
                              ),
                              label: const Text.label('Memberikan'),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildPembayaranKelompok(Map<String, dynamic> pembayaran) {
    final id = pembayaran['id'] as int;
    final keterangan = pembayaran['keterangan'] as String?;
    final dapatDihapus = transaksiMasihDalamBatasEdit(
      pembayaran['dibuat_pada'],
    );
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: ListTile(
        key: ValueKey('pembayaran-kelompok-$id'),
        dense: true,
        title: Text(
          keterangan == null ||
                  keterangan.trim().isEmpty ||
                  keterangan == 'Pembayaran'
              ? teksLokal(context, 'Pembayaran')
              : keterangan,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_formatTanggal(pembayaran['tanggal'])),
            if (pembayaran['bukti_pembayaran'] is String)
              TextButton(
                key: ValueKey('lihat-bukti-kelompok-$id'),
                onPressed: () => _lihatBuktiPembayaran(
                  context,
                  pembayaran['bukti_pembayaran'] as String,
                ),
                child: const Text.label('Lihat bukti pembayaran'),
              ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_formatRupiah.format(pembayaran['nominal'])),
            IconButton(
              key: ValueKey('hapus-pembayaran-kelompok-$id'),
              tooltip: teksLokal(
                context,
                dapatDihapus ? 'Hapus pembayaran' : 'Pembayaran hanya dapat dihapus dalam 24 jam sejak dicatat.',
              ),
              onPressed:
                  dapatDihapus && !_menghapusPembayaranKelompok.contains(id)
                  ? () => _hapusPembayaranKelompok(id)
                  : null,
              icon: const Icon(Icons.delete_outline, size: 18),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPembayaranOrang(
    Map<String, dynamic> pembayaran,
    Map<String, dynamic> transaksi, {
    required bool cicilan,
  }) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: ListTile(
        key: ValueKey(
          'pembayaran-${cicilan ? 'cicilan' : 'non-cicilan'}-${pembayaran['id']}',
        ),
        dense: true,
        title: pembayaran['arus_pembayaran_id'] != null && !cicilan
            ? const Text.label('Pembayaran non-cicilan')
            : Text(transaksi['judul'].toString()),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_formatTanggal(pembayaran['tanggal'])),
            if (pembayaran['bukti_pembayaran'] is String)
              TextButton(
                key: ValueKey('lihat-bukti-angsuran-orang-${pembayaran['id']}'),
                onPressed: () => _lihatBuktiPembayaran(
                  context,
                  pembayaran['bukti_pembayaran'] as String,
                ),
                child: const Text.label('Lihat bukti pembayaran'),
              ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _formatRupiah.format(pembayaran['nominal']),
              style: TextStyle(
                color: _warnaPembayaran(context),
                fontWeight: FontWeight.w600,
              ),
            ),
            if (!cicilan)
              IconButton(
                key: ValueKey(
                  'hapus-pembayaran-non-cicilan-${pembayaran['id']}',
                ),
                tooltip: teksLokal(
                  context,
                  pembayaran['dapat_dihapus'] == true ? 'Hapus pembayaran' : 'Pembayaran hanya dapat dihapus dalam 24 jam sejak dicatat.',
                ),
                visualDensity: const VisualDensity(
                  horizontal: -4,
                  vertical: -4,
                ),
                constraints: const BoxConstraints.tightFor(
                  width: 34,
                  height: 34,
                ),
                onPressed:
                    pembayaran['dapat_dihapus'] == true &&
                        !_menghapusPembayaran.contains(pembayaran['id'])
                    ? () => _hapusPembayaranNonCicilan(pembayaran)
                    : null,
                icon: const Icon(Icons.delete_outline, size: 18),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRingkasanOrang(
    BuildContext context,
    String jenis,
    int totalTagihan,
    int totalTerbayar,
    int sisaTagihan,
    double progres,
  ) {
    final warnaJenis = jenis == 'hutang'
        ? _warnaHutang(context)
        : _warnaPiutang(context);
    final nilai = [
      (
        jenis == 'hutang' ? 'Hutang' : 'Piutang',
        _ikonJenisTagihan(jenis, ukuran: 24),
        warnaJenis,
        totalTagihan,
      ),
      (
        'Pembayaran',
        Icon(
          Icons.check_circle_outline,
          color: _warnaPembayaran(context),
          size: 20,
        ),
        _warnaPembayaran(context),
        totalTerbayar,
      ),
      (
        'Sisa tagihan',
        Icon(
          Icons.account_balance_wallet_outlined,
          color: warnaJenis,
          size: 20,
        ),
        warnaJenis,
        sisaTagihan,
      ),
    ];
    return Card(
      margin: const EdgeInsets.fromLTRB(6, 4, 6, 6),
      color: Theme.of(context).brightness == Brightness.dark
          ? Colors.blueGrey.shade900
          : Colors.teal.shade50,
      child: Column(
        children: [
          IntrinsicHeight(
            child: Row(
              children: [
                for (var index = 0; index < nilai.length; index++) ...[
                  if (index > 0) const VerticalDivider(width: 1),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 4,
                      ),
                      child: Column(
                        children: [
                          nilai[index].$2,
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text.label(
                              nilai[index].$1,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: nilai[index].$3),
                            ),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _formatRupiah.format(nilai[index].$4),
                              key: ValueKey('ringkasan-orang-$index'),
                              style: TextStyle(
                                color: nilai[index].$3,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${teksLokal(context, 'Progres pelunasan')}: ${_formatPersen(progres)}',
                  key: const Key('persentase-pelunasan-orang'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    key: const Key('progres-pelunasan-orang'),
                    value: progres,
                    minHeight: 6,
                    color: _warnaPembayaran(context),
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
