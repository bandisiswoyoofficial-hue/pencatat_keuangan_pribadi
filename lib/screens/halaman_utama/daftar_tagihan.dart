part of '../aplikasi_keuangan.dart';

extension _DaftarTagihan on _HalamanUtamaState {
  String _kunciNamaTagihan(String nama) => kunciNamaTagihan(nama);

  bool _memilikiJadwalTagihan(Map<String, dynamic> item) => _semuaJadwalAngsuran
      .any((jadwal) => jadwal['transaksi_id'] == item['id']);

  List<Map<String, dynamic>> _pembayaranUntukKelompok(
    String kunci,
    String jenis,
    int siklus,
  ) => _semuaPembayaranKelompok
      .where(
        (item) =>
            item['nama_kunci'] == kunci &&
            item['jenis'] == jenis &&
            item['siklus_tagihan'] == siklus,
      )
      .toList();

  (int, int) _saldoKelompok(List<Map<String, dynamic>> transaksi) {
    if (transaksi.isEmpty) return (0, 0);
    final pertama = transaksi.first;
    final pembayaran = _pembayaranUntukKelompok(
      _kunciNamaTagihan(pertama['nama_orang']?.toString() ?? ''),
      pertama['jenis'] as String,
      pertama['siklus_tagihan'] as int? ?? 0,
    ).fold<int>(0, (total, item) => total + (item['nominal'] as int));
    final nonCicilan = transaksi
        .where((item) => !_memilikiJadwalTagihan(item))
        .fold<int>(0, (total, item) => total + _sisaTagihan(item));
    final cicilan = transaksi
        .where(_memilikiJadwalTagihan)
        .fold<int>(0, (total, item) => total + _sisaTagihan(item));
    return (
      cicilan + math.max(0, nonCicilan - pembayaran),
      math.max(0, pembayaran - nonCicilan),
    );
  }

  Map<(String, String, int), List<Map<String, dynamic>>> _kelompokkanTagihan(
    List<Map<String, dynamic>> transaksi,
  ) {
    final kelompok = <(String, String, int), List<Map<String, dynamic>>>{};
    for (final item in transaksi) {
      final nama = item['nama_orang']?.toString().trim() ?? '';
      final kunci = _kunciNamaTagihan(nama);
      final jenis = item['jenis'] as String;
      final siklus = item['siklus_tagihan'] as int? ?? 0;
      kelompok.putIfAbsent((kunci, jenis, siklus), () => []).add(item);
    }
    return kelompok;
  }

  ({int total, int dibayar, int sisa, int kredit, int lunasManual})
  _ringkasanPelunasanKelompok(List<Map<String, dynamic>> transaksi) {
    if (transaksi.isEmpty) {
      return (total: 0, dibayar: 0, sisa: 0, kredit: 0, lunasManual: 0);
    }
    var total = 0;
    var dibayar = 0;
    var lunasManual = 0;
    for (final item in transaksi) {
      final kewajiban = totalKewajibanTagihan(item);
      final pembayaran = item['total_terbayar'] as int? ?? 0;
      total += kewajiban;
      dibayar += pembayaran;
      if (item['ditandai_lunas'] == 1 || item['lunas'] == 1) {
        lunasManual += math.max(0, kewajiban - pembayaran);
      }
    }
    final pertama = transaksi.first;
    dibayar += _pembayaranUntukKelompok(
      _kunciNamaTagihan(pertama['nama_orang']?.toString() ?? ''),
      pertama['jenis'] as String,
      pertama['siklus_tagihan'] as int? ?? 0,
    ).fold<int>(0, (total, item) => total + (item['nominal'] as int));
    final (sisa, kredit) = _saldoKelompok(transaksi);
    return (
      total: total,
      dibayar: dibayar + lunasManual,
      sisa: sisa,
      kredit: kredit,
      lunasManual: lunasManual,
    );
  }

  Widget _buildDaftarTagihan(
    List<Map<String, dynamic>> transaksi, {
    required List<Widget> kepala,
  }) {
    final kelompok = _kelompokkanTagihan(transaksi);
    final kelompokDitampilkan = kelompok.entries.where((entry) {
      final lunas = _saldoKelompok(entry.value).$1 == 0;
      return lunas == _lihatTagihanLunas;
    }).toList();
    return ListView(
      padding: const EdgeInsets.only(bottom: 8),
      children: [
        ...kepala,
        if (kelompokDitampilkan.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Text(
                _lihatTagihanLunas
                    ? 'Belum ada transaksi yang sudah dibayar.'
                    : 'Belum ada hutang atau piutang yang belum dibayar.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        for (final entry in kelompokDitampilkan)
          _buildKartuGrupTagihan(
            entry.key.$1,
            entry.key.$2,
            entry.key.$3,
            entry.value,
          ),
      ],
    );
  }

  Widget _buildKartuGrupTagihan(
    String kunciNama,
    String jenis,
    int siklus,
    List<Map<String, dynamic>> transaksi,
  ) {
    final namaOrang =
        transaksi.first['nama_orang']?.toString().trim().isNotEmpty == true
        ? transaksi.first['nama_orang'].toString().trim()
        : 'Belum dicatat';
    final isHutang = jenis == 'hutang';
    final warnaJenis = isHutang
        ? _warnaHutang(context)
        : _warnaPiutang(context);
    final totalTagihan = _lihatTagihanLunas
        ? transaksi.fold<int>(
            0,
            (total, item) => total + totalKewajibanTagihan(item),
          )
        : _saldoKelompok(transaksi).$1;
    final opasitas = Theme.of(context).brightness == Brightness.dark
        ? 0.16
        : 0.08;

    return Card(
      color: warnaJenis.withValues(alpha: opasitas),
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: ListTile(
        key: ValueKey(
          'grup-tagihan-$kunciNama-$jenis${siklus == 0 ? '' : '-$siklus'}',
        ),
        onTap: () => _bukaDetailOrang(kunciNama, namaOrang, jenis, siklus),
        dense: true,
        visualDensity: const VisualDensity(vertical: -2),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10),
        minVerticalPadding: 4,
        leading: CircleAvatar(
          radius: 18,
          backgroundColor: warnaJenis,
          child: _ikonJenisTagihan(jenis, ukuran: 24),
        ),
        title: Text(
          namaOrang,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
        ),
        subtitle: Text(
          '${teksLokal(context, isHutang ? 'Hutang' : 'Piutang')}: '
          '${_formatRupiah.format(totalTagihan)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 11, color: warnaJenis),
        ),
        trailing: Icon(Icons.chevron_right, size: 20, color: warnaJenis),
      ),
    );
  }

  Widget _buildBarisTagihan(
    Map<String, dynamic> item, {
    required bool lihatLunas,
  }) {
    final id = item['id'] as int;
    final sisaTagihan = _sisaTagihan(item);
    final ditandaiManual = item['ditandai_lunas'] == 1;
    final sudahLunas = sisaTagihan == 0;
    final isHutang = item['jenis'] == 'hutang';
    final nonCicilanKelompok = _transaksiTagihan
        .where(
          (tagihan) =>
              tagihan['jenis'] == item['jenis'] &&
              _kunciNamaTagihan(tagihan['nama_orang']?.toString() ?? '') ==
                  _kunciNamaTagihan(item['nama_orang']?.toString() ?? '') &&
              (tagihan['siklus_tagihan'] as int? ?? 0) ==
                  (item['siklus_tagihan'] as int? ?? 0) &&
              !_memilikiJadwalTagihan(tagihan),
        )
        .toList();
    final dapatDiubah =
        transaksiDapatDiubah(item) &&
        (_memilikiJadwalTagihan(item) ||
            _saldoKelompok(nonCicilanKelompok).$1 > 0);
    final warnaJenis = isHutang
        ? _warnaHutang(context)
        : _warnaPiutang(context);
    final status = ditandaiManual
        ? 'Ditandai lunas'
        : sudahLunas
        ? 'Pembayaran'
        : _formatRupiah.format(sisaTagihan);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        key: ValueKey('hutang-piutang-$id'),
        onTap: dapatDiubah ? () => _tampilkanFormUbah(item) : null,
        dense: true,
        visualDensity: const VisualDensity(vertical: -3),
        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
        minVerticalPadding: 2,
        tileColor: isHutang
            ? (_warnaHutang(context).withValues(alpha: 0.055))
            : (_warnaPiutang(context).withValues(alpha: 0.055)),
        title: Text(
          item['judul']?.toString() ?? '',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _formatTanggal(item['tanggal']),
              key: ValueKey('tanggal-tagihan-$id'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11),
            ),
            Text(
              status,
              key: ValueKey('status-tagihan-$id'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: sudahLunas ? _warnaPembayaran(context) : warnaJenis,
              ),
            ),
          ],
        ),
        isThreeLine: true,
        titleAlignment: ListTileTitleAlignment.center,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Tooltip(
              message: teksLokal(context, isHutang ? 'Hutang' : 'Piutang'),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: (sudahLunas ? _warnaPembayaran(context) : warnaJenis)
                      .withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: _ikonJenisTagihan(
                    isHutang ? 'hutang' : 'piutang',
                    key: ValueKey('jenis-tagihan-$id'),
                    ukuran: 20,
                  ),
                ),
              ),
            ),
            if (_memilikiJadwalTagihan(item))
              IconButton(
                key: ValueKey('jadwal-tagihan-$id'),
                tooltip: teksLokal(context, 'Jadwal'),
                onPressed: () => _tampilkanFormAngsuran(item),
                icon: const Icon(Icons.event_repeat_outlined, size: 20),
              ),
            if (lihatLunas)
              IconButton(
                key: ValueKey('hapus-tagihan-$id'),
                tooltip: teksLokal(context, 'Hapus transaksi'),
                visualDensity: const VisualDensity(
                  horizontal: -4,
                  vertical: -4,
                ),
                constraints: const BoxConstraints.tightFor(
                  width: 34,
                  height: 34,
                ),
                color: _warnaIkon(context, Colors.red),
                onPressed: _menghapusTagihan.contains(id)
                    ? null
                    : () async {
                        await _hapusTransaksiTagihan(item);
                      },
                icon: const Icon(Icons.delete_outline, size: 18),
              ),
          ],
        ),
      ),
    );
  }
}
