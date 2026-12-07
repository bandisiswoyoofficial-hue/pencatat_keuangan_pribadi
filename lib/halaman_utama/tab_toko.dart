part of '../aplikasi_keuangan.dart';

extension _TokoHalamanUtama on _HalamanUtamaState {
  Widget _buildTabToko() {
    final sekarang = DateTime.now();
    final warna = Theme.of(context).colorScheme;
    final hari = _penjualan.where((item) {
      final tanggal = parseTanggalTransaksi(item['tanggal']);
      return tanggal != null &&
          tanggal.year == sekarang.year &&
          tanggal.month == sekarang.month &&
          tanggal.day == sekarang.day;
    }).toList();
    final bulan = _penjualan.where((item) {
      final tanggal = parseTanggalTransaksi(item['tanggal']);
      return tanggal != null &&
          tanggal.year == sekarang.year &&
          tanggal.month == sekarang.month;
    }).toList();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton.icon(
            key: const Key('buka-rekap-toko'),
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => ListenableBuilder(
                  listenable: _versiData,
                  builder: (context, _) =>
                      _HalamanDetailRekapToko(penjualan: _penjualan),
                ),
              ),
            ),
            icon: const Icon(Icons.analytics_outlined),
            label: const Text.label('Rekap / Laporan'),
          ),
        ),
        _ringkasanToko(
          'Hari ini',
          hari,
          warna.primaryContainer,
          warna.onPrimaryContainer,
        ),
        _ringkasanToko(
          'Bulan ini',
          bulan,
          warna.secondaryContainer,
          warna.onSecondaryContainer,
        ),
        Row(
          children: [
            Expanded(
              child: Text.label(
                'Riwayat penjualan',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            TextButton.icon(
              key: const Key('daftar-produk'),
              onPressed: _tampilkanDaftarProduk,
              icon: const Icon(Icons.inventory_2_outlined),
              label: const Text.label('Daftar Produk'),
            ),
          ],
        ),
        if (_penjualan.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text.label('Belum ada penjualan.')),
          ),
        for (final item in _penjualan)
          Card(
            key: ValueKey('penjualan-${item['id']}'),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _detailPenjualan(item),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: _tanggalRiwayat(
                        item['tanggal'],
                        jenis: 'penjualan',
                        id: item['id'] as int,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            item['produk'] as String,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '${teksLokal(context, item['status_lunas'] == 1 ? 'Lunas' : 'Kasbon')}'
                            '${item['nama_pembeli'] == null ? '' : ' · ${item['nama_pembeli']}'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          Text(
                            _formatRupiah.format(item['harga_jual']),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 80),
      ],
    );
  }

  Widget _ringkasanToko(
    String judul,
    List<Map<String, dynamic>> data,
    Color warnaHeader,
    Color warnaTeks,
  ) {
    final omzet = data.fold<int>(
      0,
      (total, item) => total + (item['harga_jual'] as int),
    );
    final modal = data.fold<int>(
      0,
      (total, item) => total + (item['harga_modal'] as int),
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            key: ValueKey('header-ringkasan-toko-$judul'),
            color: warnaHeader,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Text.label(
              judul,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(color: warnaTeks, fontWeight: FontWeight.bold),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                for (final baris in [
                  ('Omzet', omzet),
                  ('Total Modal', modal),
                  ('Laba Bersih', omzet - modal),
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        Expanded(child: Text.label(baris.$1)),
                        Text(_formatRupiah.format(baris.$2)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _detailPenjualan(Map<String, dynamic> item) async {
    final id = item['id'] as int;
    await showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(item['produk'] as String),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${teksLokal(dialog, 'Harga Modal')}: ${_formatRupiah.format(item['harga_modal'])}',
            ),
            Text(
              '${teksLokal(dialog, 'Harga Jual')}: ${_formatRupiah.format(item['harga_jual'])}',
            ),
            Text(
              '${teksLokal(dialog, 'Tanggal')}: ${_formatTanggal(item['tanggal'])}',
            ),
            Text(
              teksLokal(dialog, item['status_lunas'] == 1 ? 'Lunas' : 'Kasbon'),
            ),
            if (item['nama_pembeli'] != null)
              Text(item['nama_pembeli'] as String),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text.label('Tutup'),
          ),
          if (transaksiMasihDalamBatasEdit(item['dibuat_pada'])) ...[
            TextButton(
              key: Key('hapus-penjualan-$id'),
              onPressed: () async {
                Navigator.pop(dialog);
                await _hapusPenjualan(item);
              },
              child: const Text.label('Hapus'),
            ),
            FilledButton(
              key: Key('ubah-penjualan-$id'),
              onPressed: () {
                Navigator.pop(dialog);
                _tampilkanFormPenjualan(item);
              },
              child: const Text.label('Ubah'),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _hapusPenjualan(Map<String, dynamic> item) async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text.label('Hapus penjualan?'),
        content: const Text.label('Saldo dan piutang terkait akan dibatalkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text.label('Batal'),
          ),
          FilledButton(
            key: const Key('konfirmasi-hapus-penjualan'),
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text.label('Hapus'),
          ),
        ],
      ),
    );
    if (setuju != true || !mounted) return;
    var dihapus = false;
    try {
      await _dbHelper.hapusPenjualan(item['id'] as int);
      dihapus = true;
      await _muatDataSetelahPerubahan();
    } on StateError catch (error) {
      if (mounted) {
        _pesanToko(
          dihapus
              ? 'Data dihapus, tetapi gagal dimuat ulang.'
              : error.message.toString(),
        );
      }
    } on DatabaseException {
      if (mounted) {
        _pesanToko(
          dihapus
              ? 'Data dihapus, tetapi gagal dimuat ulang.'
              : 'Penjualan gagal dihapus.',
        );
      }
    }
  }

  void _pesanToko(String pesan) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text.label(pesan)));
  }

  Future<void> _tampilkanFormPenjualan([Map<String, dynamic>? item]) async {
    final nama = TextEditingController(text: item?['produk'] as String?);
    final qtyAwal = item?['qty'] as int? ?? 1;
    final jumlah = TextEditingController(text: qtyAwal.toString());
    final modal = TextEditingController(
      text: item == null
          ? null
          : ((item['harga_modal'] as int) ~/ qtyAwal).toString(),
    );
    final jual = TextEditingController(
      text: item == null
          ? null
          : ((item['harga_jual'] as int) ~/ qtyAwal).toString(),
    );
    final pembeli = TextEditingController(
      text: item?['nama_pembeli'] as String?,
    );
    var tanggal = parseTanggalTransaksi(item?['tanggal']) ?? DateTime.now();
    var lunas = item?['status_lunas'] != 0;
    var rekeningModal =
        item?['rekening_modal_id'] as int? ??
        (_rekening.isEmpty ? null : _rekening.first['id'] as int);
    var rekeningTujuan =
        item?['rekening_tujuan_id'] as int? ??
        (_rekening.isEmpty ? null : _rekening.first['id'] as int);
    var simpanKatalog = true;
    var tampilSaran = false;
    var tampilSaranPembeli = false;
    var potongModal = item == null || item['potong_rekening_modal'] == 1;
    Map<String, dynamic>? produkFisik(String teks) {
      final kunci = kunciNamaTagihan(teks);
      if (item != null && kunci == kunciNamaTagihan(item['produk'] as String)) {
        final id = item['produk_fisik_id'];
        for (final produk in _produkJualan) {
          if (produk['id'] == id && id != null) return produk;
        }
        return null;
      }
      for (final produk in _produkJualan) {
        if (produk['is_produk_fisik'] == 1 &&
            kunciNamaTagihan(produk['nama'] as String) == kunci) {
          return produk;
        }
      }
      return null;
    }

    String identitas(String teks) => produkFisik(teks) != null
        ? 'fisik:${produkFisik(teks)!['id']}'
        : 'digital:${kunciNamaTagihan(teks)}';
    var identitasProduk = identitas(nama.text);
    void sesuaikanProduk() {
      final baru = identitas(nama.text);
      if (baru != identitasProduk) {
        identitasProduk = baru;
        jumlah.text = '1';
        potongModal = produkFisik(nama.text) == null;
      }
    }

    var menyimpan = false;
    var tersimpan = false;
    String? error;
    ModalRoute<void>? rute;
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (sheet) {
          rute = ModalRoute.of<void>(sheet);
          return StatefulBuilder(
            builder: (context, ubah) {
              bool sheetAktif() =>
                  sheet.mounted && ModalRoute.of(sheet)?.isCurrent == true;
              void tampilError(String pesan) {
                if (sheetAktif()) {
                  ubah(() => error = pesan);
                } else if (mounted) {
                  _pesanToko(pesan);
                }
              }

              final saranAwalan = <Map<String, dynamic>>[];
              final saranLainnya = <Map<String, dynamic>>[];
              final kataProduk = nama.text.trim().toLowerCase();
              if (tampilSaran && kataProduk.isNotEmpty) {
                for (final produk in _produkJualan) {
                  final namaProduk = (produk['nama'] as String).toLowerCase();
                  if (namaProduk.startsWith(kataProduk)) {
                    saranAwalan.add(produk);
                    if (saranAwalan.length == 20) break;
                  } else if (namaProduk.contains(kataProduk) &&
                      saranLainnya.length < 20) {
                    saranLainnya.add(produk);
                  }
                }
              }
              final saran = [...saranAwalan, ...saranLainnya].take(20).toList();
              final fisik = produkFisik(nama.text);
              const maksimum = 9223372036854775807;
              final stok = fisik?['stok'] as int?;
              final stokLama =
                  fisik != null && item?['produk_fisik_id'] == fisik['id']
                  ? qtyAwal
                  : 0;
              final stokTersedia = fisik == null
                  ? null
                  : stok! > maksimum - stokLama
                  ? maksimum
                  : stok + stokLama;
              final qty = int.tryParse(jumlah.text.replaceAll('.', ''));
              final hargaModal = int.tryParse(modal.text.replaceAll('.', ''));
              final hargaJual = int.tryParse(jual.text.replaceAll('.', ''));
              int? total(int? harga) =>
                  harga != null &&
                      qty != null &&
                      qty > 0 &&
                      harga <= maksimum ~/ qty
                  ? harga * qty
                  : null;
              final namaOrang = <String, String>{};
              for (final transaksi in _semuaData) {
                final nama = transaksi['nama_orang'];
                if (nama is! String || nama.trim().isEmpty) continue;
                namaOrang.putIfAbsent(
                  kunciNamaTagihan(nama),
                  () => nama.trim(),
                );
              }
              final kunciPembeli = kunciNamaTagihan(pembeli.text);
              final saranPembeli = tampilSaranPembeli && kunciPembeli.isNotEmpty
                  ? (namaOrang.entries
                        .where((entry) => entry.key.contains(kunciPembeli))
                        .toList()
                      ..sort((a, b) => a.key.compareTo(b.key)))
                  : <MapEntry<String, String>>[];
              Widget rekeningField(
                String label,
                String key,
                int? nilai,
                ValueChanged<int?> onChanged,
              ) => DropdownButtonFormField<int>(
                key: Key(key),
                initialValue: nilai,
                decoration: InputDecoration(
                  labelText: teksLokal(context, label),
                  border: const OutlineInputBorder(),
                ),
                items: _rekening
                    .map(
                      (r) => DropdownMenuItem<int>(
                        value: r['id'] as int,
                        child: Text(r['nama'] as String),
                      ),
                    )
                    .toList(),
                onChanged: menyimpan ? null : onChanged,
              );
              Widget hargaField(
                TextEditingController controller,
                String label,
                String key,
              ) => TextField(
                key: Key(key),
                controller: controller,
                enabled: !menyimpan,
                keyboardType: TextInputType.number,
                inputFormatters: const [_PemformatNominalInput()],
                onChanged: (_) => ubah(() {}),
                decoration: InputDecoration(
                  labelText: teksLokal(context, label),
                  border: const OutlineInputBorder(),
                ),
              );
              return Padding(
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
                        item == null ? 'Tambah penjualan' : 'Ubah penjualan',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        key: const Key('nama-produk-penjualan'),
                        controller: nama,
                        enabled: !menyimpan,
                        onChanged: (_) => ubah(() {
                          tampilSaran = true;
                          sesuaikanProduk();
                        }),
                        decoration: InputDecoration(
                          labelText: teksLokal(context, 'Nama Produk'),
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      if (saran.isNotEmpty)
                        ConstrainedBox(
                          key: const Key('batas-saran-produk'),
                          constraints: const BoxConstraints(maxHeight: 180),
                          child: ListView.builder(
                            key: ValueKey('daftar-saran-produk-$kataProduk'),
                            primary: false,
                            shrinkWrap: true,
                            itemCount: saran.length,
                            itemBuilder: (context, index) {
                              final produk = saran[index];
                              return ListTile(
                                key: ValueKey('saran-produk-${produk['id']}'),
                                title: Text(produk['nama'] as String),
                                subtitle: Text(
                                  '${_formatRupiah.format(produk['harga_jual_default'])}'
                                  '${produk['is_produk_fisik'] == 1 ? ' · ${teksLokal(context, produk['stok'] == 0 ? 'Stok Habis' : 'Sisa stok')}: ${produk['stok']}' : ''}',
                                ),
                                onTap: menyimpan
                                    ? null
                                    : () => ubah(() {
                                        nama.text = produk['nama'] as String;
                                        sesuaikanProduk();
                                        modal.text =
                                            produk['harga_modal_default']
                                                .toString();
                                        jual.text = produk['harga_jual_default']
                                            .toString();
                                        tampilSaran = false;
                                      }),
                              );
                            },
                          ),
                        ),
                      const SizedBox(height: 12),
                      rekeningField(
                        'Rekening Sumber Modal',
                        'rekening-modal-toko',
                        rekeningModal,
                        (value) => ubah(() => rekeningModal = value),
                      ),
                      const SizedBox(height: 12),
                      hargaField(modal, 'Harga Modal', 'harga-modal-toko'),
                      const SizedBox(height: 12),
                      hargaField(jual, 'Harga Jual', 'harga-jual-toko'),
                      const SizedBox(height: 12),
                      if (fisik != null ||
                          (item != null &&
                              qtyAwal > 1 &&
                              identitasProduk ==
                                  identitas(item['produk'] as String))) ...[
                        if (fisik != null)
                          Text(
                            '${teksLokal(context, stokTersedia == 0 ? 'Stok Habis' : 'Sisa stok')}: $stokTersedia',
                            key: const Key('stok-tersedia-toko'),
                          ),
                        TextField(
                          key: const Key('jumlah-penjualan'),
                          controller: jumlah,
                          enabled: !menyimpan,
                          keyboardType: TextInputType.number,
                          inputFormatters: const [_PemformatNominalInput()],
                          onChanged: (_) => ubah(() {}),
                          decoration: InputDecoration(
                            labelText: teksLokal(context, 'Jumlah'),
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      Text(
                        '${teksLokal(context, 'Total Modal')}: ${total(hargaModal) == null ? '-' : _formatRupiah.format(total(hargaModal))}',
                        key: const Key('total-modal-penjualan'),
                      ),
                      Text(
                        '${teksLokal(context, 'Total Jual')}: ${total(hargaJual) == null ? '-' : _formatRupiah.format(total(hargaJual))}',
                        key: const Key('total-jual-penjualan'),
                      ),
                      SwitchListTile(
                        key: const Key('potong-rekening-modal'),
                        contentPadding: EdgeInsets.zero,
                        title: const Text.label('Potong rekening modal'),
                        value: potongModal,
                        onChanged: menyimpan
                            ? null
                            : (value) => ubah(() => potongModal = value),
                      ),
                      DropdownButtonFormField<bool>(
                        key: const Key('status-penjualan'),
                        initialValue: lunas,
                        decoration: InputDecoration(
                          labelText: teksLokal(context, 'Status Pembayaran'),
                          border: const OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: true,
                            child: Text.label('Lunas'),
                          ),
                          DropdownMenuItem(
                            value: false,
                            child: Text.label('Kasbon'),
                          ),
                        ],
                        onChanged: menyimpan
                            ? null
                            : (value) => ubah(() => lunas = value ?? lunas),
                      ),
                      const SizedBox(height: 12),
                      if (lunas)
                        rekeningField(
                          'Rekening Tujuan Terima',
                          'rekening-tujuan-toko',
                          rekeningTujuan,
                          (value) => ubah(() => rekeningTujuan = value),
                        )
                      else
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              key: const Key('nama-pembeli-toko'),
                              controller: pembeli,
                              enabled: !menyimpan,
                              onChanged: (_) =>
                                  ubah(() => tampilSaranPembeli = true),
                              decoration: InputDecoration(
                                labelText: teksLokal(context, 'Nama Pembeli'),
                                border: const OutlineInputBorder(),
                              ),
                            ),
                            if (saranPembeli.isNotEmpty)
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxHeight: 180,
                                ),
                                child: ListView(
                                  shrinkWrap: true,
                                  children: [
                                    for (final orang in saranPembeli)
                                      ListTile(
                                        key: ValueKey(
                                          'saran-pembeli-${orang.key}',
                                        ),
                                        title: Text(orang.value),
                                        onTap: menyimpan
                                            ? null
                                            : () => ubah(() {
                                                pembeli.text = orang.value;
                                                tampilSaranPembeli = false;
                                              }),
                                      ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      CheckboxListTile(
                        key: const Key('simpan-ke-katalog'),
                        value: simpanKatalog,
                        contentPadding: EdgeInsets.zero,
                        title: const Text.label('Simpan ke daftar produk'),
                        onChanged: menyimpan
                            ? null
                            : (value) =>
                                  ubah(() => simpanKatalog = value ?? false),
                      ),
                      TextButton.icon(
                        key: const Key('tanggal-penjualan'),
                        onPressed: menyimpan
                            ? null
                            : () async {
                                final dipilih = await showDatePicker(
                                  context: context,
                                  initialDate: tanggal,
                                  firstDate: DateTime(2000),
                                  lastDate: DateTime(2100),
                                );
                                if (dipilih != null && sheet.mounted) {
                                  ubah(() => tanggal = dipilih);
                                }
                              },
                        icon: const Icon(Icons.calendar_today),
                        label: Text(
                          '${teksLokal(context, 'Tanggal')}: ${DateFormat('yyyy-MM-dd').format(tanggal)}',
                        ),
                      ),
                      if (error != null)
                        Text.label(
                          error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      FilledButton(
                        key: const Key('simpan-penjualan'),
                        onPressed: menyimpan
                            ? null
                            : () async {
                                final hargaModal = int.tryParse(
                                  modal.text.replaceAll('.', ''),
                                );
                                final hargaJual = int.tryParse(
                                  jual.text.replaceAll('.', ''),
                                );
                                if (nama.text.trim().isEmpty ||
                                    hargaModal == null ||
                                    hargaModal < 0 ||
                                    hargaJual == null ||
                                    hargaJual <= 0 ||
                                    qty == null ||
                                    qty <= 0 ||
                                    total(hargaModal) == null ||
                                    total(hargaJual) == null ||
                                    rekeningModal == null ||
                                    (lunas
                                        ? rekeningTujuan == null
                                        : pembeli.text.trim().isEmpty)) {
                                  ubah(
                                    () => error =
                                        'Isi data penjualan yang valid.',
                                  );
                                  return;
                                }
                                if (stokTersedia != null &&
                                    qty > stokTersedia) {
                                  ubah(
                                    () =>
                                        error = 'Stok produk tidak mencukupi.',
                                  );
                                  return;
                                }
                                ubah(() {
                                  menyimpan = true;
                                  error = null;
                                });
                                try {
                                  await _dbHelper.simpanPenjualan(
                                    id: item?['id'] as int?,
                                    produk: nama.text,
                                    hargaModal: hargaModal,
                                    hargaJual: hargaJual,
                                    rekeningModalId: rekeningModal!,
                                    statusLunas: lunas,
                                    rekeningTujuanId: lunas
                                        ? rekeningTujuan
                                        : null,
                                    namaPembeli: lunas ? null : pembeli.text,
                                    tanggal: DateFormat('yyyy-MM-dd')
                                        .format(tanggal),
                                    simpanKeKatalog: simpanKatalog,
                                    qty: qty,
                                    potongRekeningModal: potongModal,
                                  );
                                  tersimpan = true;
                                  _autoBackup.jadwalkanAutoBackup();
                                  if (sheet.mounted && sheetAktif()) {
                                    Navigator.pop(sheet);
                                  }
                                  await _muatData();
                                } on StateError catch (e) {
                                  if (tersimpan && mounted) {
                                    _pesanToko(
                                      'Data tersimpan, tetapi gagal dimuat ulang.',
                                    );
                                  } else {
                                    tampilError(e.message.toString());
                                  }
                                } on ArgumentError catch (e) {
                                  if (tersimpan && mounted) {
                                    _pesanToko(
                                      'Data tersimpan, tetapi gagal dimuat ulang.',
                                    );
                                  } else {
                                    tampilError(e.message.toString());
                                  }
                                } on DatabaseException {
                                  if (tersimpan && mounted) {
                                    _pesanToko(
                                      'Data tersimpan, tetapi gagal dimuat ulang.',
                                    );
                                  } else {
                                    tampilError('Penjualan gagal disimpan.');
                                  }
                                } finally {
                                  if (!tersimpan && sheetAktif()) {
                                    ubah(() => menyimpan = false);
                                  }
                                }
                              },
                        child: const Text.label('Simpan'),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      );
      await rute?.completed;
    } finally {
      nama.dispose();
      modal.dispose();
      jual.dispose();
      jumlah.dispose();
      pembeli.dispose();
    }
  }

  Future<void> _tampilkanDaftarProduk() async {
    _perbaruiTampilan(() => _memuatUlangKatalog = true);
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => _HalamanDaftarProduk(
            dbHelper: _dbHelper,
            jadwalkanAutoBackup: _autoBackup.jadwalkanAutoBackup,
          ),
        ),
      );
      if (!mounted) return;
      await _muatData();
    } on DatabaseException {
      if (mounted) _pesanToko('Gagal memuat data.');
    } on StateError {
      if (mounted) _pesanToko('Gagal memuat data.');
    } finally {
      if (mounted) _perbaruiTampilan(() => _memuatUlangKatalog = false);
    }
  }
}
