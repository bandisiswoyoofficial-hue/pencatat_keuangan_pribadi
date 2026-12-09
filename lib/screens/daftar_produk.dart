part of 'aplikasi_keuangan.dart';

class _HalamanDaftarProduk extends StatefulWidget {
  const _HalamanDaftarProduk({
    required this.dbHelper,
    required this.jadwalkanAutoBackup,
  });

  final DBHelper dbHelper;
  final VoidCallback jadwalkanAutoBackup;

  @override
  State<_HalamanDaftarProduk> createState() => _HalamanDaftarProdukState();
}

class _HalamanDaftarProdukState extends State<_HalamanDaftarProduk> {
  final NumberFormat _formatRupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  List<Map<String, dynamic>> _produkJualan = [];
  String _pencarian = '';
  bool _memuat = true;
  bool _gagalMemuat = false;
  bool _memproses = false;

  DBHelper get _dbHelper => widget.dbHelper;

  @override
  void initState() {
    super.initState();
    _muatProduk();
  }

  Future<void> _muatProduk() async {
    if (mounted) {
      setState(() {
        _memuat = true;
        _gagalMemuat = false;
      });
    }
    try {
      final produk = await _dbHelper.ambilSemuaProdukJualan();
      if (!mounted) return;
      setState(() {
        _produkJualan = produk;
        _memuat = false;
      });
    } on DatabaseException {
      if (!mounted) return;
      setState(() {
        _memuat = false;
        _gagalMemuat = true;
      });
    } on StateError {
      if (!mounted) return;
      setState(() {
        _memuat = false;
        _gagalMemuat = true;
      });
    }
  }

  void _pesanToko(String pesan) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text.label(pesan)));
  }

  @override
  Widget build(BuildContext context) {
    final hasil = _produkJualan
        .where(
          (produk) => (produk['nama'] as String).toLowerCase().contains(
            _pencarian.trim().toLowerCase(),
          ),
        )
        .toList();
    return PopScope(
      canPop: !_memproses,
      child: AbsorbPointer(
        absorbing: _memproses,
        child: Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: judulAppBarBerikon(
              Icons.inventory_2_outlined,
              const Text.label('Daftar Produk'),
            ),
            actions: [
              IconButton(
                key: const Key('tambah-produk'),
                tooltip: teksLokal(context, 'Tambah produk'),
                onPressed: _memuat || _gagalMemuat ? null : () => _formProduk(),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  key: const Key('cari-produk'),
                  onChanged: (nilai) => setState(() => _pencarian = nilai),
                  decoration: InputDecoration(
                    labelText: teksLokal(context, 'Cari produk'),
                    prefixIcon: const Icon(Icons.search),
                  ),
                ),
              ),
              Expanded(
                child: _memuat
                    ? const Center(child: CircularProgressIndicator())
                    : _gagalMemuat
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text.label('Gagal memuat data.'),
                            TextButton(
                              onPressed: _muatProduk,
                              child: const Text.label('Coba lagi'),
                            ),
                          ],
                        ),
                      )
                    : hasil.isEmpty
                    ? Center(
                        child: Text.label(
                          _produkJualan.isEmpty
                              ? 'Belum ada produk.'
                              : 'Produk tidak ditemukan.',
                        ),
                      )
                    : ListView.builder(
                        itemCount: hasil.length,
                        itemBuilder: (context, index) {
                          final produk = hasil[index];
                          return ListTile(
                            key: ValueKey('produk-${produk['id']}'),
                            title: Text(produk['nama'] as String),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${teksLokal(context, 'Harga Modal')}: ${_formatRupiah.format(produk['harga_modal_default'])}\n'
                                  '${teksLokal(context, 'Harga Jual')}: ${_formatRupiah.format(produk['harga_jual_default'])}',
                                ),
                                if (produk['is_produk_fisik'] == 1)
                                  Chip(
                                    key: ValueKey(
                                      'stok-produk-${produk['id']}',
                                    ),
                                    label: Text(
                                      '${teksLokal(context, produk['stok'] == 0 ? 'Stok Habis' : 'Sisa stok')}: ${produk['stok']}',
                                    ),
                                  ),
                              ],
                            ),
                            onTap: () => _formProduk(produk),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (produk['is_produk_fisik'] == 1)
                                  IconButton(
                                    key: ValueKey(
                                      'restock-produk-${produk['id']}',
                                    ),
                                    tooltip: teksLokal(context, 'Tambah Stok'),
                                    icon: const Icon(Icons.add_box_outlined),
                                    onPressed: () => _formRestock(produk),
                                  ),
                                IconButton(
                                  key: ValueKey('ubah-produk-${produk['id']}'),
                                  tooltip: teksLokal(context, 'Ubah produk'),
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () => _formProduk(produk),
                                ),
                                IconButton(
                                  key: ValueKey('hapus-produk-${produk['id']}'),
                                  tooltip: teksLokal(context, 'Hapus produk'),
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () => _hapusProduk(produk),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _hapusProduk(Map<String, dynamic> produk) async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text.label('Hapus produk?'),
        content: const Text.label('Riwayat penjualan tidak akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text.label('Batal'),
          ),
          FilledButton(
            key: const Key('konfirmasi-hapus-produk'),
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text.label('Hapus'),
          ),
        ],
      ),
    );
    if (setuju != true || !mounted) return;
    var dihapus = false;
    setState(() => _memproses = true);
    try {
      await _dbHelper.hapusProdukJualan(produk['id'] as int);
      dihapus = true;
      widget.jadwalkanAutoBackup();
      await _muatProduk();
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
              : 'Produk gagal dihapus.',
        );
      }
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  Future<void> _formProduk([Map<String, dynamic>? produk]) async {
    final nama = TextEditingController(text: produk?['nama'] as String?);
    final modal = TextEditingController(
      text: produk?['harga_modal_default']?.toString(),
    );
    final jual = TextEditingController(
      text: produk?['harga_jual_default']?.toString(),
    );
    final stok = TextEditingController(text: '0');
    final awalFisik = produk?['is_produk_fisik'] == 1;
    var fisik = awalFisik;
    String? error;
    var menyimpan = false;
    var tersimpan = false;
    ModalRoute<void>? rute;
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialog) {
          rute = ModalRoute.of<void>(dialog);
          return StatefulBuilder(
            builder: (context, ubah) {
              bool dialogAktif() =>
                  dialog.mounted && ModalRoute.of(dialog)?.isCurrent == true;
              void tampilError(String pesan) {
                if (dialogAktif()) {
                  ubah(() => error = pesan);
                } else if (mounted) {
                  _pesanToko(pesan);
                }
              }

              return PopScope(
                canPop: !menyimpan,
                child: AlertDialog(
                  title: Text.label(
                    produk == null ? 'Tambah produk' : 'Ubah produk',
                  ),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(
                          key: const Key('nama-produk-katalog'),
                          controller: nama,
                          enabled: !menyimpan,
                          decoration: InputDecoration(
                            labelText: teksLokal(context, 'Nama Produk'),
                          ),
                        ),
                        TextField(
                          key: const Key('modal-produk-katalog'),
                          controller: modal,
                          enabled: !menyimpan,
                          keyboardType: TextInputType.number,
                          inputFormatters: const [_PemformatNominalInput()],
                          decoration: InputDecoration(
                            labelText: teksLokal(context, 'Harga Modal'),
                          ),
                        ),
                        TextField(
                          key: const Key('jual-produk-katalog'),
                          controller: jual,
                          enabled: !menyimpan,
                          keyboardType: TextInputType.number,
                          inputFormatters: const [_PemformatNominalInput()],
                          decoration: InputDecoration(
                            labelText: teksLokal(context, 'Harga Jual'),
                          ),
                        ),
                        DropdownButtonFormField<bool>(
                          key: const Key('jenis-produk-katalog'),
                          initialValue: fisik,
                          decoration: InputDecoration(
                            labelText: teksLokal(context, 'Jenis Produk'),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: false,
                              child: Text.label('Digital / Non-Fisik'),
                            ),
                            DropdownMenuItem(
                              value: true,
                              child: Text.label('Fisik'),
                            ),
                          ],
                          onChanged: menyimpan
                              ? null
                              : (value) => ubah(() => fisik = value ?? fisik),
                        ),
                        if (fisik && !awalFisik)
                          TextField(
                            key: const Key('stok-awal-produk'),
                            controller: stok,
                            enabled: !menyimpan,
                            keyboardType: TextInputType.number,
                            inputFormatters: const [_PemformatNominalInput()],
                            decoration: InputDecoration(
                              labelText: teksLokal(context, 'Stok Awal'),
                            ),
                          ),
                        if (!fisik && awalFisik && (produk!['stok'] as int) > 0)
                          const Text.label(
                            'Mengubah ke digital akan menghapus sisa stok.',
                          ),
                        if (error != null)
                          Text.label(
                            error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: menyimpan ? null : () => Navigator.pop(dialog),
                      child: const Text.label('Batal'),
                    ),
                    FilledButton(
                      key: const Key('simpan-produk'),
                      onPressed: menyimpan
                          ? null
                          : () async {
                              final hargaModal = int.tryParse(
                                modal.text.replaceAll('.', ''),
                              );
                              final hargaJual = int.tryParse(
                                jual.text.replaceAll('.', ''),
                              );
                              final stokAwal = int.tryParse(
                                stok.text.replaceAll('.', ''),
                              );
                              if (nama.text.trim().isEmpty ||
                                  hargaModal == null ||
                                  hargaModal < 0 ||
                                  hargaJual == null ||
                                  hargaJual <= 0) {
                                ubah(
                                  () => error =
                                      'Isi nama dan harga produk yang valid.',
                                );
                                return;
                              }
                              if (fisik && !awalFisik && stokAwal == null) {
                                ubah(
                                  () => error =
                                      'Jenis produk atau stok tidak valid.',
                                );
                                return;
                              }
                              ubah(() {
                                menyimpan = true;
                                error = null;
                              });
                              setState(() => _memproses = true);
                              try {
                                if (produk == null) {
                                  final cocok = _produkJualan.where(
                                    (p) =>
                                        kunciNamaTagihan(p['nama'] as String) ==
                                        kunciNamaTagihan(nama.text),
                                  );
                                  if (cocok.isNotEmpty &&
                                      (fisik ||
                                          cocok.first['is_produk_fisik'] ==
                                              1)) {
                                    throw StateError(
                                      'Nama produk sudah digunakan.',
                                    );
                                  }
                                  await _dbHelper.simpanProdukJualan(
                                    nama: nama.text,
                                    hargaModal: hargaModal,
                                    hargaJual: hargaJual,
                                    isProdukFisik: cocok.isNotEmpty
                                        ? null
                                        : fisik,
                                    stok: cocok.isNotEmpty
                                        ? null
                                        : (fisik ? stokAwal : 0),
                                  );
                                } else {
                                  await _dbHelper.ubahProdukJualan(
                                    id: produk['id'] as int,
                                    nama: nama.text,
                                    hargaModal: hargaModal,
                                    hargaJual: hargaJual,
                                    isProdukFisik: fisik,
                                    stok: fisik
                                        ? (awalFisik ? null : stokAwal)
                                        : 0,
                                  );
                                }
                                tersimpan = true;
                                widget.jadwalkanAutoBackup();
                                if (mounted) setState(() => _memproses = false);
                                if (dialog.mounted && dialogAktif()) {
                                  Navigator.pop(dialog);
                                }
                                await _muatProduk();
                              } on ArgumentError catch (e) {
                                if (tersimpan && mounted) {
                                  _pesanToko(
                                    'Data tersimpan, tetapi gagal dimuat ulang.',
                                  );
                                } else {
                                  tampilError(e.message.toString());
                                }
                              } on StateError catch (e) {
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
                                  tampilError(
                                    produk == null ? 'Produk gagal disimpan.' : 'Nama produk sudah digunakan atau produk gagal disimpan.',
                                  );
                                }
                              } finally {
                                if (!tersimpan && mounted) {
                                  setState(() => _memproses = false);
                                }
                                if (!tersimpan && dialogAktif()) {
                                  ubah(() => menyimpan = false);
                                }
                              }
                            },
                      child: const Text.label('Simpan'),
                    ),
                  ],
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
      stok.dispose();
    }
  }

  Future<void> _formRestock(Map<String, dynamic> produk) async {
    List<Map<String, dynamic>> rekening;
    setState(() => _memproses = true);
    try {
      rekening = await _dbHelper.ambilSemuaRekening();
    } on DatabaseException {
      if (mounted) _pesanToko('Gagal memuat data.');
      return;
    } on StateError {
      if (mounted) _pesanToko('Gagal memuat data.');
      return;
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
    if (!mounted) return;
    final jumlah = TextEditingController();
    final biaya = TextEditingController();
    var catat = false;
    int? rekeningId = rekening.isEmpty ? null : rekening.first['id'] as int;
    var menyimpan = false;
    var tersimpan = false;
    String? error;
    ModalRoute<void>? rute;
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialog) {
          rute = ModalRoute.of<void>(dialog);
          return StatefulBuilder(
            builder: (context, ubah) => PopScope(
              canPop: !menyimpan,
              child: AlertDialog(
                title: const Text.label('Tambah Stok'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(produk['nama'] as String),
                      TextField(
                        key: const Key('jumlah-restock'),
                        controller: jumlah,
                        enabled: !menyimpan,
                        keyboardType: TextInputType.number,
                        inputFormatters: const [_PemformatNominalInput()],
                        decoration: InputDecoration(
                          labelText: teksLokal(context, 'Jumlah Stok'),
                        ),
                      ),
                      CheckboxListTile(
                        key: const Key('catat-pengeluaran-restock'),
                        value: catat,
                        contentPadding: EdgeInsets.zero,
                        title: const Text.label('Catat pengeluaran kulakan'),
                        onChanged: menyimpan
                            ? null
                            : (value) => ubah(() => catat = value ?? false),
                      ),
                      if (catat) ...[
                        DropdownButtonFormField<int>(
                          key: const Key('rekening-restock'),
                          initialValue: rekeningId,
                          decoration: InputDecoration(
                            labelText: teksLokal(
                              context,
                              'Rekening Sumber Modal',
                            ),
                          ),
                          items: rekening
                              .map(
                                (r) => DropdownMenuItem<int>(
                                  value: r['id'] as int,
                                  child: Text(r['nama'] as String),
                                ),
                              )
                              .toList(),
                          onChanged: menyimpan
                              ? null
                              : (value) => ubah(() => rekeningId = value),
                        ),
                        TextField(
                          key: const Key('biaya-restock'),
                          controller: biaya,
                          enabled: !menyimpan,
                          keyboardType: TextInputType.number,
                          inputFormatters: const [_PemformatNominalInput()],
                          decoration: InputDecoration(
                            labelText: teksLokal(
                              context,
                              'Total Biaya Kulakan',
                            ),
                          ),
                        ),
                      ],
                      if (error != null)
                        Text.label(
                          error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: menyimpan ? null : () => Navigator.pop(dialog),
                    child: const Text.label('Batal'),
                  ),
                  FilledButton(
                    key: const Key('simpan-restock'),
                    onPressed: menyimpan
                        ? null
                        : () async {
                            final tambahan = int.tryParse(
                              jumlah.text.replaceAll('.', ''),
                            );
                            final totalBiaya = int.tryParse(
                              biaya.text.replaceAll('.', ''),
                            );
                            if (tambahan == null ||
                                tambahan <= 0 ||
                                (catat &&
                                    (rekeningId == null ||
                                        totalBiaya == null ||
                                        totalBiaya <= 0))) {
                              ubah(
                                () =>
                                    error = 'Data penambahan stok tidak valid.',
                              );
                              return;
                            }
                            ubah(() {
                              menyimpan = true;
                              error = null;
                            });
                            setState(() => _memproses = true);
                            try {
                              await _dbHelper.tambahStokProduk(
                                produk['id'] as int,
                                tambahan,
                                catatPengeluaran: catat,
                                rekeningId: catat ? rekeningId : null,
                                totalBiaya: catat ? totalBiaya : null,
                              );
                              tersimpan = true;
                              widget.jadwalkanAutoBackup();
                              if (mounted) setState(() => _memproses = false);
                              if (dialog.mounted &&
                                  ModalRoute.of(dialog)?.isCurrent == true) {
                                Navigator.pop(dialog);
                              }
                              await _muatProduk();
                            } on ArgumentError catch (e) {
                              if (dialog.mounted) {
                                ubah(() => error = e.message.toString());
                              } else if (mounted) {
                                _pesanToko(e.message.toString());
                              }
                            } on StateError catch (e) {
                              if (dialog.mounted) {
                                ubah(() => error = e.message.toString());
                              } else if (mounted) {
                                _pesanToko(e.message.toString());
                              }
                            } on DatabaseException {
                              if (dialog.mounted) {
                                ubah(
                                  () =>
                                      error = 'Penambahan stok gagal disimpan.',
                                );
                              } else if (mounted) {
                                _pesanToko('Penambahan stok gagal disimpan.');
                              }
                            } finally {
                              if (!tersimpan && mounted) {
                                setState(() => _memproses = false);
                              }
                              if (!tersimpan && dialog.mounted) {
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
      await rute?.completed;
    } finally {
      jumlah.dispose();
      biaya.dispose();
    }
  }
}
