import 'dart:convert';
import 'dart:ui' as ui;

import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

String kunciNamaTagihan(String nama) => nama.trim().toLowerCase();

const _ikonArusKasTagihan = 'receipt_long';

const kategoriBawaan = <String, String>{
  'Makanan & Minuman': 'restaurant',
  'Transportasi': 'directions_car',
  'Belanja': 'shopping_bag',
  'Tagihan': 'receipt_long',
  'Kesehatan': 'medical_services',
  'Pendidikan': 'school',
  'Hiburan': 'movie',
  'Gaji': 'payments',
  'Hadiah': 'redeem',
  'Lainnya': 'category',
};

String kunciKategori(String nama) => nama.trim().toLowerCase();

bool kategoriTermasukBawaan(String nama) => kategoriBawaan.keys.any(
  (kategori) => kunciKategori(kategori) == kunciKategori(nama),
);

const int ukuranMaksimumBuktiPembayaran = 5 * 1024 * 1024;

Future<void> validasiBuktiPembayaran(String? bukti) async {
  if (bukti == null) return;
  if (bukti.isEmpty ||
      bukti.length > ((ukuranMaksimumBuktiPembayaran + 2) ~/ 3) * 4) {
    throw const FormatException(
      'Bukti pembayaran tidak valid atau terlalu besar.',
    );
  }
  final bytes = base64Decode(bukti);
  final png =
      bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4e &&
      bytes[3] == 0x47 &&
      bytes[4] == 0x0d &&
      bytes[5] == 0x0a &&
      bytes[6] == 0x1a &&
      bytes[7] == 0x0a;
  final jpg =
      bytes.length >= 4 &&
      bytes[0] == 0xff &&
      bytes[1] == 0xd8 &&
      bytes[bytes.length - 2] == 0xff &&
      bytes.last == 0xd9;
  if (bytes.length > ukuranMaksimumBuktiPembayaran || (!png && !jpg)) {
    throw const FormatException(
      'Bukti pembayaran harus berupa PNG atau JPG yang valid.',
    );
  }
  try {
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: 1024,
      targetHeight: 1024,
      allowUpscaling: false,
    );
    try {
      final frame = await codec.getNextFrame();
      frame.image.dispose();
    } finally {
      codec.dispose();
    }
  } on Exception {
    throw const FormatException(
      'Bukti pembayaran harus berupa PNG atau JPG yang valid.',
    );
  }
}

int totalKewajibanTagihan(Map<String, Object?> transaksi) =>
    (transaksi['nominal'] as int) + (transaksi['bunga_cicilan'] as int? ?? 0);

DateTime? parseTanggalTransaksi(Object? value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.tryParse(value) ??
      DateFormat('dd MMM yyyy', 'en_US').tryParse(value);
}

bool transaksiMasihDalamBatasEdit(Object? dibuatPada) {
  if (dibuatPada is! String) return false;
  final waktuDibuat = DateTime.tryParse(dibuatPada);
  if (waktuDibuat == null) return false;
  final selangWaktu = DateTime.now().toUtc().difference(waktuDibuat.toUtc());
  return !selangWaktu.isNegative && selangWaktu < const Duration(days: 1);
}

bool transaksiDapatDiubah(Map<String, Object?> transaksi) {
  final jenis = transaksi['jenis'];
  if (jenis != 'hutang' && jenis != 'piutang') {
    return transaksiMasihDalamBatasEdit(transaksi['dibuat_pada']);
  }
  final totalTerbayar = transaksi['total_terbayar'];
  return transaksi['lunas'] != 1 &&
      transaksi['ditandai_lunas'] != 1 &&
      transaksi['nominal'] is int &&
      (transaksi['nominal'] as int) > 0 &&
      (totalTerbayar == null ||
          (totalTerbayar is int &&
              totalTerbayar < totalKewajibanTagihan(transaksi)));
}

class ItemPenjualanBaru {
  const ItemPenjualanBaru({
    required this.produk,
    required this.hargaModal,
    required this.hargaJual,
    required this.qty,
    required this.potongRekeningModal,
    required this.simpanKeKatalog,
    this.sn,
  });

  final String produk;
  final int hargaModal;
  final int hargaJual;
  final int qty;
  final bool potongRekeningModal;
  final bool simpanKeKatalog;
  final String? sn;
}

class DBHelper {
  static final DBHelper _instance = DBHelper._internal();
  factory DBHelper() => _instance;
  DBHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    String path = join(await getDatabasesPath(), 'keuangan_pribadi.db');
    return await openDatabase(
      path,
      version: 26,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await _buatTabelRekening(db);
        await db.insert('rekening', {
          'nama': 'Kas',
          'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
        });
        await db.execute('''
          CREATE TABLE transaksi (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            judul TEXT,
            nominal INTEGER,
            jenis TEXT, -- 'pemasukan', 'pengeluaran', 'hutang', 'piutang'
            rekening_id INTEGER REFERENCES rekening (id),
            kategori TEXT,
            kategori_ikon TEXT,
            nama_orang TEXT,
            nomor_hp TEXT,
            tanggal TEXT,
            dibuat_pada TEXT,
            lunas INTEGER, -- 0 = belum lunas, 1 = lunas (khusus hutang/piutang)
            ditandai_lunas INTEGER NOT NULL DEFAULT 0,
            ditandai_lunas_pada TEXT,
            uang_muka INTEGER NOT NULL DEFAULT 0,
            bunga_cicilan INTEGER NOT NULL DEFAULT 0,
            siklus_tagihan INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await _buatTabelAngsuran(db);
        await _buatTabelJadwalAngsuran(db);
        await _buatTabelPembayaranKelompok(db);
        await _buatTabelTransfer(db);
        await _buatTabelSumberNotifikasi(db);
        await _tambahKolomArusKasTagihan(db);
        await _tambahKolomBuktiPembayaran(db);
        await _buatTabelKategoriBuatan(db);
        await _tambahPenandaPelunasan(db);
        await _tambahKeteranganPembayaranKelompok(db);
        await _buatTabelToko(db);
        await _tambahKolomStokToko(db);
        await _tambahKolomSnPenjualan(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _buatTabelAngsuran(db);
        }
        if (oldVersion < 3) {
          await db.execute('ALTER TABLE transaksi ADD COLUMN kategori TEXT');
        }
        if (oldVersion < 4) {
          await db.execute('ALTER TABLE transaksi ADD COLUMN dibuat_pada TEXT');
          await db.execute(
            "UPDATE transaksi SET dibuat_pada = "
            "strftime('%Y-%m-%dT%H:%M:%fZ', 'now') "
            'WHERE dibuat_pada IS NULL',
          );
        }
        if (oldVersion < 5) {
          await _buatTabelRekening(db);
          await db.insert('rekening', {
            'nama': 'Kas',
            'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
          });
          await db.execute(
            'ALTER TABLE transaksi ADD COLUMN rekening_id INTEGER '
            'REFERENCES rekening (id)',
          );
          await db.execute(
            "UPDATE transaksi SET rekening_id = "
            "(SELECT id FROM rekening WHERE nama = 'Kas' LIMIT 1) "
            "WHERE jenis IN ('pemasukan', 'pengeluaran')",
          );
          await _buatTabelTransfer(db);
        }
        if (oldVersion >= 5 && oldVersion < 6) {
          await db.execute(
            'ALTER TABLE rekening ADD COLUMN saldo_awal INTEGER NOT NULL DEFAULT 0',
          );
        }
        if (oldVersion < 7) {
          await db.execute('ALTER TABLE transaksi ADD COLUMN nama_orang TEXT');
        }
        if (oldVersion < 8) {
          await db.execute(
            'ALTER TABLE transaksi ADD COLUMN kategori_ikon TEXT',
          );
        }
        if (oldVersion < 9) {
          await _buatTabelSumberNotifikasi(db);
        }
        if (oldVersion < 10) {
          await db.execute(
            'ALTER TABLE transaksi ADD COLUMN ditandai_lunas '
            'INTEGER NOT NULL DEFAULT 0',
          );
          await db.execute(
            'ALTER TABLE transaksi ADD COLUMN ditandai_lunas_pada TEXT',
          );
        }
        if (oldVersion < 11) {
          await db.execute('ALTER TABLE transaksi ADD COLUMN nomor_hp TEXT');
        }
        if (oldVersion < 12) {
          if (oldVersion >= 2) {
            await db.execute(
              "ALTER TABLE angsuran ADD COLUMN keterangan TEXT NOT NULL DEFAULT ''",
            );
            await db.execute(
              'ALTER TABLE angsuran ADD COLUMN gunakan_nomor_urut '
              'INTEGER NOT NULL DEFAULT 1',
            );
          }
          await _buatTabelJadwalAngsuran(db);
        }
        if (oldVersion < 13) {
          await db.execute(
            'ALTER TABLE transaksi ADD COLUMN uang_muka '
            'INTEGER NOT NULL DEFAULT 0',
          );
          await db.execute(
            'ALTER TABLE transaksi ADD COLUMN bunga_cicilan '
            'INTEGER NOT NULL DEFAULT 0',
          );
        }
        if (oldVersion < 14) {
          await db.execute(
            'ALTER TABLE transaksi ADD COLUMN siklus_tagihan '
            'INTEGER NOT NULL DEFAULT 0',
          );
          await _pisahkanSiklusLama(db);
        }
        if (oldVersion >= 2 && oldVersion < 15) {
          await db.execute('ALTER TABLE angsuran ADD COLUMN dibuat_pada TEXT');
          await db.execute(
            'ALTER TABLE angsuran ADD COLUMN arus_pembayaran_id INTEGER',
          );
        }
        if (oldVersion < 16) {
          await _buatTabelPembayaranKelompok(db);
        }
        if (oldVersion < 17) {
          await _tambahKolomArusKasTagihan(db);
        }
        if (oldVersion < 18) {
          await _tambahKolomBuktiPembayaran(db);
        }
        if (oldVersion < 19) {
          await _buatTabelKategoriBuatan(db);
          await _imporKategoriDariTransaksi(db);
        }
        if (oldVersion < 20) {
          await _tambahPenandaPelunasan(db);
        }
        if (oldVersion < 21) {
          await _tambahKeteranganPembayaranKelompok(db);
        }
        if (oldVersion < 23) {
          await _perbaruiKategoriArusKasTagihan(db);
        }
        if (oldVersion < 24) {
          await _buatTabelToko(db);
        }
        if (oldVersion < 25) {
          await _tambahKolomStokToko(db);
        }
        if (oldVersion < 26) {
          await _tambahKolomSnPenjualan(db);
        }
      },
    );
  }

  Future<void> _tambahKolomSnPenjualan(DatabaseExecutor db) async {
    await db.execute('ALTER TABLE penjualan ADD COLUMN sn TEXT');
  }

  Future<void> _tambahKolomStokToko(DatabaseExecutor db) async {
    await db.execute(
      'ALTER TABLE produk_jualan ADD COLUMN is_produk_fisik '
      'INTEGER NOT NULL DEFAULT 0 CHECK (is_produk_fisik IN (0, 1))',
    );
    await db.execute(
      'ALTER TABLE produk_jualan ADD COLUMN stok '
      'INTEGER NOT NULL DEFAULT 0 CHECK (stok >= 0)',
    );
    await db.execute(
      'ALTER TABLE penjualan ADD COLUMN qty '
      'INTEGER NOT NULL DEFAULT 1 CHECK (qty > 0)',
    );
    await db.execute(
      'ALTER TABLE penjualan ADD COLUMN potong_rekening_modal '
      'INTEGER NOT NULL DEFAULT 1 CHECK (potong_rekening_modal IN (0, 1))',
    );
    await db.execute(
      'ALTER TABLE penjualan ADD COLUMN produk_fisik_id INTEGER '
      'REFERENCES produk_jualan (id) ON DELETE SET NULL',
    );
  }

  Future<void> _buatTabelToko(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE produk_jualan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_kunci TEXT NOT NULL UNIQUE,
        nama TEXT NOT NULL,
        harga_modal_default INTEGER NOT NULL CHECK (harga_modal_default >= 0),
        harga_jual_default INTEGER NOT NULL CHECK (harga_jual_default > 0),
        dibuat_pada TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE penjualan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        produk TEXT NOT NULL,
        harga_modal INTEGER NOT NULL CHECK (harga_modal >= 0),
        harga_jual INTEGER NOT NULL CHECK (harga_jual > 0),
        rekening_modal_id INTEGER NOT NULL REFERENCES rekening (id),
        rekening_tujuan_id INTEGER REFERENCES rekening (id),
        status_lunas INTEGER NOT NULL CHECK (status_lunas IN (0, 1)),
        nama_pembeli TEXT,
        piutang_transaksi_id INTEGER UNIQUE REFERENCES transaksi (id),
        tanggal TEXT NOT NULL,
        dibuat_pada TEXT NOT NULL,
        CHECK ((status_lunas = 1 AND rekening_tujuan_id IS NOT NULL
                AND nama_pembeli IS NULL AND piutang_transaksi_id IS NULL)
            OR (status_lunas = 0 AND rekening_tujuan_id IS NULL
                AND nama_pembeli IS NOT NULL AND piutang_transaksi_id IS NOT NULL))
      )
    ''');
  }

  void _validasiProduk(String nama, int modal, int jual) {
    if (nama.trim().isEmpty || modal < 0 || jual <= 0) {
      throw ArgumentError('Nama produk atau harga tidak valid.');
    }
  }

  Future<int> _simpanProduk(
    DatabaseExecutor db,
    String nama,
    int modal,
    int jual, {
    bool? isProdukFisik,
    int? stok,
  }) async {
    _validasiProduk(nama, modal, jual);
    final bersih = nama.trim();
    final kunci = kunciNamaTagihan(bersih);
    final values = <String, Object?>{
      'nama': bersih,
      'harga_modal_default': modal,
      'harga_jual_default': jual,
    };
    final existing = await db.query(
      'produk_jualan',
      where: 'nama_kunci = ?',
      whereArgs: [kunci],
    );
    if (existing.isNotEmpty) {
      final id = existing.single['id'] as int;
      values.addAll(
        await _jenisDanStokProduk(db, existing.single, isProdukFisik, stok),
      );
      await db.update(
        'produk_jualan',
        values,
        where: 'id = ?',
        whereArgs: [id],
      );
      return id;
    }
    final fisik = isProdukFisik ?? false;
    final stokBaru = stok ?? 0;
    if (stokBaru < 0 || (!fisik && stokBaru != 0)) {
      throw ArgumentError('Jenis produk atau stok tidak valid.');
    }
    return db.insert('produk_jualan', {
      ...values,
      'nama_kunci': kunci,
      'is_produk_fisik': fisik ? 1 : 0,
      'stok': stokBaru,
      'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<bool> _adaPenjualanFisikAktif(DatabaseExecutor db, int id) async {
    final penjualan = await db.query(
      'penjualan',
      columns: ['dibuat_pada'],
      where: 'produk_fisik_id = ?',
      whereArgs: [id],
    );
    return penjualan.any(
      (item) => transaksiMasihDalamBatasEdit(item['dibuat_pada']),
    );
  }

  Future<Map<String, Object?>> _jenisDanStokProduk(
    DatabaseExecutor db,
    Map<String, Object?> produk,
    bool? isProdukFisik,
    int? stok,
  ) async {
    final fisik = isProdukFisik ?? (produk['is_produk_fisik'] == 1);
    final stokBaru = stok ?? (produk['stok'] as int);
    if (stokBaru < 0 || (!fisik && stokBaru != 0)) {
      throw ArgumentError('Jenis produk atau stok tidak valid.');
    }
    if (!fisik && produk['is_produk_fisik'] == 1) {
      final id = produk['id'] as int;
      if (await _adaPenjualanFisikAktif(db, id)) {
        throw StateError(
          'Jenis produk tidak dapat diubah selama penjualan masih dapat dibatalkan.',
        );
      }
      await db.update(
        'penjualan',
        {'produk_fisik_id': null},
        where: 'produk_fisik_id = ?',
        whereArgs: [id],
      );
    }
    return {'is_produk_fisik': fisik ? 1 : 0, 'stok': stokBaru};
  }

  Future<int> simpanProdukJualan({
    required String nama,
    required int hargaModal,
    required int hargaJual,
    bool? isProdukFisik,
    int? stok,
  }) async {
    final db = await database;
    return db.transaction(
      (txn) => _simpanProduk(
        txn,
        nama,
        hargaModal,
        hargaJual,
        isProdukFisik: isProdukFisik,
        stok: stok,
      ),
    );
  }

  Future<int> ubahProdukJualan({
    required int id,
    required String nama,
    required int hargaModal,
    required int hargaJual,
    bool? isProdukFisik,
    int? stok,
  }) async {
    _validasiProduk(nama, hargaModal, hargaJual);
    final db = await database;
    return db.transaction((txn) async {
      final produk = await txn.query(
        'produk_jualan',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (produk.isEmpty) throw StateError('Produk tidak ditemukan.');
      final jenisDanStok = await _jenisDanStokProduk(
        txn,
        produk.single,
        isProdukFisik,
        stok,
      );
      return txn.update(
        'produk_jualan',
        {
          'nama_kunci': kunciNamaTagihan(nama),
          'nama': nama.trim(),
          'harga_modal_default': hargaModal,
          'harga_jual_default': hargaJual,
          ...jenisDanStok,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  Future<int> hapusProdukJualan(int id) async {
    final db = await database;
    return db.transaction((txn) async {
      if (await _adaPenjualanFisikAktif(txn, id)) {
        throw StateError(
          'Produk tidak dapat dihapus selama penjualan masih dapat dibatalkan.',
        );
      }
      final jumlah = await txn.delete(
        'produk_jualan',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (jumlah == 0) throw StateError('Produk tidak ditemukan.');
      return jumlah;
    });
  }

  Future<List<Map<String, dynamic>>> ambilSemuaProdukJualan() async {
    final db = await database;
    return db.query('produk_jualan', orderBy: 'nama COLLATE NOCASE, id');
  }

  Future<void> tambahStokProduk(
    int produkId,
    int tambahanStok, {
    bool catatPengeluaran = false,
    int? rekeningId,
    int? totalBiaya,
  }) async {
    if (tambahanStok <= 0 ||
        (catatPengeluaran &&
            (rekeningId == null || totalBiaya == null || totalBiaya <= 0)) ||
        (!catatPengeluaran && (rekeningId != null || totalBiaya != null))) {
      throw ArgumentError('Data penambahan stok tidak valid.');
    }
    final db = await database;
    await db.transaction((txn) async {
      final hasil = await txn.query(
        'produk_jualan',
        where: 'id = ?',
        whereArgs: [produkId],
      );
      if (hasil.isEmpty) throw StateError('Produk tidak ditemukan.');
      final produk = hasil.single;
      if (produk['is_produk_fisik'] != 1) {
        throw StateError('Stok hanya dapat ditambahkan ke produk fisik.');
      }
      const maksimum = 9223372036854775807;
      if ((produk['stok'] as int) > maksimum - tambahanStok) {
        throw ArgumentError('Data penambahan stok tidak valid.');
      }
      if (catatPengeluaran) {
        await _validasiPengaruhSaldo(txn, 1, rekeningId);
      }
      await txn.update(
        'produk_jualan',
        {'stok': (produk['stok'] as int) + tambahanStok},
        where: 'id = ?',
        whereArgs: [produkId],
      );
      if (catatPengeluaran) {
        final sekarang = DateTime.now();
        await txn.insert('transaksi', {
          'judul': 'Kulakan ${produk['nama']}',
          'nominal': totalBiaya,
          'jenis': 'pengeluaran',
          'rekening_id': rekeningId,
          'kategori': 'Belanja',
          'kategori_ikon': 'shopping_bag',
          'tanggal': DateFormat('yyyy-MM-dd').format(sekarang),
          'dibuat_pada': sekarang.toUtc().toIso8601String(),
          'lunas': 0,
        });
      }
    });
  }

  Future<List<Map<String, dynamic>>> ambilSemuaPenjualan() async {
    final db = await database;
    return db.query('penjualan', orderBy: 'tanggal DESC, id DESC');
  }

  Future<Map<String, dynamic>?> ambilPenjualan(int id) async {
    final db = await database;
    final hasil = await db.query(
      'penjualan',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return hasil.isEmpty ? null : hasil.single;
  }

  Future<int> simpanPenjualan({
    required String produk,
    required int hargaModal,
    required int hargaJual,
    required int rekeningModalId,
    required bool statusLunas,
    required String tanggal,
    int? rekeningTujuanId,
    String? namaPembeli,
    bool simpanKeKatalog = true,
    int? id,
    int? qty,
    bool? potongRekeningModal,
    String? sn, // Null mempertahankan SN saat edit; string kosong menghapusnya.
  }) async {
    final db = await database;
    return db.transaction(
      (txn) => _simpanPenjualanDalamTransaksi(
        txn,
        produk: produk,
        hargaModal: hargaModal,
        hargaJual: hargaJual,
        rekeningModalId: rekeningModalId,
        statusLunas: statusLunas,
        tanggal: tanggal,
        rekeningTujuanId: rekeningTujuanId,
        namaPembeli: namaPembeli,
        simpanKeKatalog: simpanKeKatalog,
        id: id,
        qty: qty,
        potongRekeningModal: potongRekeningModal,
        sn: sn,
      ),
    );
  }

  Future<List<Map<String, dynamic>>> simpanDaftarPenjualan({
    required List<ItemPenjualanBaru> daftarPenjualan,
    required int rekeningModalId,
    required bool statusLunas,
    required String tanggal,
    int? rekeningTujuanId,
    String? namaPembeli,
  }) async {
    if (daftarPenjualan.isEmpty) {
      throw ArgumentError('Daftar penjualan tidak boleh kosong.');
    }
    final db = await database;
    return db.transaction((txn) async {
      final hasil = <Map<String, dynamic>>[];
      for (final item in daftarPenjualan) {
        final id = await _simpanPenjualanDalamTransaksi(
          txn,
          produk: item.produk,
          hargaModal: item.hargaModal,
          hargaJual: item.hargaJual,
          qty: item.qty,
          potongRekeningModal: item.potongRekeningModal,
          simpanKeKatalog: item.simpanKeKatalog,
          sn: item.sn,
          rekeningModalId: rekeningModalId,
          statusLunas: statusLunas,
          tanggal: tanggal,
          rekeningTujuanId: rekeningTujuanId,
          namaPembeli: namaPembeli,
        );
        final rows = await txn.query(
          'penjualan',
          where: 'id = ?',
          whereArgs: [id],
        );
        hasil.add(rows.single);
      }
      return hasil;
    });
  }

  Future<int> _simpanPenjualanDalamTransaksi(
    DatabaseExecutor txn, {
    required String produk,
    required int hargaModal,
    required int hargaJual,
    required int rekeningModalId,
    required bool statusLunas,
    required String tanggal,
    int? rekeningTujuanId,
    String? namaPembeli,
    bool simpanKeKatalog = true,
    int? id,
    int? qty,
    bool? potongRekeningModal,
    String? sn,
  }) async {
    _validasiProduk(produk, hargaModal, hargaJual);
    final parsed = DateTime.tryParse(tanggal);
    if (parsed == null ||
        parsed.toIso8601String().substring(0, 10) != tanggal ||
        (statusLunas && (rekeningTujuanId == null || namaPembeli != null)) ||
        (!statusLunas &&
            (rekeningTujuanId != null ||
                namaPembeli == null ||
                namaPembeli.trim().isEmpty))) {
      throw ArgumentError('Data penjualan tidak valid.');
    }
    await _validasiPengaruhSaldo(txn, 1, rekeningModalId);
    if (statusLunas) await _validasiPengaruhSaldo(txn, 1, rekeningTujuanId);
    Map<String, Object?>? lama;
    Map<String, Object?>? piutangLama;
    if (id != null) {
      final rows = await txn.query(
        'penjualan',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (rows.isEmpty) throw StateError('Penjualan tidak ditemukan.');
      lama = rows.single;
      piutangLama = await _validasiPenghapusanPenjualan(txn, lama);
      if (piutangLama != null) {
        final jadwal = await txn.query(
          'jadwal_angsuran',
          columns: ['id'],
          where: 'transaksi_id = ?',
          whereArgs: [piutangLama['id']],
          limit: 1,
        );
        if (jadwal.isNotEmpty) {
          throw StateError(
            'Penjualan dengan jadwal cicilan tidak dapat diubah.',
          );
        }
      }
      await _kembalikanStokPenjualan(txn, lama);
      await txn.delete('penjualan', where: 'id = ?', whereArgs: [id]);
      if (piutangLama != null) {
        await txn.delete(
          'transaksi',
          where: 'id = ?',
          whereArgs: [piutangLama['id']],
        );
      }
    }
    final produkSama =
        lama != null &&
        kunciNamaTagihan(lama['produk'] as String) == kunciNamaTagihan(produk);
    Map<String, Object?>? produkFisik;
    if (produkSama && lama['produk_fisik_id'] != null) {
      final hasil = await txn.query(
        'produk_jualan',
        where: 'id = ?',
        whereArgs: [lama['produk_fisik_id']],
      );
      if (hasil.isEmpty || hasil.single['is_produk_fisik'] != 1) {
        throw StateError('Produk fisik penjualan tidak ditemukan.');
      }
      produkFisik = hasil.single;
    } else if (!produkSama) {
      final hasil = await txn.query(
        'produk_jualan',
        where: 'nama_kunci = ? AND is_produk_fisik = 1',
        whereArgs: [kunciNamaTagihan(produk)],
      );
      if (hasil.isNotEmpty) produkFisik = hasil.single;
    }
    final produkSamaUntukStok =
        produkSama ||
        (lama?['produk_fisik_id'] != null &&
            lama?['produk_fisik_id'] == produkFisik?['id']);
    final jumlah = qty ?? (produkSamaUntukStok ? lama!['qty'] as int : 1);
    const maksimum = 9223372036854775807;
    if (jumlah <= 0 ||
        hargaModal > maksimum ~/ jumlah ||
        hargaJual > maksimum ~/ jumlah) {
      throw ArgumentError('Jumlah atau harga penjualan tidak valid.');
    }
    final totalModal = hargaModal * jumlah;
    final totalJual = hargaJual * jumlah;
    final potongModal =
        potongRekeningModal ??
        (produkSamaUntukStok
            ? lama!['potong_rekening_modal'] == 1
            : produkFisik == null);
    if (produkFisik != null) {
      final jumlahDiubah = await txn.rawUpdate(
        'UPDATE produk_jualan SET stok = stok - ? '
        'WHERE id = ? AND is_produk_fisik = 1 AND stok >= ?',
        [jumlah, produkFisik['id'], jumlah],
      );
      if (jumlahDiubah != 1) {
        throw StateError('Stok produk tidak mencukupi.');
      }
    }
    final waktu =
        lama?['dibuat_pada'] as String? ??
        DateTime.now().toUtc().toIso8601String();
    int? piutangId;
    if (!statusLunas) {
      final nama = namaPembeli!.trim();
      final items = await _tagihanUntukSiklus(txn, nama, 'piutang');
      final namaSama =
          piutangLama != null &&
          kunciNamaTagihan(piutangLama['nama_orang'] as String) ==
              kunciNamaTagihan(nama);
      piutangId = await txn.insert('transaksi', {
        if (piutangLama != null) 'id': piutangLama['id'],
        'judul': produk.trim(),
        'nominal': totalJual,
        'jenis': 'piutang',
        'nama_orang': nama,
        if (namaSama) 'nomor_hp': piutangLama['nomor_hp'],
        'tanggal': tanggal,
        'dibuat_pada': waktu,
        'lunas': 0,
        'pengaruhi_saldo': 0,
        'siklus_tagihan': namaSama
            ? piutangLama['siklus_tagihan']
            : await _pilihSiklusTagihan(txn, nama, 'piutang', items),
      });
    }
    final hasilId = await txn.insert('penjualan', {
      'id': ?id,
      'produk': produk.trim(),
      'sn': sn == null && lama != null
          ? lama['sn']
          : (sn?.trim().isEmpty ?? true)
          ? null
          : sn!.trim(),
      'harga_modal': totalModal,
      'harga_jual': totalJual,
      'qty': jumlah,
      'potong_rekening_modal': potongModal ? 1 : 0,
      'produk_fisik_id': produkFisik?['id'],
      'rekening_modal_id': rekeningModalId,
      'rekening_tujuan_id': rekeningTujuanId,
      'status_lunas': statusLunas ? 1 : 0,
      'nama_pembeli': namaPembeli?.trim(),
      'piutang_transaksi_id': piutangId,
      'tanggal': tanggal,
      'dibuat_pada': waktu,
    });
    if (simpanKeKatalog) {
      if (produkFisik != null) {
        await txn.update(
          'produk_jualan',
          {'harga_modal_default': hargaModal, 'harga_jual_default': hargaJual},
          where: 'id = ?',
          whereArgs: [produkFisik['id']],
        );
      } else {
        await _simpanProduk(txn, produk, hargaModal, hargaJual);
      }
    }
    return hasilId;
  }

  Future<void> _kembalikanStokPenjualan(
    DatabaseExecutor txn,
    Map<String, Object?> penjualan,
  ) async {
    final id = penjualan['produk_fisik_id'];
    if (id == null) return;
    final qty = penjualan['qty'] as int;
    const maksimum = 9223372036854775807;
    final jumlah = await txn.rawUpdate(
      'UPDATE produk_jualan SET stok = stok + ? '
      'WHERE id = ? AND is_produk_fisik = 1 AND stok <= ?',
      [qty, id, maksimum - qty],
    );
    if (jumlah != 1) {
      throw StateError('Stok produk penjualan tidak dapat dikembalikan.');
    }
  }

  Future<Map<String, Object?>?> _validasiPenghapusanPenjualan(
    DatabaseExecutor txn,
    Map<String, Object?> item,
  ) async {
    if (!transaksiMasihDalamBatasEdit(item['dibuat_pada'])) {
      throw StateError(
        'Batas waktu mengubah atau menghapus penjualan sudah lewat.',
      );
    }
    final piutangId = item['piutang_transaksi_id'] as int?;
    if (piutangId == null) return null;
    final tagihan = (await txn.query(
      'transaksi',
      where: 'id = ?',
      whereArgs: [piutangId],
    )).single;
    final pembayaran = await txn.query(
      'angsuran',
      columns: ['id'],
      where: 'transaksi_id = ?',
      whereArgs: [piutangId],
      limit: 1,
    );
    final kelompok = await txn.query(
      'pembayaran_kelompok',
      columns: ['id'],
      where: 'nama_kunci = ? AND jenis = ? AND siklus_tagihan = ?',
      whereArgs: [
        kunciNamaTagihan(tagihan['nama_orang'] as String),
        'piutang',
        tagihan['siklus_tagihan'],
      ],
      limit: 1,
    );
    if (pembayaran.isNotEmpty ||
        kelompok.isNotEmpty ||
        tagihan['lunas'] == 1 ||
        tagihan['ditandai_lunas'] == 1) {
      throw StateError(
        'Penjualan dengan piutang yang sudah dibayar tidak dapat diubah atau dihapus.',
      );
    }
    return tagihan;
  }

  Future<int> hapusPenjualan(int id) async {
    final db = await database;
    return db.transaction((txn) async {
      final rows = await txn.query(
        'penjualan',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (rows.isEmpty) throw StateError('Penjualan tidak ditemukan.');
      final item = rows.single;
      await _validasiPenghapusanPenjualan(txn, item);
      await _kembalikanStokPenjualan(txn, item);
      final piutangId = item['piutang_transaksi_id'] as int?;
      final jumlah = await txn.delete(
        'penjualan',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (piutangId != null) {
        await txn.delete('transaksi', where: 'id = ?', whereArgs: [piutangId]);
      }
      return jumlah;
    });
  }

  Future<void> _pastikanBukanPiutangPenjualan(
    DatabaseExecutor db,
    int id,
  ) async {
    final rows = await db.query(
      'penjualan',
      columns: ['id'],
      where: 'piutang_transaksi_id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isNotEmpty) {
      throw StateError(
        'Piutang penjualan hanya dapat dihapus melalui penjualan dan tidak dapat diubah.',
      );
    }
  }

  Future<void> _perbaruiKategoriArusKasTagihan(DatabaseExecutor db) async {
    await db.rawUpdate(
      '''
      UPDATE transaksi
      SET kategori = CASE COALESCE(
        (SELECT jenis FROM transaksi AS tagihan
         WHERE tagihan.id = transaksi.sumber_hutang_id),
        (SELECT tagihan.jenis FROM angsuran
         JOIN transaksi AS tagihan ON tagihan.id = angsuran.transaksi_id
         WHERE angsuran.id = transaksi.sumber_angsuran_id),
        (SELECT jenis FROM pembayaran_kelompok
         WHERE id = transaksi.sumber_pembayaran_id)
      )
        WHEN 'hutang' THEN 'Hutang'
        WHEN 'piutang' THEN 'Piutang'
        ELSE kategori
      END,
      kategori_ikon = ?
      WHERE is_arus_kas_hutang = 1
    ''',
      [_ikonArusKasTagihan],
    );
  }

  Future<void> _buatTabelKategoriBuatan(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE kategori_buatan (
        kunci TEXT PRIMARY KEY NOT NULL,
        nama TEXT NOT NULL,
        ikon TEXT NOT NULL
      )
    ''');
  }

  Future<void> _simpanKategoriBuatan(
    DatabaseExecutor db,
    String nama,
    String ikon,
  ) async {
    final namaBersih = nama.trim();
    if (namaBersih.isEmpty || kategoriTermasukBawaan(namaBersih)) return;
    await db.insert('kategori_buatan', {
      'kunci': kunciKategori(namaBersih),
      'nama': namaBersih,
      'ikon': ikon.trim().isEmpty ? 'category' : ikon.trim(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> _imporKategoriDariTransaksi(DatabaseExecutor db) async {
    final rows = await db.query(
      'transaksi',
      columns: ['kategori', 'kategori_ikon'],
      where:
          "jenis IN ('pemasukan', 'pengeluaran') "
          'AND kategori IS NOT NULL AND is_arus_kas_hutang = 0',
      orderBy: 'id ASC',
    );
    for (final item in rows) {
      final nama = item['kategori'];
      if (nama is String) {
        await _simpanKategoriBuatan(
          db,
          nama,
          item['kategori_ikon']?.toString() ?? 'category',
        );
      }
    }
  }

  Future<List<Map<String, dynamic>>> ambilKategoriBuatan() async {
    final db = await database;
    return db.query('kategori_buatan', orderBy: 'nama COLLATE NOCASE');
  }

  Future<void> hapusKategoriBuatan(String kunci) async {
    final db = await database;
    final jumlah = await db.delete(
      'kategori_buatan',
      where: 'kunci = ?',
      whereArgs: [kunci],
    );
    if (jumlah != 1) throw StateError('Kategori tidak ditemukan.');
  }

  Future<void> _tambahKolomBuktiPembayaran(DatabaseExecutor db) async {
    for (final tabel in ['angsuran', 'pembayaran_kelompok']) {
      await db.execute('ALTER TABLE $tabel ADD COLUMN bukti_pembayaran TEXT');
    }
  }

  Future<void> _tambahKolomArusKasTagihan(DatabaseExecutor db) async {
    await db.execute(
      'ALTER TABLE transaksi ADD COLUMN pengaruhi_saldo INTEGER NOT NULL DEFAULT 0',
    );
    await db.execute(
      'ALTER TABLE transaksi ADD COLUMN is_arus_kas_hutang INTEGER NOT NULL DEFAULT 0',
    );
    await db.execute(
      'ALTER TABLE transaksi ADD COLUMN sumber_hutang_id INTEGER '
      'REFERENCES transaksi (id) ON DELETE CASCADE',
    );
    await db.execute(
      'ALTER TABLE transaksi ADD COLUMN sumber_angsuran_id INTEGER '
      'REFERENCES angsuran (id) ON DELETE CASCADE',
    );
    await db.execute(
      'ALTER TABLE transaksi ADD COLUMN sumber_pembayaran_id INTEGER '
      'REFERENCES pembayaran_kelompok (id) ON DELETE CASCADE',
    );
    for (final tabel in ['angsuran', 'pembayaran_kelompok']) {
      await db.execute(
        'ALTER TABLE $tabel ADD COLUMN pengaruhi_saldo INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE $tabel ADD COLUMN rekening_id INTEGER REFERENCES rekening (id)',
      );
    }
    for (final kolom in [
      'sumber_hutang_id',
      'sumber_angsuran_id',
      'sumber_pembayaran_id',
    ]) {
      await db.execute(
        'CREATE UNIQUE INDEX idx_transaksi_$kolom ON transaksi ($kolom)',
      );
    }
  }

  Future<void> _validasiPengaruhSaldo(
    DatabaseExecutor db,
    Object? pengaruhiSaldo,
    Object? rekeningId,
  ) async {
    if (pengaruhiSaldo != 0 && pengaruhiSaldo != 1) {
      throw ArgumentError('Pilihan pengaruh saldo tidak valid.');
    }
    if (pengaruhiSaldo == 1) {
      if (rekeningId is! int ||
          (await db.query(
            'rekening',
            columns: ['id'],
            where: 'id = ?',
            whereArgs: [rekeningId],
            limit: 1,
          )).isEmpty) {
        throw ArgumentError('Rekening transaksi tidak valid.');
      }
    } else if (rekeningId != null) {
      throw ArgumentError('Rekening tidak boleh dipilih tanpa pengaruh saldo.');
    }
  }

  Future<void> _sinkronkanArusKasTagihan(
    DatabaseExecutor db, {
    required String kolomSumber,
    required int sumberId,
    required int pengaruhiSaldo,
    required int? rekeningId,
    required String jenisTagihan,
    required bool pembayaran,
    required int nominal,
    required String tanggal,
    required String judul,
    required String dibuatPada,
  }) async {
    await _validasiPengaruhSaldo(db, pengaruhiSaldo, rekeningId);
    if (pengaruhiSaldo == 0) {
      await db.delete(
        'transaksi',
        where: '$kolomSumber = ?',
        whereArgs: [sumberId],
      );
      return;
    }
    final jenisKas = (jenisTagihan == 'hutang') != pembayaran
        ? 'pemasukan'
        : 'pengeluaran';
    final kategori = switch (jenisTagihan) {
      'hutang' => 'Hutang',
      'piutang' => 'Piutang',
      _ => throw ArgumentError('Jenis tagihan tidak valid.'),
    };
    final values = <String, Object?>{
      'judul': judul,
      'nominal': nominal,
      'jenis': jenisKas,
      'kategori': kategori,
      'kategori_ikon': _ikonArusKasTagihan,
      'rekening_id': rekeningId,
      'tanggal': tanggal,
      'dibuat_pada': dibuatPada,
      'lunas': 0,
      'is_arus_kas_hutang': 1,
      kolomSumber: sumberId,
    };
    final changed = await db.update(
      'transaksi',
      values,
      where: '$kolomSumber = ?',
      whereArgs: [sumberId],
    );
    if (changed == 0) await db.insert('transaksi', values);
  }

  Future<void> _buatTabelRekening(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE rekening (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL COLLATE NOCASE UNIQUE,
        saldo_awal INTEGER NOT NULL DEFAULT 0,
        dibuat_pada TEXT NOT NULL
      )
    ''');
  }

  Future<void> _buatTabelTransfer(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE transfer (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        rekening_asal_id INTEGER NOT NULL,
        rekening_tujuan_id INTEGER NOT NULL,
        nominal INTEGER NOT NULL,
        tanggal TEXT NOT NULL,
        keterangan TEXT NOT NULL,
        FOREIGN KEY (rekening_asal_id) REFERENCES rekening (id),
        FOREIGN KEY (rekening_tujuan_id) REFERENCES rekening (id)
      )
    ''');
  }

  Future<void> _buatTabelAngsuran(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE angsuran (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        transaksi_id INTEGER NOT NULL,
        nominal INTEGER NOT NULL,
        tanggal TEXT NOT NULL,
        keterangan TEXT NOT NULL DEFAULT '',
        gunakan_nomor_urut INTEGER NOT NULL DEFAULT 1,
        dibuat_pada TEXT,
        arus_pembayaran_id INTEGER,
        FOREIGN KEY (transaksi_id) REFERENCES transaksi (id) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _tambahPenandaPelunasan(DatabaseExecutor db) async {
    await db.execute(
      'ALTER TABLE angsuran ADD COLUMN pelunasan_checkbox INTEGER NOT NULL DEFAULT 0',
    );
    await db.execute(
      'CREATE UNIQUE INDEX angsuran_pelunasan_checkbox '
      'ON angsuran(transaksi_id) WHERE pelunasan_checkbox = 1',
    );
  }

  Future<void> _buatTabelJadwalAngsuran(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE jadwal_angsuran (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        transaksi_id INTEGER NOT NULL,
        nomor INTEGER NOT NULL,
        nominal INTEGER NOT NULL,
        tanggal_jatuh_tempo TEXT NOT NULL,
        angsuran_id INTEGER UNIQUE,
        FOREIGN KEY (transaksi_id) REFERENCES transaksi (id) ON DELETE CASCADE,
        FOREIGN KEY (angsuran_id) REFERENCES angsuran (id) ON DELETE SET NULL
      )
    ''');
  }

  Future<void> _buatTabelPembayaranKelompok(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE pembayaran_kelompok (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_kunci TEXT NOT NULL,
        jenis TEXT NOT NULL CHECK (jenis IN ('hutang', 'piutang')),
        siklus_tagihan INTEGER NOT NULL,
        nominal INTEGER NOT NULL CHECK (nominal > 0),
        tanggal TEXT NOT NULL,
        dibuat_pada TEXT NOT NULL
      )
    ''');
  }

  Future<void> _tambahKeteranganPembayaranKelompok(DatabaseExecutor db) async {
    await db.execute(
      "ALTER TABLE pembayaran_kelompok ADD COLUMN keterangan TEXT NOT NULL DEFAULT 'Pembayaran'",
    );
  }

  Future<void> _buatTabelSumberNotifikasi(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE sumber_notifikasi (
        notification_id TEXT PRIMARY KEY
      )
    ''');
  }

  Future<void> _pisahkanSiklusLama(DatabaseExecutor db) async {
    final rows = await db.rawQuery('''
      SELECT transaksi.*, COALESCE(SUM(angsuran.nominal), 0) AS total_terbayar
      FROM transaksi
      LEFT JOIN angsuran ON angsuran.transaksi_id = transaksi.id
      WHERE transaksi.jenis IN ('hutang', 'piutang')
      GROUP BY transaksi.id
    ''');
    final kelompok = <(String, String), List<Map<String, Object?>>>{};
    for (final item in rows) {
      final kunci = (
        kunciNamaTagihan(item['nama_orang']?.toString() ?? ''),
        item['jenis'] as String,
      );
      kelompok.putIfAbsent(kunci, () => []).add(item);
    }
    for (final items in kelompok.values) {
      bool lunas(Map<String, Object?> item) =>
          item['lunas'] == 1 ||
          item['ditandai_lunas'] == 1 ||
          (item['total_terbayar'] as int) >= totalKewajibanTagihan(item);
      if (!items.any(lunas) || items.every(lunas)) continue;
      for (final item in items.where((item) => !lunas(item))) {
        await db.update(
          'transaksi',
          {'siklus_tagihan': 1},
          where: 'id = ?',
          whereArgs: [item['id']],
        );
      }
    }
  }

  Future<int> _pilihSiklusTagihan(
    DatabaseExecutor db,
    String nama,
    String jenis,
    List<Map<String, Object?>> items, {
    int? pilihan,
  }) async {
    if (items.isEmpty) return 0;
    final saldo = <int, int>{};
    final saldoNonCicilan = <int, int>{};
    var terakhir = 0;
    for (final item in items) {
      final siklus = item['siklus_tagihan'] as int? ?? 0;
      if (siklus > terakhir) terakhir = siklus;
      if (item['lunas'] != 1 &&
          item['ditandai_lunas'] != 1 &&
          (item['total_terbayar'] as int) < totalKewajibanTagihan(item)) {
        final sisa =
            totalKewajibanTagihan(item) - (item['total_terbayar'] as int);
        if (item['sistem_cicilan'] == 1) {
          saldo[siklus] = (saldo[siklus] ?? 0) + sisa;
        } else {
          saldoNonCicilan[siklus] = (saldoNonCicilan[siklus] ?? 0) + sisa;
        }
      }
    }
    final pembayaran = await db.query(
      'pembayaran_kelompok',
      where: 'nama_kunci = ? AND jenis = ?',
      whereArgs: [kunciNamaTagihan(nama), jenis],
    );
    for (final item in pembayaran) {
      final siklus = item['siklus_tagihan'] as int;
      saldoNonCicilan[siklus] =
          (saldoNonCicilan[siklus] ?? 0) - (item['nominal'] as int);
    }
    final terbuka = <int>{
      ...saldo.entries.where((item) => item.value > 0).map((item) => item.key),
      ...saldoNonCicilan.entries
          .where((item) => item.value > 0)
          .map((item) => item.key),
    };
    if (pilihan != null && terbuka.contains(pilihan)) return pilihan;
    if (terbuka.isNotEmpty) return terbuka.reduce((a, b) => a > b ? a : b);
    return terakhir + 1;
  }

  Future<List<Map<String, Object?>>> _tagihanUntukSiklus(
    DatabaseExecutor db,
    String nama,
    String jenis,
  ) async {
    final rows = await db.rawQuery(
      '''
      SELECT transaksi.*, COALESCE(SUM(angsuran.nominal), 0) AS total_terbayar,
        EXISTS(SELECT 1 FROM jadwal_angsuran
          WHERE jadwal_angsuran.transaksi_id = transaksi.id) AS sistem_cicilan
      FROM transaksi
      LEFT JOIN angsuran ON angsuran.transaksi_id = transaksi.id
      WHERE transaksi.jenis = ?
      GROUP BY transaksi.id
    ''',
      [jenis],
    );
    return rows
        .where(
          (item) =>
              kunciNamaTagihan(item['nama_orang']?.toString() ?? '') ==
              kunciNamaTagihan(nama),
        )
        .toList();
  }

  // Tambah data baru
  Future<int> tambahTransaksi(
    Map<String, dynamic> data, {
    int? siklusTagihan,
  }) async {
    final jenis = data['jenis'];
    final simpanKategori = data['simpan_kategori_baru'] ?? false;
    if (simpanKategori is! bool) {
      throw ArgumentError('Pilihan kategori tidak valid.');
    }
    if (data['is_arus_kas_hutang'] != null ||
        data['sumber_hutang_id'] != null ||
        data['sumber_angsuran_id'] != null ||
        data['sumber_pembayaran_id'] != null) {
      throw ArgumentError('Arus kas terkait hanya dapat dibuat dari tagihan.');
    }
    final tagihan = jenis == 'hutang' || jenis == 'piutang';
    final pengaruhiSaldo = data['pengaruhi_saldo'] ?? 0;
    final catatUangMuka = data['catat_uang_muka'] ?? false;
    final buktiUangMuka = data['bukti_uang_muka'];
    if (buktiUangMuka != null && buktiUangMuka is! String) {
      throw ArgumentError('Bukti pembayaran tidak valid.');
    }
    await validasiBuktiPembayaran(buktiUangMuka as String?);
    if (buktiUangMuka != null && catatUangMuka != true) {
      throw ArgumentError('Bukti uang muka memerlukan pembayaran uang muka.');
    }
    if (catatUangMuka is! bool) {
      throw ArgumentError('Pilihan pencatatan uang muka tidak valid.');
    }
    if (!tagihan && pengaruhiSaldo != 0) {
      throw ArgumentError(
        'Pilihan pengaruh saldo hanya berlaku untuk tagihan.',
      );
    }
    if (tagihan &&
        (pengaruhiSaldo == 1 || catatUangMuka) &&
        (data['tanggal'] is! String || data['judul'] is! String)) {
      throw ArgumentError('Tanggal atau keterangan tagihan tidak valid.');
    }
    if ((jenis == 'pemasukan' || jenis == 'pengeluaran') &&
        data['rekening_id'] is! int) {
      throw ArgumentError('Rekening transaksi tidak valid.');
    }
    final jadwalMentah = data['jadwal_angsuran'];
    if (jadwalMentah != null && jadwalMentah is! List) {
      throw ArgumentError('Jadwal cicilan tidak valid.');
    }
    final jadwal = <Map<String, dynamic>>[];
    if (jadwalMentah is List) {
      for (final item in jadwalMentah) {
        if (item is! Map ||
            item['nominal'] is! int ||
            item['tanggal_jatuh_tempo'] is! String) {
          throw ArgumentError('Jadwal cicilan tidak valid.');
        }
        final nominal = item['nominal'] as int;
        final tanggal = item['tanggal_jatuh_tempo'] as String;
        final parsed = DateTime.tryParse(tanggal);
        if (nominal <= 0 ||
            parsed == null ||
            parsed.toIso8601String().substring(0, 10) != tanggal) {
          throw ArgumentError('Jadwal cicilan tidak valid.');
        }
        jadwal.add({'nominal': nominal, 'tanggal_jatuh_tempo': tanggal});
      }
    }
    final totalJadwal = jadwal.fold<int>(
      0,
      (total, cicilan) => total + (cicilan['nominal'] as int),
    );
    final nominal = data['nominal'];
    final uangMuka = data['uang_muka'] ?? 0;
    final bungaCicilan = data['bunga_cicilan'] ?? 0;
    if (nominal is! int ||
        nominal <= 0 ||
        uangMuka is! int ||
        bungaCicilan is! int ||
        uangMuka < 0 ||
        uangMuka > nominal ||
        bungaCicilan < 0) {
      throw ArgumentError('Nominal, uang muka, atau bunga tidak valid.');
    }
    if (jadwal.isNotEmpty) {
      final totalRencana = totalJadwal + uangMuka;
      final bungaDiharapkan = totalRencana > nominal
          ? totalRencana - nominal
          : 0;
      if ((jenis != 'hutang' && jenis != 'piutang') ||
          bungaCicilan != bungaDiharapkan) {
        throw ArgumentError('Jadwal cicilan atau bunga tidak valid.');
      }
    } else if (uangMuka != 0 || bungaCicilan != 0) {
      throw ArgumentError('Uang muka dan bunga memerlukan jadwal cicilan.');
    }
    if (catatUangMuka && (!tagihan || jadwal.isEmpty || uangMuka <= 0)) {
      throw ArgumentError('Pencatatan uang muka memerlukan jadwal cicilan.');
    }

    final db = await database;
    final transaksi = {...data}
      ..remove('jadwal_angsuran')
      ..remove('catat_uang_muka')
      ..remove('simpan_kategori_baru')
      ..remove('bukti_uang_muka')
      ..['uang_muka'] = uangMuka
      ..['bunga_cicilan'] = bungaCicilan
      ..['dibuat_pada'] =
          data['dibuat_pada'] ?? DateTime.now().toUtc().toIso8601String();
    return db.transaction((txn) async {
      if (tagihan) {
        await _validasiPengaruhSaldo(
          txn,
          pengaruhiSaldo,
          transaksi['rekening_id'],
        );
      }
      if (jenis == 'hutang' || jenis == 'piutang') {
        final items = await _tagihanUntukSiklus(
          txn,
          transaksi['nama_orang']?.toString() ?? '',
          jenis as String,
        );
        transaksi['siklus_tagihan'] = await _pilihSiklusTagihan(
          txn,
          transaksi['nama_orang']?.toString() ?? '',
          jenis,
          items,
          pilihan: siklusTagihan,
        );
      }
      final transaksiId = await txn.insert('transaksi', transaksi);
      if (simpanKategori && (jenis == 'pemasukan' || jenis == 'pengeluaran')) {
        await _simpanKategoriBuatan(
          txn,
          transaksi['kategori']?.toString() ?? '',
          transaksi['kategori_ikon']?.toString() ?? 'category',
        );
      }
      if (tagihan && pengaruhiSaldo == 1) {
        await _sinkronkanArusKasTagihan(
          txn,
          kolomSumber: 'sumber_hutang_id',
          sumberId: transaksiId,
          pengaruhiSaldo: pengaruhiSaldo as int,
          rekeningId: transaksi['rekening_id'] as int?,
          jenisTagihan: jenis as String,
          pembayaran: false,
          nominal: nominal,
          tanggal: transaksi['tanggal'] as String,
          judul: transaksi['judul'] as String? ?? '',
          dibuatPada: transaksi['dibuat_pada'] as String,
        );
      }
      for (var index = 0; index < jadwal.length; index++) {
        await txn.insert('jadwal_angsuran', {
          'transaksi_id': transaksiId,
          'nomor': index + 1,
          ...jadwal[index],
        });
      }
      if (catatUangMuka) {
        await _simpanAngsuranBaru(
          txn,
          transaksiId: transaksiId,
          jenis: jenis as String,
          judul: transaksi['judul'] as String,
          nominal: uangMuka,
          tanggal: transaksi['tanggal'] as String,
          keterangan: 'DP',
          gunakanNomorUrut: false,
          pengaruhiSaldo: pengaruhiSaldo as int,
          rekeningId: transaksi['rekening_id'] as int?,
          dibuatPada: transaksi['dibuat_pada'] as String,
          buktiPembayaran: buktiUangMuka,
        );
        if (uangMuka == nominal + bungaCicilan) {
          await txn.update(
            'transaksi',
            {'lunas': 1},
            where: 'id = ?',
            whereArgs: [transaksiId],
          );
        }
      }
      return transaksiId;
    });
  }

  Future<void> catatArusTagihan({
    required String namaOrang,
    required String jenis,
    required bool terima,
    required int nominal,
    required String tanggal,
    required String keterangan,
    int? siklusTagihan,
    int pengaruhiSaldo = 0,
    int? rekeningId,
    String? buktiPembayaran,
    bool harusLunas = false,
  }) async {
    final nama = namaOrang.trim();
    final judul = keterangan.trim();
    final parsed = DateTime.tryParse(tanggal);
    if (nama.isEmpty ||
        (jenis != 'hutang' && jenis != 'piutang') ||
        nominal <= 0 ||
        parsed == null ||
        parsed.toIso8601String().substring(0, 10) != tanggal) {
      throw ArgumentError('Isi keterangan dan nominal yang valid.');
    }

    await validasiBuktiPembayaran(buktiPembayaran);
    if (buktiPembayaran != null && terima != (jenis == 'piutang')) {
      throw ArgumentError('Bukti hanya berlaku untuk pembayaran.');
    }
    final db = await database;
    await db.transaction((txn) async {
      await _validasiPengaruhSaldo(txn, pengaruhiSaldo, rekeningId);
      final semua = await txn.rawQuery('''
        SELECT transaksi.*,
          COALESCE(SUM(angsuran.nominal), 0) AS total_terbayar,
          EXISTS(
            SELECT 1 FROM jadwal_angsuran
            WHERE jadwal_angsuran.transaksi_id = transaksi.id
          ) AS sistem_cicilan
        FROM transaksi
        LEFT JOIN angsuran ON angsuran.transaksi_id = transaksi.id
        WHERE transaksi.jenis IN ('hutang', 'piutang')
        GROUP BY transaksi.id
      ''');
      final milikOrang = semua
          .where(
            (item) =>
                kunciNamaTagihan(item['nama_orang']?.toString() ?? '') ==
                    kunciNamaTagihan(nama) &&
                item['jenis'] == jenis,
          )
          .toList();
      if (milikOrang.isEmpty) {
        throw StateError('Catatan orang ini tidak ditemukan.');
      }
      final membayar = terima == (jenis == 'piutang');
      if (!membayar) {
        if (judul.isEmpty) {
          throw ArgumentError(
            jenis == 'hutang'
                ? 'Isi keterangan untuk hutang baru.'
                : 'Isi keterangan untuk piutang baru.',
          );
        }
        final dibuatPada = DateTime.now().toUtc().toIso8601String();
        final id = await txn.insert('transaksi', {
          'judul': judul,
          'nama_orang': nama,
          'nominal': nominal,
          'jenis': jenis,
          'tanggal': tanggal,
          'dibuat_pada': dibuatPada,
          'lunas': 0,
          'pengaruhi_saldo': pengaruhiSaldo,
          'rekening_id': rekeningId,
          'siklus_tagihan': await _pilihSiklusTagihan(
            txn,
            nama,
            jenis,
            milikOrang,
            pilihan: siklusTagihan,
          ),
        });
        await _sinkronkanArusKasTagihan(
          txn,
          kolomSumber: 'sumber_hutang_id',
          sumberId: id,
          pengaruhiSaldo: pengaruhiSaldo,
          rekeningId: rekeningId,
          jenisTagihan: jenis,
          pembayaran: false,
          nominal: nominal,
          tanggal: tanggal,
          judul: judul,
          dibuatPada: dibuatPada,
        );
        return;
      }

      final siklusPembayaran =
          siklusTagihan ??
          await _pilihSiklusTagihan(txn, nama, jenis, milikOrang);
      final terbuka = milikOrang
          .where(
            (item) =>
                item['sistem_cicilan'] == 0 &&
                item['siklus_tagihan'] == siklusPembayaran &&
                item['lunas'] != 1 &&
                item['ditandai_lunas'] != 1 &&
                totalKewajibanTagihan(item) > (item['total_terbayar'] as int),
          )
          .toList();
      if (terbuka.isEmpty) {
        throw StateError(
          jenis == 'hutang'
              ? 'Tidak ada Hutang non-cicilan yang belum lunas.'
              : 'Tidak ada Piutang non-cicilan yang belum lunas.',
        );
      }
      final totalSisaAwal = terbuka.fold<int>(
        0,
        (total, item) =>
            total +
            totalKewajibanTagihan(item) -
            (item['total_terbayar'] as int),
      );
      final pembayaranSebelumnya = await txn.rawQuery(
        'SELECT COALESCE(SUM(nominal), 0) AS total FROM pembayaran_kelompok '
        'WHERE nama_kunci = ? AND jenis = ? AND siklus_tagihan = ?',
        [kunciNamaTagihan(nama), jenis, siklusPembayaran],
      );
      final totalSisa =
          totalSisaAwal - (pembayaranSebelumnya.first['total'] as int);
      if (totalSisa <= 0) {
        throw StateError(
          jenis == 'hutang'
              ? 'Tidak ada Hutang non-cicilan yang belum lunas.'
              : 'Tidak ada Piutang non-cicilan yang belum lunas.',
        );
      }
      if (nominal > totalSisa) {
        throw ArgumentError(
          jenis == 'hutang'
              ? 'Pembayaran melebihi sisa Hutang non-cicilan.'
              : 'Pembayaran melebihi sisa Piutang non-cicilan.',
        );
      }
      if (harusLunas && nominal != totalSisa) {
        throw StateError('Sisa tagihan berubah. Coba lagi.');
      }

      final dibuatPada = DateTime.now().toUtc().toIso8601String();
      final keteranganPembayaran = judul.isEmpty ? 'Pembayaran' : judul;
      final id = await txn.insert('pembayaran_kelompok', {
        'nama_kunci': kunciNamaTagihan(nama),
        'jenis': jenis,
        'siklus_tagihan': siklusPembayaran,
        'nominal': nominal,
        'tanggal': tanggal,
        'dibuat_pada': dibuatPada,
        'pengaruhi_saldo': pengaruhiSaldo,
        'rekening_id': rekeningId,
        'bukti_pembayaran': buktiPembayaran,
        'keterangan': keteranganPembayaran,
      });
      await _sinkronkanArusKasTagihan(
        txn,
        kolomSumber: 'sumber_pembayaran_id',
        sumberId: id,
        pengaruhiSaldo: pengaruhiSaldo,
        rekeningId: rekeningId,
        jenisTagihan: jenis,
        pembayaran: true,
        nominal: nominal,
        tanggal: tanggal,
        judul: keteranganPembayaran,
        dibuatPada: dibuatPada,
      );
    });
  }

  Future<bool> tambahTransaksiNotifikasi(Map<String, dynamic> data) async {
    final notificationId = data['id'];
    final nominal = data['nominal'];
    final jenis = data['jenis'];
    final aplikasi = data['aplikasi'];
    final tanggal = data['tanggal'];
    if (notificationId is! String ||
        notificationId.isEmpty ||
        nominal is! int ||
        nominal <= 0 ||
        (jenis != 'pemasukan' && jenis != 'pengeluaran') ||
        aplikasi is! String ||
        aplikasi.trim().isEmpty ||
        tanggal is! String ||
        DateTime.tryParse(tanggal) == null) {
      throw ArgumentError('Data transaksi notifikasi tidak valid.');
    }

    final db = await database;
    return db.transaction((txn) async {
      final sumberSudahDicatat = await txn.query(
        'sumber_notifikasi',
        columns: ['notification_id'],
        where: 'notification_id = ?',
        whereArgs: [notificationId],
        limit: 1,
      );
      if (sumberSudahDicatat.isNotEmpty) return false;

      final rekening = await txn.query(
        'rekening',
        columns: ['id'],
        orderBy: 'id ASC',
        limit: 1,
      );
      if (rekening.isEmpty) {
        throw StateError(
          'Rekening untuk transaksi notifikasi tidak ditemukan.',
        );
      }

      final transaksiId = await txn.insert('transaksi', {
        'judul': 'Transaksi ${aplikasi.trim()}',
        'nominal': nominal,
        'jenis': jenis,
        'rekening_id': rekening.first['id'],
        'kategori': 'Lainnya',
        'kategori_ikon': 'category',
        'tanggal': tanggal,
        'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
        'lunas': 0,
      });
      await txn.insert('sumber_notifikasi', {
        'notification_id': notificationId,
      });
      return transaksiId > 0;
    });
  }

  Future<List<Map<String, dynamic>>> ambilSemuaRekening() async {
    final db = await database;
    return db.rawQuery('''
      SELECT rekening.*,
        rekening.saldo_awal +
        COALESCE(SUM(CASE
          WHEN transaksi.jenis = 'pemasukan' THEN transaksi.nominal
          WHEN transaksi.jenis = 'pengeluaran' THEN -transaksi.nominal
          ELSE 0
        END), 0)
        + COALESCE((
          SELECT SUM(transfer.nominal)
          FROM transfer
          WHERE transfer.rekening_tujuan_id = rekening.id
        ), 0)
        - COALESCE((
          SELECT SUM(transfer.nominal)
          FROM transfer
          WHERE transfer.rekening_asal_id = rekening.id
        ), 0)
        + COALESCE((
          SELECT SUM(harga_jual) FROM penjualan
          WHERE rekening_tujuan_id = rekening.id AND status_lunas = 1
        ), 0)
        - COALESCE((
          SELECT SUM(harga_modal) FROM penjualan
          WHERE rekening_modal_id = rekening.id AND potong_rekening_modal = 1
        ), 0) AS saldo
      FROM rekening
      LEFT JOIN transaksi ON transaksi.rekening_id = rekening.id
      GROUP BY rekening.id
      ORDER BY rekening.id ASC
    ''');
  }

  Future<List<Map<String, dynamic>>> ambilSemuaTransfer() async {
    final db = await database;
    return db.rawQuery('''
      SELECT transfer.*,
        asal.nama AS rekening_asal,
        tujuan.nama AS rekening_tujuan
      FROM transfer
      JOIN rekening AS asal ON asal.id = transfer.rekening_asal_id
      JOIN rekening AS tujuan ON tujuan.id = transfer.rekening_tujuan_id
      ORDER BY transfer.id DESC
    ''');
  }

  Future<int> tambahRekening(String nama, {int saldoAwal = 0}) async {
    final namaBersih = nama.trim();
    if (namaBersih.isEmpty || saldoAwal < 0) {
      throw ArgumentError('Nama rekening atau saldo awal tidak valid.');
    }
    final db = await database;
    return db.insert('rekening', {
      'nama': namaBersih,
      'saldo_awal': saldoAwal,
      'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<int> ubahNamaRekening(int rekeningId, String nama) async {
    final namaBersih = nama.trim();
    if (namaBersih.isEmpty) {
      throw ArgumentError('Nama rekening tidak boleh kosong.');
    }
    final db = await database;
    final jumlahDiubah = await db.update(
      'rekening',
      {'nama': namaBersih},
      where: 'id = ?',
      whereArgs: [rekeningId],
    );
    if (jumlahDiubah == 0) {
      throw StateError('Rekening tidak ditemukan.');
    }
    return jumlahDiubah;
  }

  Future<int> hapusRekening(int rekeningId) async {
    final db = await database;
    return db.transaction((txn) async {
      final rekening = await txn.query(
        'rekening',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [rekeningId],
      );
      if (rekening.isEmpty) {
        throw StateError('Rekening tidak ditemukan.');
      }

      final jumlahRekening = Sqflite.firstIntValue(
        await txn.rawQuery('SELECT COUNT(*) FROM rekening'),
      );
      if (jumlahRekening == 1) {
        throw StateError('Rekening terakhir tidak dapat dihapus.');
      }

      final transaksi = await txn.query(
        'transaksi',
        columns: ['id'],
        where: 'rekening_id = ?',
        whereArgs: [rekeningId],
        limit: 1,
      );
      final transfer = await txn.rawQuery(
        'SELECT id FROM transfer WHERE rekening_asal_id = ? '
        'OR rekening_tujuan_id = ? LIMIT 1',
        [rekeningId, rekeningId],
      );
      final penjualan = await txn.rawQuery(
        'SELECT id FROM penjualan WHERE rekening_modal_id = ? '
        'OR rekening_tujuan_id = ? LIMIT 1',
        [rekeningId, rekeningId],
      );
      if (transaksi.isNotEmpty || transfer.isNotEmpty || penjualan.isNotEmpty) {
        throw StateError(
          'Rekening masih digunakan oleh transaksi atau pemindahan saldo.',
        );
      }

      return txn.delete('rekening', where: 'id = ?', whereArgs: [rekeningId]);
    });
  }

  Future<int> ubahSaldoAwalRekening(int rekeningId, int saldoAwal) async {
    if (saldoAwal < 0) {
      throw ArgumentError('Saldo awal tidak boleh negatif.');
    }
    final db = await database;
    final jumlahDiubah = await db.update(
      'rekening',
      {'saldo_awal': saldoAwal},
      where: 'id = ?',
      whereArgs: [rekeningId],
    );
    if (jumlahDiubah == 0) {
      throw StateError('Rekening tidak ditemukan.');
    }
    return jumlahDiubah;
  }

  Future<int> pindahkanSaldo({
    required int rekeningAsalId,
    required int rekeningTujuanId,
    required int nominal,
    required String tanggal,
    required String keterangan,
  }) async {
    if (nominal <= 0 ||
        rekeningAsalId == rekeningTujuanId ||
        keterangan.trim().isEmpty) {
      throw ArgumentError('Data pemindahan saldo tidak valid.');
    }

    final db = await database;
    return db.transaction((txn) async {
      final rekening = await txn.query(
        'rekening',
        columns: ['id'],
        where: 'id IN (?, ?)',
        whereArgs: [rekeningAsalId, rekeningTujuanId],
      );
      if (rekening.length != 2) {
        throw StateError('Rekening asal atau tujuan tidak ditemukan.');
      }

      final saldo = await txn.rawQuery(
        '''
        SELECT rekening.saldo_awal
          + COALESCE((
            SELECT SUM(CASE
              WHEN jenis = 'pemasukan' THEN nominal
              WHEN jenis = 'pengeluaran' THEN -nominal
              ELSE 0
            END)
            FROM transaksi WHERE rekening_id = rekening.id
          ), 0)
          + COALESCE((
            SELECT SUM(nominal) FROM transfer
            WHERE rekening_tujuan_id = rekening.id
          ), 0)
          - COALESCE((
            SELECT SUM(nominal) FROM transfer
            WHERE rekening_asal_id = rekening.id
          ), 0)
          + COALESCE((
            SELECT SUM(harga_jual) FROM penjualan
            WHERE rekening_tujuan_id = rekening.id AND status_lunas = 1
          ), 0)
          - COALESCE((
            SELECT SUM(harga_modal) FROM penjualan
            WHERE rekening_modal_id = rekening.id AND potong_rekening_modal = 1
          ), 0) AS saldo
        FROM rekening WHERE rekening.id = ?
      ''',
        [rekeningAsalId],
      );
      if ((saldo.first['saldo'] as int) < nominal) {
        throw StateError('Saldo rekening asal tidak mencukupi.');
      }

      return txn.insert('transfer', {
        'rekening_asal_id': rekeningAsalId,
        'rekening_tujuan_id': rekeningTujuanId,
        'nominal': nominal,
        'tanggal': tanggal,
        'keterangan': keterangan.trim(),
      });
    });
  }

  Future<int> ubahTransaksi(int id, Map<String, dynamic> data) async {
    final db = await database;
    return db.transaction((txn) async {
      final transaksi = await txn.query(
        'transaksi',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (transaksi.isEmpty) {
        throw StateError('Catatan transaksi tidak ditemukan.');
      }
      await _pastikanBukanPiutangPenjualan(txn, id);
      final pembayaran = await txn.rawQuery(
        'SELECT COALESCE(SUM(nominal), 0) AS total '
        'FROM angsuran WHERE transaksi_id = ?',
        [id],
      );
      final totalTerbayar = pembayaran.first['total'] as int;
      final dataLama = transaksi.first;
      if (dataLama['is_arus_kas_hutang'] == 1) {
        throw StateError('Ubah arus kas melalui tagihan atau pembayarannya.');
      }
      final jenisLama = dataLama['jenis'];
      final hutangPiutangLama = jenisLama == 'hutang' || jenisLama == 'piutang';
      if (!transaksiDapatDiubah({
        ...dataLama,
        'total_terbayar': totalTerbayar,
      })) {
        throw StateError(
          hutangPiutangLama
              ? 'Hutang/piutang yang sudah dibayar tidak dapat diubah.'
              : 'Batas waktu mengubah transaksi sudah lewat.',
        );
      }

      final judul = data['judul'];
      final nominal = data['nominal'];
      final jenis = data['jenis'];
      final namaOrang = data['nama_orang'];
      final nomorHp = data['nomor_hp'];
      final kategori = data['kategori'];
      final kategoriIkon = data['kategori_ikon'];
      final simpanKategori = data['simpan_kategori_baru'] ?? false;
      final tanggal = data['tanggal'];
      final rekeningId = data['rekening_id'];
      if (judul is! String ||
          judul.trim().isEmpty ||
          nominal is! int ||
          nominal <= 0 ||
          jenis is! String ||
          !['pemasukan', 'pengeluaran', 'hutang', 'piutang'].contains(jenis) ||
          (kategori != null && kategori is! String) ||
          (kategoriIkon != null && kategoriIkon is! String) ||
          simpanKategori is! bool ||
          (namaOrang != null && namaOrang is! String) ||
          (nomorHp != null && nomorHp is! String) ||
          ((jenis == 'pemasukan' || jenis == 'pengeluaran') &&
              rekeningId is! int) ||
          tanggal is! String) {
        throw ArgumentError('Data transaksi tidak valid.');
      }

      final jenisHutangPiutang = jenis == 'hutang' || jenis == 'piutang';
      final pengaruhiSaldo = jenisHutangPiutang
          ? (data['pengaruhi_saldo'] ??
                (hutangPiutangLama ? dataLama['pengaruhi_saldo'] : 0))
          : 0;
      final rekeningTagihan = pengaruhiSaldo == 1
          ? (rekeningId ?? dataLama['rekening_id'])
          : null;
      if (jenisHutangPiutang) {
        await _validasiPengaruhSaldo(txn, pengaruhiSaldo, rekeningTagihan);
      }
      if (hutangPiutangLama &&
          (jenis != jenisLama ||
              kunciNamaTagihan(namaOrang?.toString() ?? '') !=
                  kunciNamaTagihan(dataLama['nama_orang']?.toString() ?? ''))) {
        await _pastikanKelompokTidakKehilanganPembayaran(txn, id, dataLama);
      }
      final jadwalTotalRows = await txn.rawQuery(
        'SELECT COALESCE(SUM(nominal), 0) AS total '
        'FROM jadwal_angsuran WHERE transaksi_id = ?',
        [id],
      );
      final jadwalTotal = jadwalTotalRows.first['total'] as int;
      final uangMuka = jenisHutangPiutang
          ? dataLama['uang_muka'] as int? ?? 0
          : 0;
      final totalRencana = jadwalTotal + uangMuka;
      final bungaCicilan = jenisHutangPiutang && totalRencana > nominal
          ? totalRencana - nominal
          : 0;
      if (hutangPiutangLama &&
          !jenisHutangPiutang &&
          !transaksiMasihDalamBatasEdit(dataLama['dibuat_pada'])) {
        throw StateError(
          'Hutang/piutang lebih dari 24 jam tidak dapat diubah menjadi transaksi kas.',
        );
      }
      if (totalTerbayar > 0 && jenis != jenisLama) {
        throw StateError(
          'Jenis transaksi tidak dapat diubah karena sudah ada cicilan.',
        );
      }
      if (kunciNamaTagihan(namaOrang?.toString() ?? '') !=
          kunciNamaTagihan(dataLama['nama_orang']?.toString() ?? '')) {
        final pembayaranBersama = await txn.rawQuery(
          '''
          SELECT 1 FROM angsuran a
          JOIN angsuran b ON b.arus_pembayaran_id = a.arus_pembayaran_id
            AND b.id != a.id
          WHERE a.transaksi_id = ? AND a.arus_pembayaran_id IS NOT NULL
          LIMIT 1
        ''',
          [id],
        );
        if (pembayaranBersama.isNotEmpty) {
          throw StateError(
            'Nama transaksi tidak dapat diubah karena memiliki pembayaran bersama.',
          );
        }
      }
      if (jenisHutangPiutang && nominal + bungaCicilan < totalTerbayar) {
        throw StateError(
          'Nominal tidak boleh kurang dari total cicilan yang sudah dibayar.',
        );
      }

      if (!jenisHutangPiutang && hutangPiutangLama) {
        await txn.delete(
          'jadwal_angsuran',
          where: 'transaksi_id = ?',
          whereArgs: [id],
        );
      }
      var siklusTagihan = dataLama['siklus_tagihan'] as int? ?? 0;
      if (jenisHutangPiutang &&
          (!hutangPiutangLama ||
              jenis != jenisLama ||
              kunciNamaTagihan(namaOrang?.toString() ?? '') !=
                  kunciNamaTagihan(dataLama['nama_orang']?.toString() ?? ''))) {
        final items = await _tagihanUntukSiklus(
          txn,
          namaOrang?.toString() ?? '',
          jenis,
        );
        siklusTagihan = await _pilihSiklusTagihan(
          txn,
          namaOrang?.toString() ?? '',
          jenis,
          items,
        );
      }
      if (!jenisHutangPiutang && hutangPiutangLama) {
        await txn.delete(
          'transaksi',
          where: 'sumber_hutang_id = ?',
          whereArgs: [id],
        );
      }
      final changed = await txn.update(
        'transaksi',
        {
          'judul': judul.trim(),
          'nominal': nominal,
          'jenis': jenis,
          'kategori': kategori is String && kategori.trim().isNotEmpty
              ? kategori.trim()
              : null,
          'kategori_ikon':
              kategoriIkon is String && kategoriIkon.trim().isNotEmpty
              ? kategoriIkon.trim()
              : null,
          'nama_orang': namaOrang is String && namaOrang.trim().isNotEmpty
              ? namaOrang.trim()
              : null,
          'nomor_hp': nomorHp is String && nomorHp.trim().isNotEmpty
              ? nomorHp.trim()
              : null,
          'uang_muka': uangMuka,
          'bunga_cicilan': bungaCicilan,
          'rekening_id': jenisHutangPiutang ? rekeningTagihan : rekeningId,
          'pengaruhi_saldo': pengaruhiSaldo,
          'tanggal': tanggal,
          'siklus_tagihan': jenisHutangPiutang ? siklusTagihan : 0,
          'lunas': jenisHutangPiutang && nominal + bungaCicilan == totalTerbayar
              ? 1
              : 0,
          'ditandai_lunas': jenisHutangPiutang
              ? transaksi.first['ditandai_lunas'] as int? ?? 0
              : 0,
          'ditandai_lunas_pada': jenisHutangPiutang
              ? transaksi.first['ditandai_lunas_pada']
              : null,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      if (simpanKategori && !jenisHutangPiutang && kategori is String) {
        await _simpanKategoriBuatan(
          txn,
          kategori,
          kategoriIkon is String ? kategoriIkon : 'category',
        );
      }
      if (jenisHutangPiutang) {
        await _sinkronkanArusKasTagihan(
          txn,
          kolomSumber: 'sumber_hutang_id',
          sumberId: id,
          pengaruhiSaldo: pengaruhiSaldo as int,
          rekeningId: rekeningTagihan as int?,
          jenisTagihan: jenis,
          pembayaran: false,
          nominal: nominal,
          tanggal: tanggal,
          judul: judul.trim(),
          dibuatPada:
              dataLama['dibuat_pada'] as String? ??
              DateTime.now().toUtc().toIso8601String(),
        );
      }
      return changed;
    });
  }

  // Ambil semua data
  Future<List<Map<String, dynamic>>> ambilSemuaTransaksi({
    bool hanyaRutin = false,
  }) async {
    final db = await database;
    final hasil = await db.rawQuery(
      '''
      SELECT transaksi.*,
        COALESCE(SUM(angsuran.nominal), 0) AS total_terbayar
      FROM transaksi
      LEFT JOIN angsuran ON angsuran.transaksi_id = transaksi.id
      WHERE (? = 0 OR transaksi.is_arus_kas_hutang = 0)
      GROUP BY transaksi.id
      ORDER BY transaksi.id DESC
    ''',
      [hanyaRutin ? 1 : 0],
    );
    // Urut berdasarkan tanggal transaksi, bukan waktu pencatatan.
    DateTime? hari(Map<String, dynamic> item) {
      final tanggal = parseTanggalTransaksi(item['tanggal']);
      return tanggal == null
          ? null
          : DateTime(tanggal.year, tanggal.month, tanggal.day);
    }

    return [...hasil]..sort((a, b) {
      final hariA = hari(a);
      final hariB = hari(b);
      if (hariA != null && hariB != null) {
        final urutan = hariB.compareTo(hariA);
        if (urutan != 0) return urutan;
      } else if (hariA != null) {
        return -1;
      } else if (hariB != null) {
        return 1;
      }
      return (b['id'] as int).compareTo(a['id'] as int);
    });
  }

  Future<List<Map<String, dynamic>>> ambilTransaksiDashboard() async {
    return ambilSemuaTransaksi(hanyaRutin: true);
  }

  Future<List<Map<String, dynamic>>> ambilAngsuran(int transaksiId) async {
    final db = await database;
    return await db.query(
      'angsuran',
      where: 'transaksi_id = ?',
      whereArgs: [transaksiId],
      orderBy: 'tanggal DESC, id DESC',
    );
  }

  Future<List<Map<String, dynamic>>> ambilSemuaAngsuran() async {
    final db = await database;
    return await db.query('angsuran');
  }

  Future<List<Map<String, dynamic>>> ambilSemuaPembayaranKelompok() async {
    final db = await database;
    return db.query('pembayaran_kelompok');
  }

  Future<void> hapusPembayaranKelompok(int id) async {
    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'pembayaran_kelompok',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (rows.isEmpty) throw StateError('Pembayaran tidak ditemukan.');
      if (!transaksiMasihDalamBatasEdit(rows.single['dibuat_pada'])) {
        throw StateError(
          'Pembayaran hanya dapat dihapus dalam 24 jam sejak dicatat.',
        );
      }
      await txn.delete('pembayaran_kelompok', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<List<Map<String, dynamic>>> ambilSemuaJadwalAngsuran() async {
    final db = await database;
    return db.query('jadwal_angsuran', orderBy: 'transaksi_id ASC, nomor ASC');
  }

  Future<String> buatDataCadangan() async {
    final db = await database;
    return db.transaction((txn) async {
      final transaksi = await txn.query('transaksi', orderBy: 'id ASC');
      final angsuran = await txn.query('angsuran', orderBy: 'id ASC');
      final pembayaranKelompok = await txn.query(
        'pembayaran_kelompok',
        orderBy: 'id ASC',
      );
      final jadwalAngsuran = await txn.query(
        'jadwal_angsuran',
        orderBy: 'id ASC',
      );
      final rekening = await txn.query('rekening', orderBy: 'id ASC');
      final transfer = await txn.query('transfer', orderBy: 'id ASC');
      final kategoriBuatan = await txn.query(
        'kategori_buatan',
        orderBy: 'kunci',
      );
      final penjualan = await txn.query('penjualan', orderBy: 'id ASC');
      final produkJualan = await txn.query('produk_jualan', orderBy: 'id ASC');
      return jsonEncode({
        'format': 'pencatat-keuangan',
        'versi': 8,
        'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
        'transaksi': transaksi,
        'angsuran': angsuran,
        'pembayaran_kelompok': pembayaranKelompok,
        'jadwal_angsuran': jadwalAngsuran,
        'rekening': rekening,
        'transfer': transfer,
        'kategori_buatan': kategoriBuatan,
        'penjualan': penjualan,
        'produk_jualan': produkJualan,
      });
    });
  }

  Future<bool> databaseKosongUntukPemulihan() async {
    final db = await database;
    return db.transaction(_kosongUntukPemulihan);
  }

  Future<bool> _kosongUntukPemulihan(DatabaseExecutor db) async {
    for (final tabel in [
      'transaksi',
      'angsuran',
      'pembayaran_kelompok',
      'jadwal_angsuran',
      'transfer',
      'kategori_buatan',
      'penjualan',
      'produk_jualan',
    ]) {
      if ((Sqflite.firstIntValue(
                await db.rawQuery('SELECT COUNT(*) FROM $tabel'),
              ) ??
              0) !=
          0) {
        return false;
      }
    }
    final rekening = await db.query('rekening');
    return rekening.length == 1 &&
        rekening.single['id'] == 1 &&
        rekening.single['nama'] == 'Kas' &&
        rekening.single['saldo_awal'] == 0;
  }

  Future<void> pulihkanDataCadangan(
    String isi, {
    bool hanyaJikaKosong = false,
  }) async {
    final data = await _validasiDataCadangan(isi);
    final db = await database;
    await db.transaction((txn) async {
      if (hanyaJikaKosong && !await _kosongUntukPemulihan(txn)) {
        throw StateError('Data lokal tidak lagi kosong; pemulihan dibatalkan.');
      }
      await txn.delete('penjualan');
      await txn.delete('produk_jualan');
      await txn.delete('jadwal_angsuran');
      await txn.delete('angsuran');
      await txn.delete('pembayaran_kelompok');
      await txn.delete('transfer');
      await txn.delete('transaksi');
      await txn.delete('rekening');
      await txn.delete('kategori_buatan');
      final rekening = data.rekening.isEmpty
          ? [
              {
                'id': 1,
                'nama': 'Kas',
                'dibuat_pada': DateTime.now().toUtc().toIso8601String(),
              },
            ]
          : data.rekening;
      for (final item in rekening) {
        await txn.insert('rekening', item);
      }
      final rekeningDefaultId = rekening.first['id'] as int;
      Future<void> pulihkanTransaksi(Map<String, dynamic> transaksi) async {
        final transaksiDenganWaktu = {
          ...transaksi,
          if (transaksi['rekening_id'] == null &&
              (transaksi['jenis'] == 'pemasukan' ||
                  transaksi['jenis'] == 'pengeluaran'))
            'rekening_id': rekeningDefaultId,
          'dibuat_pada':
              transaksi['dibuat_pada'] ??
              DateTime.now().toUtc().toIso8601String(),
        };
        await txn.insert('transaksi', transaksiDenganWaktu);
      }

      for (final transaksi in data.transaksi.where(
        (item) => item['is_arus_kas_hutang'] != 1,
      )) {
        await pulihkanTransaksi(transaksi);
      }
      for (final angsuran in data.angsuran) {
        await txn.insert('angsuran', angsuran);
      }
      for (final pembayaran in data.pembayaranKelompok) {
        await txn.insert('pembayaran_kelompok', pembayaran);
      }
      for (final transaksi in data.transaksi.where(
        (item) => item['is_arus_kas_hutang'] == 1,
      )) {
        await pulihkanTransaksi(transaksi);
      }
      await _perbaruiKategoriArusKasTagihan(txn);
      for (final jadwal in data.jadwalAngsuran) {
        await txn.insert('jadwal_angsuran', jadwal);
      }
      if (data.transaksi.any(
        (item) =>
            (item['jenis'] == 'hutang' || item['jenis'] == 'piutang') &&
            !item.containsKey('siklus_tagihan'),
      )) {
        await _pisahkanSiklusLama(txn);
      }
      for (final item in data.transfer) {
        await txn.insert('transfer', item);
      }
      for (final item in data.produkJualan) {
        await txn.insert('produk_jualan', item);
      }
      for (final item in data.penjualan) {
        await txn.insert('penjualan', item);
      }
      if (data.kategoriBuatan == null) {
        await _imporKategoriDariTransaksi(txn);
      } else {
        for (final item in data.kategoriBuatan!) {
          await txn.insert('kategori_buatan', item);
        }
      }
    });
  }

  Future<
    ({
      List<Map<String, dynamic>> transaksi,
      List<Map<String, dynamic>> angsuran,
      List<Map<String, dynamic>> pembayaranKelompok,
      List<Map<String, dynamic>> jadwalAngsuran,
      List<Map<String, dynamic>> rekening,
      List<Map<String, dynamic>> transfer,
      List<Map<String, dynamic>>? kategoriBuatan,
      List<Map<String, dynamic>> penjualan,
      List<Map<String, dynamic>> produkJualan,
    })
  >
  _validasiDataCadangan(String isi) async {
    final decoded = jsonDecode(isi);
    if (decoded is! Map<String, dynamic> ||
        decoded['format'] != 'pencatat-keuangan' ||
        decoded['versi'] is! int ||
        ![1, 2, 3, 4, 5, 6, 7, 8].contains(decoded['versi'])) {
      throw const FormatException('Format cadangan tidak didukung.');
    }

    List<Map<String, dynamic>> bacaDaftar(String kunci) {
      final nilai = decoded[kunci];
      if (nilai is! List) {
        throw FormatException('Data $kunci pada cadangan tidak valid.');
      }
      return nilai.map((baris) {
        if (baris is! Map<String, dynamic>) {
          throw FormatException('Baris $kunci pada cadangan tidak valid.');
        }
        return baris;
      }).toList();
    }

    final transaksi = bacaDaftar('transaksi');
    final angsuran = bacaDaftar('angsuran');
    final pembayaranKelompok = decoded['versi'] == 1
        ? <Map<String, dynamic>>[]
        : bacaDaftar('pembayaran_kelompok');
    final jadwalAngsuran = decoded['jadwal_angsuran'] == null
        ? <Map<String, dynamic>>[]
        : bacaDaftar('jadwal_angsuran');
    final rekening = decoded['rekening'] == null
        ? <Map<String, dynamic>>[]
        : bacaDaftar('rekening');
    final transfer = decoded['transfer'] == null
        ? <Map<String, dynamic>>[]
        : bacaDaftar('transfer');
    final kategoriBuatan = decoded['versi'] >= 5
        ? bacaDaftar('kategori_buatan')
        : null;
    final penjualan = decoded['versi'] >= 6
        ? bacaDaftar('penjualan')
        : <Map<String, dynamic>>[];
    final produkJualan = decoded['versi'] >= 6
        ? bacaDaftar('produk_jualan')
        : <Map<String, dynamic>>[];
    if (decoded['versi'] < 7) {
      for (final item in produkJualan) {
        item['is_produk_fisik'] = 0;
        item['stok'] = 0;
      }
      for (final item in penjualan) {
        item['qty'] = 1;
        item['potong_rekening_modal'] = 1;
        item['produk_fisik_id'] = null;
      }
    }
    if (decoded['versi'] < 8) {
      for (final item in penjualan) {
        item['sn'] = null;
      }
    }
    final kunciKategoriTersimpan = <String>{};
    for (final item in kategoriBuatan ?? <Map<String, dynamic>>[]) {
      final nama = item['nama'];
      final kunci = item['kunci'];
      final ikon = item['ikon'];
      if (nama is! String ||
          nama.isEmpty ||
          nama != nama.trim() ||
          kategoriTermasukBawaan(nama) ||
          kunci is! String ||
          kunci != kunciKategori(nama) ||
          !kunciKategoriTersimpan.add(kunci) ||
          ikon is! String ||
          ikon.isEmpty ||
          ikon != ikon.trim()) {
        throw const FormatException('Data kategori pada cadangan tidak valid.');
      }
    }
    final idTransaksi = <int>{};
    final idAngsuran = <int>{};
    final idJadwalAngsuran = <int>{};
    final idRekening = <int>{};

    final tagihan = transaksi.where(
      (item) => item['jenis'] == 'hutang' || item['jenis'] == 'piutang',
    );
    if (tagihan.any((item) => item.containsKey('siklus_tagihan')) &&
        tagihan.any((item) => !item.containsKey('siklus_tagihan'))) {
      throw const FormatException(
        'Siklus tagihan pada cadangan tidak lengkap.',
      );
    }
    if (pembayaranKelompok.isNotEmpty &&
        tagihan.any((item) => !item.containsKey('siklus_tagihan'))) {
      throw const FormatException(
        'Siklus tagihan pada cadangan tidak lengkap.',
      );
    }

    for (final item in rekening) {
      if (item['id'] is! int ||
          item['nama'] is! String ||
          item['dibuat_pada'] is! String ||
          (item['saldo_awal'] != null &&
              (item['saldo_awal'] is! int || item['saldo_awal'] < 0)) ||
          !idRekening.add(item['id'] as int)) {
        throw const FormatException('Data rekening pada cadangan tidak valid.');
      }
    }

    for (final item in transaksi) {
      if (item['id'] is! int ||
          item['nominal'] is! int ||
          item['jenis'] is! String ||
          item['tanggal'] is! String ||
          (item['kategori'] != null && item['kategori'] is! String) ||
          (item['kategori_ikon'] != null && item['kategori_ikon'] is! String) ||
          (item['nama_orang'] != null && item['nama_orang'] is! String) ||
          (item['nomor_hp'] != null && item['nomor_hp'] is! String) ||
          (item.containsKey('siklus_tagihan') &&
              (item['siklus_tagihan'] is! int || item['siklus_tagihan'] < 0)) ||
          (item['dibuat_pada'] != null && item['dibuat_pada'] is! String) ||
          (item['uang_muka'] != null &&
              (item['uang_muka'] is! int ||
                  item['uang_muka'] < 0 ||
                  item['uang_muka'] > item['nominal'])) ||
          (item['bunga_cicilan'] != null &&
              (item['bunga_cicilan'] is! int || item['bunga_cicilan'] < 0)) ||
          (item['rekening_id'] != null && item['rekening_id'] is! int) ||
          (item.containsKey('pengaruhi_saldo') &&
              ![0, 1].contains(item['pengaruhi_saldo'])) ||
          (item.containsKey('is_arus_kas_hutang') &&
              ![0, 1].contains(item['is_arus_kas_hutang'])) ||
          (rekening.isNotEmpty &&
              item['rekening_id'] is int &&
              !idRekening.contains(item['rekening_id'])) ||
          !idTransaksi.add(item['id'] as int)) {
        throw const FormatException(
          'Data transaksi pada cadangan tidak valid.',
        );
      }
    }
    for (final item in angsuran) {
      if (item['bukti_pembayaran'] != null) {
        if (item['bukti_pembayaran'] is! String) {
          throw const FormatException('Bukti pembayaran tidak valid.');
        }
        await validasiBuktiPembayaran(item['bukti_pembayaran'] as String);
      }
      if (item['id'] is! int ||
          item['transaksi_id'] is! int ||
          item['nominal'] is! int ||
          item['tanggal'] is! String ||
          (item['dibuat_pada'] != null &&
              (item['dibuat_pada'] is! String ||
                  DateTime.tryParse(item['dibuat_pada'] as String) == null)) ||
          (item['arus_pembayaran_id'] != null &&
              (item['arus_pembayaran_id'] is! int ||
                  item['arus_pembayaran_id'] <= 0)) ||
          (item.containsKey('pengaruhi_saldo') &&
              ![0, 1].contains(item['pengaruhi_saldo'])) ||
          (item.containsKey('pelunasan_checkbox') &&
              ![0, 1].contains(item['pelunasan_checkbox'])) ||
          (item['rekening_id'] != null &&
              (item['rekening_id'] is! int ||
                  !idRekening.contains(item['rekening_id']))) ||
          !idAngsuran.add(item['id'] as int) ||
          !idTransaksi.contains(item['transaksi_id'])) {
        throw const FormatException('Data cicilan pada cadangan tidak valid.');
      }
    }
    final idPembayaranKelompok = <int>{};
    for (final item in pembayaranKelompok) {
      if (item['bukti_pembayaran'] != null) {
        if (item['bukti_pembayaran'] is! String) {
          throw const FormatException('Bukti pembayaran tidak valid.');
        }
        await validasiBuktiPembayaran(item['bukti_pembayaran'] as String);
      }
      if (item['id'] is! int ||
          !idPembayaranKelompok.add(item['id'] as int) ||
          item['nama_kunci'] is! String ||
          (item['nama_kunci'] as String).isEmpty ||
          kunciNamaTagihan(item['nama_kunci'] as String) !=
              item['nama_kunci'] ||
          !['hutang', 'piutang'].contains(item['jenis']) ||
          item['siklus_tagihan'] is! int ||
          (item['siklus_tagihan'] as int) < 0 ||
          item['nominal'] is! int ||
          (item['nominal'] as int) <= 0 ||
          (item.containsKey('keterangan') && item['keterangan'] is! String) ||
          item['tanggal'] is! String ||
          DateTime.tryParse(item['tanggal'] as String) == null ||
          item['dibuat_pada'] is! String ||
          DateTime.tryParse(item['dibuat_pada'] as String) == null ||
          (item.containsKey('pengaruhi_saldo') &&
              ![0, 1].contains(item['pengaruhi_saldo'])) ||
          (item['rekening_id'] != null &&
              (item['rekening_id'] is! int ||
                  !idRekening.contains(item['rekening_id']))) ||
          !transaksi.any(
            (row) =>
                kunciNamaTagihan(row['nama_orang']?.toString() ?? '') ==
                    item['nama_kunci'] &&
                row['jenis'] == item['jenis'] &&
                (row['siklus_tagihan'] ?? 0) == item['siklus_tagihan'],
          )) {
        throw const FormatException(
          'Data pembayaran kelompok pada cadangan tidak valid.',
        );
      }
    }
    for (final item in jadwalAngsuran) {
      if (item['id'] is! int ||
          item['transaksi_id'] is! int ||
          item['nomor'] is! int ||
          item['nomor'] <= 0 ||
          item['nominal'] is! int ||
          item['nominal'] <= 0 ||
          item['tanggal_jatuh_tempo'] is! String ||
          (item['angsuran_id'] != null && item['angsuran_id'] is! int) ||
          !idJadwalAngsuran.add(item['id'] as int) ||
          !idTransaksi.contains(item['transaksi_id']) ||
          (item['angsuran_id'] != null &&
              !idAngsuran.contains(item['angsuran_id']))) {
        throw const FormatException(
          'Data jadwal cicilan pada cadangan tidak valid.',
        );
      }
    }
    final idTransfer = <int>{};
    for (final item in transfer) {
      if (item['id'] is! int ||
          item['rekening_asal_id'] is! int ||
          item['rekening_tujuan_id'] is! int ||
          item['nominal'] is! int ||
          item['nominal'] <= 0 ||
          item['tanggal'] is! String ||
          item['keterangan'] is! String ||
          item['rekening_asal_id'] == item['rekening_tujuan_id'] ||
          !idTransfer.add(item['id'] as int) ||
          !idRekening.contains(item['rekening_asal_id']) ||
          !idRekening.contains(item['rekening_tujuan_id'])) {
        throw const FormatException('Data transfer pada cadangan tidak valid.');
      }
    }
    final idProduk = <int>{};
    final kunciProduk = <String>{};
    for (final item in produkJualan) {
      final nama = item['nama'];
      if (item['id'] is! int ||
          (item['id'] as int) <= 0 ||
          !idProduk.add(item['id'] as int) ||
          nama is! String ||
          nama.isEmpty ||
          nama != nama.trim() ||
          item['nama_kunci'] != kunciNamaTagihan(nama) ||
          !kunciProduk.add(item['nama_kunci'] as String) ||
          item['harga_modal_default'] is! int ||
          item['harga_modal_default'] < 0 ||
          item['harga_jual_default'] is! int ||
          item['harga_jual_default'] <= 0 ||
          item['is_produk_fisik'] is! int ||
          ![0, 1].contains(item['is_produk_fisik']) ||
          item['stok'] is! int ||
          (item['stok'] as int) < 0 ||
          (item['is_produk_fisik'] == 0 && item['stok'] != 0) ||
          item['dibuat_pada'] is! String ||
          DateTime.tryParse(item['dibuat_pada'] as String) == null) {
        throw const FormatException('Data produk pada cadangan tidak valid.');
      }
    }
    final idPenjualan = <int>{};
    final produkById = {for (final item in produkJualan) item['id']: item};
    final piutangDipakai = <int>{};
    final transaksiById = {for (final item in transaksi) item['id']: item};
    for (final item in penjualan) {
      final produk = item['produk'];
      final tanggal = item['tanggal'];
      final waktu = item['dibuat_pada'];
      final piutangId = item['piutang_transaksi_id'];
      final piutang = transaksiById[piutangId];
      final lunas = item['status_lunas'];
      if (item['id'] is! int ||
          (item['id'] as int) <= 0 ||
          !idPenjualan.add(item['id'] as int) ||
          produk is! String ||
          produk.isEmpty ||
          produk != produk.trim() ||
          !item.containsKey('sn') ||
          (item['sn'] != null &&
              (item['sn'] is! String ||
                  (item['sn'] as String).trim().isEmpty ||
                  item['sn'] != (item['sn'] as String).trim())) ||
          item['harga_modal'] is! int ||
          item['harga_modal'] < 0 ||
          item['harga_jual'] is! int ||
          item['harga_jual'] <= 0 ||
          item['qty'] is! int ||
          (item['qty'] as int) <= 0 ||
          item['potong_rekening_modal'] is! int ||
          ![0, 1].contains(item['potong_rekening_modal']) ||
          !item.containsKey('produk_fisik_id') ||
          (item['harga_modal'] as int) % (item['qty'] as int) != 0 ||
          (item['harga_jual'] as int) % (item['qty'] as int) != 0 ||
          (item['produk_fisik_id'] != null &&
              (item['produk_fisik_id'] is! int ||
                  produkById[item['produk_fisik_id']]?['is_produk_fisik'] !=
                      1)) ||
          item['rekening_modal_id'] is! int ||
          !idRekening.contains(item['rekening_modal_id']) ||
          tanggal is! String ||
          DateTime.tryParse(tanggal) == null ||
          DateTime.parse(tanggal).toIso8601String().substring(0, 10) !=
              tanggal ||
          waktu is! String ||
          DateTime.tryParse(waktu) == null ||
          lunas is! int ||
          ![0, 1].contains(lunas) ||
          (lunas == 1 &&
              (item['rekening_tujuan_id'] is! int ||
                  !idRekening.contains(item['rekening_tujuan_id']) ||
                  item['nama_pembeli'] != null ||
                  piutangId != null)) ||
          (lunas == 0 &&
              (item['rekening_tujuan_id'] != null ||
                  item['nama_pembeli'] is! String ||
                  (item['nama_pembeli'] as String).trim().isEmpty ||
                  piutangId is! int ||
                  !piutangDipakai.add(piutangId) ||
                  piutang == null ||
                  piutang['jenis'] != 'piutang' ||
                  piutang['nominal'] != item['harga_jual'] ||
                  piutang['pengaruhi_saldo'] != 0 ||
                  piutang['nama_orang'] is! String ||
                  (piutang['nama_orang'] as String).trim().isEmpty ||
                  piutang['siklus_tagihan'] is! int))) {
        throw const FormatException(
          'Data penjualan pada cadangan tidak valid.',
        );
      }
    }
    _validasiArusKasCadangan(
      versi: decoded['versi'] as int,
      transaksi: transaksi,
      angsuran: angsuran,
      pembayaranKelompok: pembayaranKelompok,
      idRekening: idRekening,
    );
    return (
      transaksi: transaksi,
      angsuran: angsuran,
      pembayaranKelompok: pembayaranKelompok,
      jadwalAngsuran: jadwalAngsuran,
      rekening: rekening,
      transfer: transfer,
      kategoriBuatan: kategoriBuatan,
      penjualan: penjualan,
      produkJualan: produkJualan,
    );
  }

  void _validasiArusKasCadangan({
    required int versi,
    required List<Map<String, dynamic>> transaksi,
    required List<Map<String, dynamic>> angsuran,
    required List<Map<String, dynamic>> pembayaranKelompok,
    required Set<int> idRekening,
  }) {
    final tagihan = {
      for (final item in transaksi)
        if (item['jenis'] == 'hutang' || item['jenis'] == 'piutang')
          item['id'] as int: item,
    };
    final cicilan = {for (final item in angsuran) item['id'] as int: item};
    final kelompok = {
      for (final item in pembayaranKelompok) item['id'] as int: item,
    };
    final sumberDipakai = <(String, int)>{};
    const kolomSumber = [
      'sumber_hutang_id',
      'sumber_angsuran_id',
      'sumber_pembayaran_id',
    ];
    for (final item in transaksi) {
      final sumber = kolomSumber.where((key) => item[key] != null).toList();
      if (item['is_arus_kas_hutang'] != 1) {
        if (sumber.isNotEmpty ||
            (item['pengaruhi_saldo'] == 1 &&
                (!tagihan.containsKey(item['id']) ||
                    !idRekening.contains(item['rekening_id'])))) {
          throw const FormatException('Relasi arus kas cadangan tidak valid.');
        }
        continue;
      }
      if (versi < 3 ||
          sumber.length != 1 ||
          item[sumber.single] is! int ||
          item['pengaruhi_saldo'] == 1 ||
          !sumberDipakai.add((sumber.single, item[sumber.single] as int))) {
        throw const FormatException('Relasi arus kas cadangan tidak valid.');
      }
      final key = sumber.single;
      final id = item[key] as int;
      final asal = switch (key) {
        'sumber_hutang_id' => tagihan[id],
        'sumber_angsuran_id' => cicilan[id],
        _ => kelompok[id],
      };
      final transaksiAsal = asal == null
          ? null
          : key == 'sumber_angsuran_id'
          ? tagihan[asal['transaksi_id']]
          : asal;
      final jenisTagihan = transaksiAsal == null
          ? null
          : transaksiAsal['jenis'];
      final pembayaran = key != 'sumber_hutang_id';
      final jenisKas = (jenisTagihan == 'hutang') != pembayaran
          ? 'pemasukan'
          : 'pengeluaran';
      if (asal == null ||
          !['hutang', 'piutang'].contains(jenisTagihan) ||
          asal['pengaruhi_saldo'] != 1 ||
          !idRekening.contains(asal['rekening_id']) ||
          item['rekening_id'] != asal['rekening_id'] ||
          item['nominal'] != asal['nominal'] ||
          item['tanggal'] != asal['tanggal'] ||
          item['jenis'] != jenisKas) {
        throw const FormatException('Relasi arus kas cadangan tidak valid.');
      }
    }
    for (final entry in [
      ('sumber_hutang_id', tagihan.values),
      ('sumber_angsuran_id', cicilan.values),
      ('sumber_pembayaran_id', kelompok.values),
    ]) {
      for (final item in entry.$2) {
        if (item['pengaruhi_saldo'] == 1 &&
            (!idRekening.contains(item['rekening_id']) ||
                !sumberDipakai.contains((entry.$1, item['id'])))) {
          throw const FormatException(
            'Relasi arus kas cadangan tidak lengkap.',
          );
        }
      }
    }
  }

  Future<int> _simpanAngsuranBaru(
    DatabaseExecutor txn, {
    required int transaksiId,
    required String jenis,
    required String judul,
    required int nominal,
    required String tanggal,
    required String keterangan,
    required bool gunakanNomorUrut,
    required int pengaruhiSaldo,
    required int? rekeningId,
    required String dibuatPada,
    String? buktiPembayaran,
  }) async {
    final id = await txn.insert('angsuran', {
      'transaksi_id': transaksiId,
      'nominal': nominal,
      'tanggal': tanggal,
      'keterangan': keterangan.trim(),
      'gunakan_nomor_urut': gunakanNomorUrut ? 1 : 0,
      'dibuat_pada': dibuatPada,
      'pengaruhi_saldo': pengaruhiSaldo,
      'rekening_id': rekeningId,
      'bukti_pembayaran': buktiPembayaran,
    });
    await _sinkronkanArusKasTagihan(
      txn,
      kolomSumber: 'sumber_angsuran_id',
      sumberId: id,
      pengaruhiSaldo: pengaruhiSaldo,
      rekeningId: rekeningId,
      jenisTagihan: jenis,
      pembayaran: true,
      nominal: nominal,
      tanggal: tanggal,
      judul: 'Pembayaran $jenis: $judul',
      dibuatPada: dibuatPada,
    );
    return id;
  }

  Future<int> tambahAngsuran({
    required int transaksiId,
    required int nominal,
    required String tanggal,
    String keterangan = '',
    bool gunakanNomorUrut = true,
    int pengaruhiSaldo = 0,
    int? rekeningId,
    String? buktiPembayaran,
  }) async {
    await validasiBuktiPembayaran(buktiPembayaran);
    if (nominal <= 0) {
      throw ArgumentError.value(nominal, 'nominal', 'Harus lebih dari 0.');
    }

    final db = await database;
    return db.transaction((txn) async {
      await _validasiPengaruhSaldo(txn, pengaruhiSaldo, rekeningId);
      final transaksi = await txn.query(
        'transaksi',
        where: 'id = ?',
        whereArgs: [transaksiId],
        limit: 1,
      );
      if (transaksi.isEmpty) {
        throw StateError('Catatan hutang/piutang tidak ditemukan.');
      }

      final data = transaksi.first;
      if (data['jenis'] != 'hutang' && data['jenis'] != 'piutang') {
        throw StateError('Cicilan hanya berlaku untuk hutang atau piutang.');
      }
      if (data['lunas'] == 1) {
        throw StateError('Catatan ini sudah lunas.');
      }
      if (data['ditandai_lunas'] == 1) {
        throw StateError('Catatan ini ditandai sudah dibayar.');
      }

      final pembayaran = await txn.rawQuery(
        'SELECT COALESCE(SUM(nominal), 0) AS total '
        'FROM angsuran WHERE transaksi_id = ?',
        [transaksiId],
      );
      final totalTerbayar = pembayaran.first['total'] as int;
      final totalKewajiban = totalKewajibanTagihan(data);
      final sisaTagihan = totalKewajiban - totalTerbayar;
      if (nominal > sisaTagihan) {
        throw ArgumentError('Nominal cicilan melebihi sisa tagihan.');
      }

      final dibuatPada = DateTime.now().toUtc().toIso8601String();
      final id = await _simpanAngsuranBaru(
        txn,
        transaksiId: transaksiId,
        jenis: data['jenis'] as String,
        judul: data['judul']?.toString() ?? '',
        nominal: nominal,
        tanggal: tanggal,
        keterangan: keterangan,
        gunakanNomorUrut: gunakanNomorUrut,
        pengaruhiSaldo: pengaruhiSaldo,
        rekeningId: rekeningId,
        dibuatPada: dibuatPada,
        buktiPembayaran: buktiPembayaran,
      );

      if (nominal == sisaTagihan) {
        await txn.update(
          'transaksi',
          {'lunas': 1},
          where: 'id = ?',
          whereArgs: [transaksiId],
        );
      }
      return id;
    });
  }

  Future<void> aturJadwalAngsuran({
    required int transaksiId,
    required int jadwalId,
    required bool sudahDibayar,
    int pengaruhiSaldo = 0,
    int? rekeningId,
    String? buktiPembayaran,
  }) async {
    if (!sudahDibayar && buktiPembayaran != null) {
      throw ArgumentError('Bukti hanya berlaku untuk pembayaran.');
    }
    await validasiBuktiPembayaran(buktiPembayaran);
    final db = await database;
    await db.transaction((txn) async {
      final jadwal = await txn.query(
        'jadwal_angsuran',
        where: 'id = ? AND transaksi_id = ?',
        whereArgs: [jadwalId, transaksiId],
        limit: 1,
      );
      if (jadwal.isEmpty) {
        throw StateError('Jadwal cicilan tidak ditemukan.');
      }
      final cicilan = jadwal.first;
      final angsuranId = cicilan['angsuran_id'] as int?;
      if (sudahDibayar && angsuranId != null) return;
      if (!sudahDibayar && angsuranId == null) return;

      final transaksi = await txn.query(
        'transaksi',
        columns: ['nominal', 'bunga_cicilan', 'jenis', 'ditandai_lunas'],
        where: 'id = ?',
        whereArgs: [transaksiId],
        limit: 1,
      );
      if (transaksi.isEmpty ||
          (transaksi.first['jenis'] != 'hutang' &&
              transaksi.first['jenis'] != 'piutang')) {
        throw StateError('Catatan hutang/piutang tidak ditemukan.');
      }

      if (sudahDibayar) {
        await _validasiPengaruhSaldo(txn, pengaruhiSaldo, rekeningId);
        final totalRows = await txn.rawQuery(
          'SELECT COALESCE(SUM(nominal), 0) AS total '
          'FROM angsuran WHERE transaksi_id = ?',
          [transaksiId],
        );
        final totalTerbayar = totalRows.first['total'] as int;
        final nominal = cicilan['nominal'] as int;
        final totalKewajiban = totalKewajibanTagihan(transaksi.first);
        if (transaksi.first['ditandai_lunas'] == 1 ||
            nominal > totalKewajiban - totalTerbayar) {
          throw ArgumentError('Nominal jadwal cicilan melebihi sisa tagihan.');
        }
        final tanggalHariIni = DateFormat('yyyy-MM-dd').format(DateTime.now());
        final dibuatPada = DateTime.now().toUtc().toIso8601String();
        final id = await txn.insert('angsuran', {
          'transaksi_id': transaksiId,
          'nominal': nominal,
          'tanggal': tanggalHariIni,
          'keterangan': '',
          'gunakan_nomor_urut': 1,
          'dibuat_pada': dibuatPada,
          'pengaruhi_saldo': pengaruhiSaldo,
          'rekening_id': rekeningId,
          'bukti_pembayaran': buktiPembayaran,
        });
        await _sinkronkanArusKasTagihan(
          txn,
          kolomSumber: 'sumber_angsuran_id',
          sumberId: id,
          pengaruhiSaldo: pengaruhiSaldo,
          rekeningId: rekeningId,
          jenisTagihan: transaksi.first['jenis'] as String,
          pembayaran: true,
          nominal: nominal,
          tanggal: tanggalHariIni,
          judul: 'Pembayaran ${transaksi.first['jenis']}',
          dibuatPada: dibuatPada,
        );
        await txn.update(
          'jadwal_angsuran',
          {'angsuran_id': id},
          where: 'id = ?',
          whereArgs: [jadwalId],
        );
        if (nominal == totalKewajiban - totalTerbayar) {
          await txn.update(
            'transaksi',
            {'lunas': 1},
            where: 'id = ?',
            whereArgs: [transaksiId],
          );
        }
      } else {
        await txn.delete(
          'angsuran',
          where: 'id = ? AND transaksi_id = ?',
          whereArgs: [angsuranId, transaksiId],
        );
        final totalRows = await txn.rawQuery(
          'SELECT COALESCE(SUM(nominal), 0) AS total '
          'FROM angsuran WHERE transaksi_id = ?',
          [transaksiId],
        );
        final totalTerbayar = totalRows.first['total'] as int;
        final totalKewajiban = totalKewajibanTagihan(transaksi.first);
        await txn.update(
          'transaksi',
          {'lunas': totalTerbayar >= totalKewajiban ? 1 : 0},
          where: 'id = ?',
          whereArgs: [transaksiId],
        );
      }
    });
  }

  Future<void> ubahAngsuran({
    required int transaksiId,
    required int angsuranId,
    required int nominal,
    required String tanggal,
    int? pengaruhiSaldo,
    int? rekeningId,
  }) async {
    final parsed = DateTime.tryParse(tanggal);
    if (nominal <= 0 ||
        parsed == null ||
        parsed.toIso8601String().substring(0, 10) != tanggal) {
      throw ArgumentError('Nominal atau tanggal cicilan tidak valid.');
    }
    await _ubahAtauHapusAngsuran(
      transaksiId: transaksiId,
      angsuranId: angsuranId,
      nominal: nominal,
      tanggal: tanggal,
      pengaruhiSaldo: pengaruhiSaldo,
      rekeningId: rekeningId,
    );
  }

  Future<void> hapusAngsuran({
    required int transaksiId,
    required int angsuranId,
  }) =>
      _ubahAtauHapusAngsuran(transaksiId: transaksiId, angsuranId: angsuranId);

  Future<void> hapusPembayaranNonCicilan({required int angsuranId}) async {
    final db = await database;
    await db.transaction((txn) async {
      final pilihan = await txn.query(
        'angsuran',
        where: 'id = ?',
        whereArgs: [angsuranId],
        limit: 1,
      );
      if (pilihan.isEmpty) throw StateError('Pembayaran tidak ditemukan.');
      final arusId = pilihan.first['arus_pembayaran_id'];
      final where = arusId == null
          ? 'angsuran.id = ?'
          : 'angsuran.arus_pembayaran_id = ?';
      final args = [arusId ?? angsuranId];
      final rows = await txn.rawQuery('''
        SELECT angsuran.*, transaksi.jenis, transaksi.nama_orang,
          transaksi.siklus_tagihan, transaksi.nominal AS nominal_tagihan,
          transaksi.bunga_cicilan,
          EXISTS(SELECT 1 FROM jadwal_angsuran
            WHERE jadwal_angsuran.transaksi_id = transaksi.id) AS sistem_cicilan
        FROM angsuran
        JOIN transaksi ON transaksi.id = angsuran.transaksi_id
        WHERE $where
      ''', args);
      if (rows.isEmpty) throw StateError('Pembayaran tidak ditemukan.');
      final first = rows.first;
      final nama = kunciNamaTagihan(first['nama_orang']?.toString() ?? '');
      for (final item in rows) {
        if ((item['jenis'] != 'hutang' && item['jenis'] != 'piutang') ||
            item['sistem_cicilan'] != 0 ||
            item['jenis'] != first['jenis'] ||
            item['siklus_tagihan'] != first['siklus_tagihan'] ||
            kunciNamaTagihan(item['nama_orang']?.toString() ?? '') != nama) {
          throw StateError(
            'Data pembayaran tidak konsisten dan tidak dapat dihapus.',
          );
        }
        if (!transaksiMasihDalamBatasEdit(item['dibuat_pada'])) {
          throw StateError(
            'Pembayaran hanya dapat dihapus dalam 24 jam sejak dicatat.',
          );
        }
      }
      await txn.delete(
        'angsuran',
        where: arusId == null ? 'id = ?' : 'arus_pembayaran_id = ?',
        whereArgs: args,
      );
      for (final id
          in rows.map((item) => item['transaksi_id'] as int).toSet()) {
        final tagihan = rows.firstWhere((item) => item['transaksi_id'] == id);
        final totals = await txn.rawQuery(
          'SELECT COALESCE(SUM(nominal), 0) AS total FROM angsuran WHERE transaksi_id = ?',
          [id],
        );
        final total = totals.first['total'] as int;
        final kewajiban =
            (tagihan['nominal_tagihan'] as int) +
            (tagihan['bunga_cicilan'] as int? ?? 0);
        await txn.update(
          'transaksi',
          {'lunas': total >= kewajiban ? 1 : 0},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    });
  }

  Future<void> _ubahAtauHapusAngsuran({
    required int transaksiId,
    required int angsuranId,
    int? nominal,
    String? tanggal,
    int? pengaruhiSaldo,
    int? rekeningId,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      final transaksi = await txn.query(
        'transaksi',
        columns: ['jenis', 'nominal', 'bunga_cicilan'],
        where: 'id = ?',
        whereArgs: [transaksiId],
        limit: 1,
      );
      if (transaksi.isEmpty ||
          (transaksi.first['jenis'] != 'hutang' &&
              transaksi.first['jenis'] != 'piutang')) {
        throw StateError('Catatan hutang/piutang tidak ditemukan.');
      }
      final pembayaran = await txn.query(
        'angsuran',
        where: 'id = ? AND transaksi_id = ?',
        whereArgs: [angsuranId, transaksiId],
        limit: 1,
      );
      if (pembayaran.isNotEmpty &&
          pembayaran.first['arus_pembayaran_id'] != null) {
        throw StateError(
          'Pembayaran bersama hanya dapat dihapus dari detail orang.',
        );
      }
      if (pembayaran.isEmpty) throw StateError('Cicilan tidak ditemukan.');
      final dataPembayaran = pembayaran.first;
      final pengaruhBaru =
          pengaruhiSaldo ?? (dataPembayaran['pengaruhi_saldo'] as int);
      final rekeningBaru = pengaruhBaru == 1
          ? (rekeningId ?? dataPembayaran['rekening_id'])
          : null;
      if (nominal != null) {
        await _validasiPengaruhSaldo(txn, pengaruhBaru, rekeningBaru);
      }
      final whereArgs = [angsuranId, transaksiId];
      final changed = nominal == null
          ? await txn.delete(
              'angsuran',
              where: 'id = ? AND transaksi_id = ?',
              whereArgs: whereArgs,
            )
          : await txn.update(
              'angsuran',
              {
                'nominal': nominal,
                'tanggal': tanggal,
                'pengaruhi_saldo': pengaruhBaru,
                'rekening_id': rekeningBaru,
              },
              where: 'id = ? AND transaksi_id = ?',
              whereArgs: whereArgs,
            );
      if (changed != 1) throw StateError('Cicilan tidak ditemukan.');
      if (nominal != null) {
        await _sinkronkanArusKasTagihan(
          txn,
          kolomSumber: 'sumber_angsuran_id',
          sumberId: angsuranId,
          pengaruhiSaldo: pengaruhBaru,
          rekeningId: rekeningBaru as int?,
          jenisTagihan: transaksi.first['jenis'] as String,
          pembayaran: true,
          nominal: nominal,
          tanggal: tanggal!,
          judul: 'Pembayaran ${transaksi.first['jenis']}',
          dibuatPada:
              dataPembayaran['dibuat_pada'] as String? ??
              DateTime.now().toUtc().toIso8601String(),
        );
      }
      final totals = await txn.rawQuery(
        'SELECT COALESCE(SUM(nominal), 0) AS total '
        'FROM angsuran WHERE transaksi_id = ?',
        [transaksiId],
      );
      final total = totals.first['total'] as int;
      final totalKewajiban = totalKewajibanTagihan(transaksi.first);
      if (total > totalKewajiban) {
        throw ArgumentError('Nominal cicilan melebihi sisa tagihan.');
      }
      await txn.update(
        'transaksi',
        {'lunas': total == totalKewajiban ? 1 : 0},
        where: 'id = ?',
        whereArgs: [transaksiId],
      );
    });
  }

  Future<int> aturTagihanDitandaiLunas({
    required int transaksiId,
    required bool ditandaiLunas,
  }) async {
    final db = await database;
    return db.transaction((txn) async {
      final transaksi = await txn.query(
        'transaksi',
        columns: ['jenis', 'lunas'],
        where: 'id = ?',
        whereArgs: [transaksiId],
        limit: 1,
      );
      if (transaksi.isEmpty) {
        throw StateError('Catatan hutang/piutang tidak ditemukan.');
      }
      final data = transaksi.first;
      if (data['jenis'] != 'hutang' && data['jenis'] != 'piutang') {
        throw StateError('Status lunas hanya berlaku untuk hutang/piutang.');
      }
      if (ditandaiLunas && data['lunas'] == 1) {
        throw StateError('Catatan ini sudah lunas melalui pembayaran.');
      }

      return txn.update(
        'transaksi',
        {
          'ditandai_lunas': ditandaiLunas ? 1 : 0,
          'ditandai_lunas_pada': ditandaiLunas
              ? DateTime.now().toUtc().toIso8601String()
              : null,
        },
        where: 'id = ?',
        whereArgs: [transaksiId],
      );
    });
  }

  Future<void> _pastikanKelompokTidakKehilanganPembayaran(
    DatabaseExecutor txn,
    int id,
    Map<String, Object?> item,
  ) async {
    final jenis = item['jenis'];
    if (jenis != 'hutang' && jenis != 'piutang') return;
    final nama = item['nama_orang']?.toString() ?? '';
    final siklus = item['siklus_tagihan'] as int? ?? 0;
    final pembayaran = await txn.query(
      'pembayaran_kelompok',
      columns: ['id'],
      where: 'nama_kunci = ? AND jenis = ? AND siklus_tagihan = ?',
      whereArgs: [kunciNamaTagihan(nama), jenis, siklus],
      limit: 1,
    );
    if (pembayaran.isEmpty) return;
    final items = await _tagihanUntukSiklus(txn, nama, jenis as String);
    if (!items.any(
      (row) => row['id'] != id && row['siklus_tagihan'] == siklus,
    )) {
      throw StateError(
        'Catatan terakhir tidak dapat dipindahkan atau dihapus karena memiliki pembayaran kelompok. Hapus kelompok untuk menghapus seluruh riwayat.',
      );
    }
  }

  // Hapus data
  Future<int> hapusTransaksi(int id) async {
    final db = await database;
    return db.transaction((txn) async {
      final rows = await txn.query(
        'transaksi',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (rows.isEmpty) return 0;
      if (rows.single['is_arus_kas_hutang'] == 1) {
        throw StateError('Hapus arus kas melalui tagihan atau pembayarannya.');
      }
      await _pastikanBukanPiutangPenjualan(txn, id);
      await _pastikanKelompokTidakKehilanganPembayaran(txn, id, rows.single);
      return txn.delete('transaksi', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<int> ubahNamaOrangTagihan(String namaLama, String namaBaru) async {
    final namaBersih = namaBaru.trim();
    if (namaBersih.isEmpty) {
      throw ArgumentError('Nama orang tidak boleh kosong.');
    }
    final kunciLama = kunciNamaTagihan(namaLama);
    final kunciBaru = kunciNamaTagihan(namaBersih);
    final db = await database;
    return db.transaction((txn) async {
      final transaksi = await txn.query(
        'transaksi',
        columns: ['id', 'nama_orang'],
        where: 'jenis IN (?, ?)',
        whereArgs: ['hutang', 'piutang'],
      );
      final milikOrang = transaksi
          .where(
            (item) =>
                kunciNamaTagihan(item['nama_orang']?.toString() ?? '') ==
                kunciLama,
          )
          .toList();
      if (milikOrang.isEmpty) {
        throw StateError('Catatan orang ini tidak ditemukan.');
      }
      if (kunciBaru != kunciLama &&
          transaksi.any(
            (item) =>
                kunciNamaTagihan(item['nama_orang']?.toString() ?? '') ==
                kunciBaru,
          )) {
        throw ArgumentError('Nama orang sudah digunakan.');
      }
      for (final item in milikOrang) {
        await txn.update(
          'transaksi',
          {'nama_orang': namaBersih},
          where: 'id = ?',
          whereArgs: [item['id']],
        );
        await txn.update(
          'penjualan',
          {'nama_pembeli': namaBersih},
          where: 'piutang_transaksi_id = ?',
          whereArgs: [item['id']],
        );
      }
      await txn.update(
        'pembayaran_kelompok',
        {'nama_kunci': kunciBaru},
        where: 'nama_kunci = ?',
        whereArgs: [kunciLama],
      );
      return milikOrang.length;
    });
  }

  Future<int> simpanNomorOrangTagihan(String nama, String nomor) async {
    final kunci = kunciNamaTagihan(nama);
    final nomorBersih = nomor.trim();
    final db = await database;
    return db.transaction((txn) async {
      final transaksi = await txn.query(
        'transaksi',
        columns: ['id', 'nama_orang'],
        where: 'jenis IN (?, ?)',
        whereArgs: ['hutang', 'piutang'],
      );
      var jumlah = 0;
      for (final item in transaksi) {
        if (kunciNamaTagihan(item['nama_orang']?.toString() ?? '') != kunci) {
          continue;
        }
        jumlah += await txn.update(
          'transaksi',
          {'nomor_hp': nomorBersih.isEmpty ? null : nomorBersih},
          where: 'id = ?',
          whereArgs: [item['id']],
        );
      }
      return jumlah;
    });
  }

  Future<int> hapusTagihanOrang(String nama) async {
    final kunci = kunciNamaTagihan(nama);
    final db = await database;
    return db.transaction((txn) async {
      final transaksi = await txn.query(
        'transaksi',
        columns: ['id', 'nama_orang'],
        where: 'jenis IN (?, ?)',
        whereArgs: ['hutang', 'piutang'],
      );
      final milikOrang = transaksi
          .where(
            (item) =>
                kunciNamaTagihan(item['nama_orang']?.toString() ?? '') == kunci,
          )
          .toList();
      if (milikOrang.isEmpty) {
        throw StateError('Catatan orang ini tidak ditemukan.');
      }

      for (final item in milikOrang) {
        await _pastikanBukanPiutangPenjualan(txn, item['id'] as int);
        await txn.delete('transaksi', where: 'id = ?', whereArgs: [item['id']]);
      }
      await txn.delete(
        'pembayaran_kelompok',
        where: 'nama_kunci = ?',
        whereArgs: [kunci],
      );
      return milikOrang.length;
    });
  }

  Future<int> hapusSiklusTagihan(String nama, String jenis, int siklus) async {
    final db = await database;
    return db.transaction((txn) async {
      final items = await _tagihanUntukSiklus(txn, nama, jenis);
      var jumlah = 0;
      for (final item in items) {
        if (item['siklus_tagihan'] != siklus) continue;
        await _pastikanBukanPiutangPenjualan(txn, item['id'] as int);
        jumlah += await txn.delete(
          'transaksi',
          where: 'id = ?',
          whereArgs: [item['id']],
        );
      }
      if (jumlah > 0) {
        await txn.delete(
          'pembayaran_kelompok',
          where: 'nama_kunci = ? AND jenis = ? AND siklus_tagihan = ?',
          whereArgs: [kunciNamaTagihan(nama), jenis, siklus],
        );
      }
      return jumlah;
    });
  }
}
