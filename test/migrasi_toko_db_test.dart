import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:pencatat_keuangan_pribadi/services/db_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test('migrasi v23 ke v26 mempertahankan data', () async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final direktori = await Directory.systemTemp.createTemp('migrasi_toko_');
    await databaseFactory.setDatabasesPath(direktori.path);
    final lama = await databaseFactory.openDatabase(
      path.join(direktori.path, 'keuangan_pribadi.db'),
      options: OpenDatabaseOptions(
        version: 23,
        onCreate: (db, version) async {
          await db.execute(
            'CREATE TABLE rekening (id INTEGER PRIMARY KEY, nama TEXT)',
          );
          await db.execute(
            'CREATE TABLE transaksi (id INTEGER PRIMARY KEY, judul TEXT)',
          );
          await db.insert('rekening', {'id': 1, 'nama': 'Kas'});
          await db.insert('transaksi', {'id': 7, 'judul': 'Lama'});
        },
      ),
    );
    await lama.close();
    final db = await DBHelper().database;
    addTearDown(() async {
      await db.close();
      await direktori.delete(recursive: true);
    });
    expect(await db.getVersion(), 26);
    expect((await db.query('transaksi')).single['judul'], 'Lama');
    expect(await db.query('produk_jualan'), isEmpty);
    expect(await db.query('penjualan'), isEmpty);
    expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
  });
}
