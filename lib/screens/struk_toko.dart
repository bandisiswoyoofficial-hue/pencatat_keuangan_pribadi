import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as material;
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/localization.dart';
import '../widgets/ikon_judul_appbar.dart';
import '../services/user_account_service.dart';

const _kunciProfilStruk = 'profil_struk_toko';
const _kunciPrinterStruk = 'printer_struk_toko';
const _kunciNamaPrinterStruk = 'nama_printer_struk_toko';
const _kunciKolomStruk = 'kolom_struk_toko';
const _namaTokoDefault = 'SAH Keuangan - Toko';
const kunciOtomatisBukaStruk = 'otomatis_buka_struk_toko';

Future<bool> bacaOtomatisBukaStruk() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  return prefs.getBool(kunciOtomatisBukaStruk) ?? false;
}

Future<void> simpanOtomatisBukaStruk(bool nilai) async {
  final prefs = await SharedPreferences.getInstance();
  if (!await prefs.setBool(kunciOtomatisBukaStruk, nilai)) {
    throw StateError('Could not save receipt auto-open setting');
  }
}

class ProfilStrukToko {
  const ProfilStrukToko({
    this.nama = '',
    this.alamat = '',
    this.telepon = '',
    this.kaki = '',
  });

  final String nama;
  final String alamat;
  final String telepon;
  final String kaki;
}

Future<ProfilStrukToko> _bacaProfilStruk() async {
  final prefs = await SharedPreferences.getInstance();
  final data = prefs.getString(_kunciProfilStruk);
  if (data == null) return const ProfilStrukToko();
  final profil = jsonDecode(data);
  if (profil is! Map ||
      profil['nama'] is! String ||
      profil['alamat'] is! String ||
      profil['kaki'] is! String ||
      (profil.containsKey('telepon') && profil['telepon'] is! String)) {
    throw const FormatException('Invalid receipt profile');
  }
  return ProfilStrukToko(
    nama: (profil['nama'] as String).trim(),
    alamat: (profil['alamat'] as String).trim(),
    telepon: (profil['telepon'] as String?)?.trim() ?? '',
    kaki: (profil['kaki'] as String).trim(),
  );
}

Future<ProfilStrukToko?> tampilkanPengaturanStruk(BuildContext context) async {
  ProfilStrukToko profil;
  try {
    profil = await _bacaProfilStruk();
  } on Exception catch (error, stack) {
    debugPrint('Gagal memuat pengaturan struk: $error\n$stack');
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text.label('Pengaturan struk gagal dimuat.')),
      );
    }
    return null;
  }
  if (!context.mounted) return null;
  final nama = TextEditingController(text: profil.nama);
  final alamat = TextEditingController(text: profil.alamat);
  final telepon = TextEditingController(text: profil.telepon);
  final kaki = TextEditingController(text: profil.kaki);
  ModalRoute<bool>? rute;
  final simpan = await showDialog<bool>(
    context: context,
    builder: (dialog) {
      rute = ModalRoute.of<bool>(dialog);
      return AlertDialog(
        title: const Text.label('Atur Header Struk'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key('nama-toko-struk'),
                controller: nama,
                maxLength: 100,
                decoration: InputDecoration(
                  labelText: teksLokal(dialog, 'Nama Toko'),
                ),
              ),
              TextField(
                key: const Key('alamat-toko-struk'),
                controller: alamat,
                maxLength: 200,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: teksLokal(dialog, 'Alamat'),
                ),
              ),
              TextField(
                key: const Key('telepon-toko-struk'),
                controller: telepon,
                maxLength: 50,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: teksLokal(dialog, 'No. HP/WA'),
                ),
              ),
              TextField(
                key: const Key('kaki-struk'),
                controller: kaki,
                maxLength: 200,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: teksLokal(dialog, 'Catatan Kaki (Footer)'),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text.label('Batal'),
          ),
          FilledButton(
            key: const Key('simpan-profil-struk'),
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text.label('Simpan'),
          ),
        ],
      );
    },
  );
  final baru = ProfilStrukToko(
    nama: nama.text.trim(),
    alamat: alamat.text.trim(),
    telepon: telepon.text.trim(),
    kaki: kaki.text.trim(),
  );
  await rute?.completed;
  nama.dispose();
  alamat.dispose();
  telepon.dispose();
  kaki.dispose();
  if (simpan != true || !context.mounted) return null;
  try {
    final prefs = await SharedPreferences.getInstance();
    final berhasil = await prefs.setString(
      _kunciProfilStruk,
      jsonEncode({
        'nama': baru.nama,
        'alamat': baru.alamat,
        'telepon': baru.telepon,
        'kaki': baru.kaki,
      }),
    );
    if (!berhasil) throw Exception('SharedPreferences rejected the write');
    return baru;
  } on Exception catch (error, stack) {
    debugPrint('Gagal menyimpan pengaturan struk: $error\n$stack');
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text.label('Pengaturan struk gagal disimpan.')),
      );
    }
    return null;
  }
}

@visibleForTesting
List<int> rasterStrukEscPos(Uint8List pixels, int lebar, int tinggi) {
  final hasil = <int>[27, 64];
  final lebarByte = (lebar + 7) ~/ 8;
  // ESC/POS raster strips avoid printer limits on long receipts.
  for (var y = 0; y < tinggi; y += 128) {
    final tinggiStrip = (tinggi - y).clamp(0, 128);
    hasil.addAll([
      29,
      118,
      48,
      0,
      lebarByte % 256,
      lebarByte ~/ 256,
      tinggiStrip % 256,
      tinggiStrip ~/ 256,
    ]);
    for (var baris = y; baris < y + tinggiStrip; baris++) {
      for (var kolom = 0; kolom < lebarByte; kolom++) {
        var byte = 0;
        for (var bit = 0; bit < 8; bit++) {
          final x = kolom * 8 + bit;
          if (x >= lebar) continue;
          final i = (baris * lebar + x) * 4;
          final alpha = pixels[i + 3];
          final terang =
              (pixels[i] * 299 + pixels[i + 1] * 587 + pixels[i + 2] * 114) ~/
              1000;
          if (alpha > 127 && terang < 180) byte |= 0x80 >> bit;
        }
        hasil.add(byte);
      }
    }
  }
  hasil.addAll([10, 10, 10]);
  return hasil;
}

abstract class PrinterBluetoothStruk {
  bool get tersedia;
  Future<bool> get izin;
  Future<bool> get aktif;
  Future<List<BluetoothInfo>> get perangkat;
  Future<bool> hubungkan(String mac);
  Future<bool> cetak(List<int> bytes);
}

class _PrinterBluetoothStruk implements PrinterBluetoothStruk {
  @override
  bool get tersedia => Platform.isAndroid;
  @override
  Future<bool> get izin => PrintBluetoothThermal.isPermissionBluetoothGranted;
  @override
  Future<bool> get aktif => PrintBluetoothThermal.bluetoothEnabled;
  @override
  Future<List<BluetoothInfo>> get perangkat =>
      PrintBluetoothThermal.pairedBluetooths;
  @override
  Future<bool> hubungkan(String mac) =>
      PrintBluetoothThermal.connect(macPrinterAddress: mac);
  @override
  Future<bool> cetak(List<int> bytes) =>
      PrintBluetoothThermal.writeBytes(bytes);
}

class HalamanStrukToko extends StatefulWidget {
  HalamanStrukToko({
    super.key,
    required List<Map<String, dynamic>> daftarPenjualan,
    this.layananAkun,
    @visibleForTesting this.printer,
  }) : daftarPenjualan = List.unmodifiable(daftarPenjualan) {
    if (daftarPenjualan.isEmpty) {
      throw ArgumentError('Daftar penjualan tidak boleh kosong.');
    }
  }

  final List<Map<String, dynamic>> daftarPenjualan;
  final LayananAkunPengguna? layananAkun;
  final PrinterBluetoothStruk? printer;

  @override
  State<HalamanStrukToko> createState() => _HalamanStrukTokoState();
}

class _HalamanStrukTokoState extends State<HalamanStrukToko> {
  final _batasStruk = GlobalKey();
  ProfilStrukToko _profil = const ProfilStrukToko();
  String _namaPengguna = '';
  int _kolom = 32;
  bool _memuat = true;
  bool _memproses = false;

  @override
  void initState() {
    super.initState();
    _muatPengaturan();
  }

  void _pesan(String label) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text.label(label)));
  }

  Future<void> _muatPengaturan() async {
    try {
      _profil = await _bacaProfilStruk();
    } on Exception catch (error, stack) {
      debugPrint('Gagal memuat pengaturan struk: $error\n$stack');
      if (mounted) _pesan('Pengaturan struk gagal dimuat.');
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final kolom = prefs.getInt(_kunciKolomStruk) ?? 32;
      if (kolom != 32 && kolom != 48) {
        throw const FormatException('Invalid receipt paper size');
      }
      _kolom = kolom;
    } catch (error, stack) {
      debugPrint('Gagal memuat ukuran kertas: $error\n$stack');
      if (mounted) _pesan('Ukuran kertas gagal dimuat.');
    }
    if (_profil.nama.isEmpty) await _muatNamaPengguna();
    if (mounted) setState(() => _memuat = false);
  }

  Future<void> _muatNamaPengguna() async {
    final layanan = widget.layananAkun;
    if (layanan == null || !layanan.tersedia) return;
    try {
      final profil = await layanan.muatProfil();
      if (profil != null) {
        await pastikanAkunGoogle(layanan, profil);
        _namaPengguna = profil.nama.trim();
      }
    } catch (error, stack) {
      debugPrint('Gagal memuat profil pengguna untuk struk: $error\n$stack');
      if (mounted) _pesan('Profil pengguna gagal dimuat untuk struk.');
    }
  }

  Future<void> _aturProfil() async {
    setState(() => _memproses = true);
    final profil = await tampilkanPengaturanStruk(context);
    if (profil != null && mounted) {
      _profil = profil;
      _namaPengguna = '';
      if (profil.nama.isEmpty) await _muatNamaPengguna();
    }
    if (mounted) setState(() => _memproses = false);
  }

  Future<void> _aturUkuran(int kolom) async {
    setState(() => _memproses = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.setInt(_kunciKolomStruk, kolom)) {
        throw StateError('Could not save receipt paper size');
      }
      if (mounted) setState(() => _kolom = kolom);
    } catch (error, stack) {
      debugPrint('Gagal menyimpan ukuran kertas: $error\n$stack');
      if (mounted) _pesan('Ukuran kertas gagal disimpan.');
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  Future<ui.Image> _gambarStruk(double lebar) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await WidgetsBinding.instance.endOfFrame;
    final boundary = _batasStruk.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary || boundary.size.width <= 0) {
      throw Exception('Receipt is not ready to render');
    }
    return boundary.toImage(pixelRatio: lebar / boundary.size.width);
  }

  Future<void> _bagikan(Rect origin) async {
    setState(() => _memproses = true);
    try {
      final gambar = await _gambarStruk(_kolom * 24.0);
      try {
        final data = await gambar.toByteData(format: ui.ImageByteFormat.png);
        if (data == null) throw Exception('PNG encoding failed');
        final folder = await getTemporaryDirectory();
        final file = File(
          '${folder.path}${Platform.pathSeparator}struk_toko_${widget.daftarPenjualan.first['id']}.png',
        );
        await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(file.path, mimeType: 'image/png')],
            sharePositionOrigin: origin,
          ),
        );
      } finally {
        gambar.dispose();
      }
    } on Exception catch (error, stack) {
      debugPrint('Gagal membagikan struk: $error\n$stack');
      if (mounted) _pesan('Struk gagal dibagikan.');
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  Future<List<int>> _bytesCetak() async {
    final gambar = await _gambarStruk(_kolom * 12.0);
    try {
      final data = await gambar.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data == null) throw Exception('Receipt rasterization failed');
      return rasterStrukEscPos(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        gambar.width,
        gambar.height,
      );
    } finally {
      gambar.dispose();
    }
  }

  Future<void> _prosesPrinter({
    bool pilihManual = false,
    bool cetak = true,
  }) async {
    final printer = widget.printer ?? _PrinterBluetoothStruk();
    if (!printer.tersedia) {
      _pesan('Cetak Bluetooth hanya tersedia di Android.');
      return;
    }
    setState(() => _memproses = true);
    try {
      if (!await printer.izin) {
        if (mounted) _pesan('Izin Bluetooth diperlukan untuk mencetak.');
        return;
      }
      if (!await printer.aktif) {
        if (mounted) _pesan('Aktifkan Bluetooth terlebih dahulu.');
        return;
      }
      final perangkat = await printer.perangkat;
      if (!mounted) return;
      if (perangkat.isEmpty) {
        _pesan('Tidak ada perangkat Bluetooth terpasang.');
        return;
      }
      final prefs = await SharedPreferences.getInstance();
      final terakhir = prefs.getString(_kunciPrinterStruk);
      perangkat.sort((a, b) {
        if (a.macAdress == b.macAdress) return 0;
        if (a.macAdress == terakhir) return -1;
        if (b.macAdress == terakhir) return 1;
        return a.name.compareTo(b.name);
      });
      if (!mounted) return;
      BluetoothInfo? pilihan;
      if (!pilihManual && terakhir != null) {
        for (final p in perangkat) {
          if (p.macAdress == terakhir) {
            pilihan = p;
            break;
          }
        }
        if (pilihan != null) {
          var terhubung = false;
          try {
            terhubung = await printer.hubungkan(pilihan.macAdress);
          } on Exception catch (error, stack) {
            debugPrint('Gagal menghubungkan printer terakhir: $error\n$stack');
          }
          if (!mounted) return;
          if (!terhubung) {
            _pesan('Printer terakhir gagal terhubung. Pilih printer.');
            pilihan = null;
          }
        }
      }
      if (pilihan == null) {
        pilihan = await showDialog<BluetoothInfo>(
          context: context,
          builder: (dialog) => SimpleDialog(
            title: const Text.label('Pilih printer terpasang'),
            children: [
              for (final p in perangkat)
                SimpleDialogOption(
                  key: ValueKey('printer-${p.macAdress}'),
                  onPressed: () => Navigator.pop(dialog, p),
                  child: ListTile(
                    title: Text(p.name),
                    subtitle: Text(p.macAdress),
                    trailing: p.macAdress == terakhir
                        ? const Icon(Icons.check_circle_outline)
                        : null,
                  ),
                ),
            ],
          ),
        );
        if (pilihan == null || !mounted) return;
        if (!await printer.hubungkan(pilihan.macAdress)) {
          throw Exception('Could not connect to printer');
        }
      }
      if (!await prefs.setString(_kunciPrinterStruk, pilihan.macAdress) ||
          !await prefs.setString(_kunciNamaPrinterStruk, pilihan.name)) {
        throw Exception('Could not remember printer');
      }
      if (pilihan.macAdress != terakhir ||
          !prefs.containsKey(_kunciKolomStruk)) {
        final kolom = pilihan.name.contains('80') ? 48 : 32;
        if (!await prefs.setInt(_kunciKolomStruk, kolom)) {
          throw Exception('Could not save detected paper size');
        }
        if (mounted) setState(() => _kolom = kolom);
      }
      if (!mounted) return;
      if (!cetak) {
        _pesan('Printer terhubung.');
        return;
      }
      final bytes = await _bytesCetak();
      if (!await printer.cetak(bytes)) {
        throw Exception('Printer did not accept receipt');
      }
      if (mounted) _pesan('Struk dikirim ke printer.');
    } on Exception catch (error, stack) {
      debugPrint('Gagal mencetak struk: $error\n$stack');
      if (mounted) _pesan('Struk gagal dicetak. Periksa printer Bluetooth.');
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    String rupiah(BigInt nilai) {
      final angka = nilai.toString();
      final kelompok = <String>[];
      for (var akhir = angka.length; akhir > 0; akhir -= 3) {
        kelompok.insert(0, angka.substring((akhir - 3).clamp(0, akhir), akhir));
      }
      return 'Rp${kelompok.join('.')}';
    }

    final pertama = widget.daftarPenjualan.first;
    var totalLunas = BigInt.zero;
    var totalBon = BigInt.zero;
    var adaLunas = false;
    var adaBon = false;
    final pembeli = <String>[];
    final kunciPembeli = <String>{};
    for (final item in widget.daftarPenjualan) {
      final nominal = BigInt.from(item['harga_jual'] as int);
      if (item['status_lunas'] == 1) {
        adaLunas = true;
        totalLunas += nominal;
      } else {
        adaBon = true;
        totalBon += nominal;
      }
      final nama = item['nama_pembeli'];
      if (nama is String && nama.trim().isNotEmpty) {
        final bersih = nama.trim();
        if (kunciPembeli.add(bersih.toLowerCase())) pembeli.add(bersih);
      }
    }
    final campuran = adaLunas && adaBon;
    final status = campuran
        ? 'SEBAGIAN BON'
        : adaBon
        ? 'KASBON'
        : 'LUNAS';
    final tanggal = DateFormat('dd/MM/yyyy')
        .format(DateTime.parse(pertama['tanggal'] as String));
    final waktu = DateFormat('HH:mm')
        .format(DateTime.parse(pertama['dibuat_pada'] as String).toLocal());
    Widget baris(String label, String nilai) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: FittedBox(
              alignment: Alignment.centerLeft,
              fit: BoxFit.scaleDown,
              child: Text.label(label),
            ),
          ),
          const material.Text(':'),
          const SizedBox(width: 8),
          Expanded(child: material.Text(nilai)),
        ],
      ),
    );
    Widget garis(String teks) => FittedBox(
      fit: BoxFit.scaleDown,
      child: material.Text(teks, maxLines: 1, textAlign: TextAlign.center),
    );
    Widget jumlahBaris(String label, BigInt nominal) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 3, child: Text.label(label)),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: material.Text(rupiah(nominal), textAlign: TextAlign.right),
        ),
      ],
    );
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: judulAppBarBerikon(
          Icons.receipt_long_outlined,
          const Text.label('Pratinjau Struk'),
        ),
        actions: [
          TextButton.icon(
            key: const Key('pengaturan-struk'),
            onPressed: _memuat || _memproses ? null : _aturProfil,
            icon: const Icon(Icons.settings_outlined),
            label: const Text.label('Atur Header Struk'),
          ),
        ],
      ),
      body: _memuat
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SizedBox(
                          width: _kolom * 12.0,
                          child: RepaintBoundary(
                            key: _batasStruk,
                            child: Container(
                              key: const Key('kertas-struk'),
                              width: double.infinity,
                              color: Colors.white,
                              padding: const EdgeInsets.all(16),
                              child: DefaultTextStyle(
                                style: const TextStyle(
                                  color: Colors.black,
                                  fontFamily: 'monospace',
                                  fontSize: 18,
                                  height: 1.3,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Column(
                                      key: const Key('header-struk'),
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        material.Text(
                                          _profil.nama.isNotEmpty
                                              ? _profil.nama
                                              : _namaPengguna.isNotEmpty
                                              ? _namaPengguna
                                              : _namaTokoDefault,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 22,
                                          ),
                                        ),
                                        if (_profil.alamat.isNotEmpty)
                                          material.Text(
                                            _profil.alamat,
                                            textAlign: TextAlign.center,
                                          ),
                                        if (_profil.telepon.isNotEmpty)
                                          material.Text(
                                            _profil.telepon,
                                            textAlign: TextAlign.center,
                                          ),
                                        garis('=' * _kolom),
                                      ],
                                    ),
                                    baris(
                                      'No. Transaksi',
                                      '#TRX-${pertama['id']}',
                                    ),
                                    baris('Tanggal', '$tanggal $waktu'),
                                    if (pembeli.isNotEmpty)
                                      baris('Nama Pembeli', pembeli.join(', ')),
                                    const SizedBox(height: 8),
                                    garis('-' * _kolom),
                                    for (
                                      var i = 0;
                                      i < widget.daftarPenjualan.length;
                                      i++
                                    ) ...[
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          material.Text('${i + 1}. '),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: [
                                                material.Text(
                                                  widget.daftarPenjualan[i]['produk']
                                                      as String,
                                                  key:
                                                      widget
                                                              .daftarPenjualan
                                                              .length ==
                                                          1
                                                      ? const Key(
                                                          'produk-struk',
                                                        )
                                                      : ValueKey(
                                                          'produk-struk-${widget.daftarPenjualan[i]['id']}',
                                                        ),
                                                ),
                                                Builder(
                                                  builder: (context) {
                                                    final item = widget
                                                        .daftarPenjualan[i];
                                                    final jumlah =
                                                        item['qty'] as int;
                                                    final total =
                                                        item['harga_jual']
                                                            as int;
                                                    final satuan =
                                                        total % jumlah == 0
                                                        ? rupiah(
                                                            BigInt.from(
                                                              total ~/ jumlah,
                                                            ),
                                                          )
                                                        : '(${rupiah(BigInt.from(total))} / $jumlah)';
                                                    return Row(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Expanded(
                                                          child: material.Text(
                                                            '$jumlah x $satuan',
                                                          ),
                                                        ),
                                                        Expanded(
                                                          child: material.Text(
                                                            rupiah(
                                                              BigInt.from(
                                                                total,
                                                              ),
                                                            ),
                                                            textAlign:
                                                                TextAlign.right,
                                                          ),
                                                        ),
                                                      ],
                                                    );
                                                  },
                                                ),
                                                if ((widget.daftarPenjualan[i]['sn']
                                                            as String?)
                                                        ?.trim()
                                                        .isNotEmpty ??
                                                    false)
                                                  Row(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      const material.Text(
                                                        'SN: ',
                                                      ),
                                                      Expanded(
                                                        child: material.Text(
                                                          (widget.daftarPenjualan[i]['sn']
                                                                  as String)
                                                              .trim(),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                    const SizedBox(height: 8),
                                    garis('-' * _kolom),
                                    jumlahBaris(
                                      'Grand Total',
                                      totalLunas + totalBon,
                                    ),
                                    if (campuran) ...[
                                      jumlahBaris(
                                        'Dibayar (Lunas)',
                                        totalLunas,
                                      ),
                                      jumlahBaris(
                                        'Sisa Bon (Kasbon)',
                                        totalBon,
                                      ),
                                    ],
                                    baris('Status', teksLokal(context, status)),
                                    if (_profil.kaki.isNotEmpty) ...[
                                      const SizedBox(height: 12),
                                      garis('=' * _kolom),
                                      material.Text(
                                        _profil.kaki,
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Expanded(child: Text.label('Ukuran Kertas')),
                        DropdownButton<int>(
                          key: const Key('ukuran-kertas-struk'),
                          value: _kolom,
                          items: const [
                            DropdownMenuItem(value: 32, child: Text('58mm')),
                            DropdownMenuItem(value: 48, child: Text('80mm')),
                          ],
                          onChanged: _memproses
                              ? null
                              : (value) {
                                  if (value != null && value != _kolom) {
                                    _aturUkuran(value);
                                  }
                                },
                        ),
                      ],
                    ),
                    Builder(
                      builder: (buttonContext) => FilledButton.icon(
                        key: const Key('bagikan-struk'),
                        onPressed: _memproses
                            ? null
                            : () {
                                final box =
                                    buttonContext.findRenderObject()
                                        as RenderBox;
                                _bagikan(
                                  box.localToGlobal(Offset.zero) & box.size,
                                );
                              },
                        icon: const Icon(Icons.share),
                        label: const Text.label('Bagikan Struk (PNG)'),
                      ),
                    ),
                    OutlinedButton.icon(
                      key: const Key('cetak-struk'),
                      onPressed: _memproses ? null : _prosesPrinter,
                      icon: const Icon(Icons.print),
                      label: const Text.label('Cetak Bluetooth'),
                    ),
                    TextButton.icon(
                      key: const Key('pilih-printer-struk'),
                      onPressed: _memproses
                          ? null
                          : () =>
                                _prosesPrinter(pilihManual: true, cetak: false),
                      icon: const Icon(Icons.bluetooth_searching),
                      label: const Text.label('Pilih Printer Bluetooth'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
