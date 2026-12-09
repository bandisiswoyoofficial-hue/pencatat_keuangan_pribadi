import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:pencatat_keuangan_pribadi/services/db_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test('migrasi v25 menambahkan SN tanpa mengubah penjualan lama', () async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final folder = await Directory.systemTemp.createTemp('migrasi_sn_');
    await databaseFactory.setDatabasesPath(folder.path);
    final lama = await databaseFactory.openDatabase(
      path.join(folder.path, 'keuangan_pribadi.db'),
      options: OpenDatabaseOptions(
        version: 25,
        onCreate: (db, version) async {
          await db.execute(
            'CREATE TABLE penjualan (id INTEGER PRIMARY KEY, produk TEXT NOT NULL)',
          );
          await db.insert('penjualan', {'id': 12, 'produk': 'Pulsa'});
        },
      ),
    );
    await lama.close();
    final db = await DBHelper().database;
    addTearDown(() async {
      await db.close();
      await folder.delete(recursive: true);
    });
    expect(await db.getVersion(), 26);
    final item = (await db.query('penjualan')).single;
    expect(item['id'], 12);
    expect(item['produk'], 'Pulsa');
    expect(item['sn'], isNull);
  });
}
