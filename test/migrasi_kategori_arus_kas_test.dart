import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:pencatat_keuangan_pribadi/services/db_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test('migrasi kategori hanya mengubah arus kas tagihan', () async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final direktori = await Directory.systemTemp.createTemp('kategori_kas_');
    await databaseFactory.setDatabasesPath(direktori.path);
    final lama = await databaseFactory.openDatabase(
      path.join(direktori.path, 'keuangan_pribadi.db'),
      options: OpenDatabaseOptions(
        version: 22,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE transaksi (
              id INTEGER PRIMARY KEY,
              jenis TEXT,
              kategori TEXT,
              kategori_ikon TEXT,
              is_arus_kas_hutang INTEGER NOT NULL DEFAULT 0,
              sumber_hutang_id INTEGER,
              sumber_angsuran_id INTEGER,
              sumber_pembayaran_id INTEGER
            )
          ''');
          await db.execute(
            'CREATE TABLE angsuran (id INTEGER PRIMARY KEY, transaksi_id INTEGER)',
          );
          await db.execute(
            'CREATE TABLE pembayaran_kelompok (id INTEGER PRIMARY KEY, jenis TEXT)',
          );
          await db.insert('transaksi', {'id': 1, 'jenis': 'hutang'});
          await db.insert('transaksi', {'id': 2, 'jenis': 'piutang'});
          for (final id in [1, 2]) {
            await db.insert('angsuran', {'id': id, 'transaksi_id': id});
            await db.insert('pembayaran_kelompok', {
              'id': id,
              'jenis': id == 1 ? 'hutang' : 'piutang',
            });
          }
          var idKas = 3;
          for (final sumber in [
            'sumber_hutang_id',
            'sumber_angsuran_id',
            'sumber_pembayaran_id',
          ]) {
            for (final id in [1, 2]) {
              await db.insert('transaksi', {
                'id': idKas++,
                'kategori': 'Hutang/Piutang',
                'is_arus_kas_hutang': 1,
                sumber: id,
              });
            }
          }
          await db.insert('transaksi', {
            'id': 9,
            'kategori': 'Makanan & Minuman',
            'kategori_ikon': 'restaurant',
          });
        },
      ),
    );
    await lama.close();
    final db = await DBHelper().database;
    addTearDown(() async {
      await db.close();
      await for (final entry in direktori.list()) {
        if (entry is File) await entry.delete();
      }
      await direktori.delete();
    });
    final baris = await db.query('transaksi', orderBy: 'id');
    for (final barisKas in baris.skip(2).take(6)) {
      expect(
        barisKas['kategori'],
        (barisKas['id'] as int).isOdd ? 'Hutang' : 'Piutang',
      );
      expect(barisKas['kategori_ikon'], 'receipt_long');
    }
    expect(baris.last['kategori'], 'Makanan & Minuman');
    expect(baris.last['kategori_ikon'], 'restaurant');
  });
}
