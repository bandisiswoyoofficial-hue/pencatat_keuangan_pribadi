import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:pencatat_keuangan_pribadi/services/db_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test(
    'migrasi v24 ke v26 mempertahankan penjualan dan default digital',
    () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final direktori = await Directory.systemTemp.createTemp('migrasi_stok_');
      await databaseFactory.setDatabasesPath(direktori.path);
      final lama = await databaseFactory.openDatabase(
        path.join(direktori.path, 'keuangan_pribadi.db'),
        options: OpenDatabaseOptions(
          version: 24,
          onCreate: (db, version) async {
            await db.execute('CREATE TABLE rekening (id INTEGER PRIMARY KEY)');
            await db.execute('CREATE TABLE transaksi (id INTEGER PRIMARY KEY)');
            await db.execute('''
            CREATE TABLE produk_jualan (
              id INTEGER PRIMARY KEY, nama_kunci TEXT NOT NULL UNIQUE,
              nama TEXT NOT NULL, harga_modal_default INTEGER NOT NULL,
              harga_jual_default INTEGER NOT NULL, dibuat_pada TEXT NOT NULL
            )
          ''');
            await db.execute('''
            CREATE TABLE penjualan (
              id INTEGER PRIMARY KEY, produk TEXT NOT NULL,
              harga_modal INTEGER NOT NULL, harga_jual INTEGER NOT NULL,
              rekening_modal_id INTEGER NOT NULL REFERENCES rekening(id),
              rekening_tujuan_id INTEGER REFERENCES rekening(id),
              status_lunas INTEGER NOT NULL, nama_pembeli TEXT,
              piutang_transaksi_id INTEGER REFERENCES transaksi(id),
              tanggal TEXT NOT NULL, dibuat_pada TEXT NOT NULL
            )
          ''');
            await db.insert('rekening', {'id': 1});
            await db.insert('produk_jualan', {
              'id': 9,
              'nama_kunci': 'pulsa',
              'nama': 'Pulsa',
              'harga_modal_default': 100,
              'harga_jual_default': 150,
              'dibuat_pada': '2026-01-01T00:00:00Z',
            });
            await db.insert('penjualan', {
              'id': 12,
              'produk': 'Pulsa',
              'harga_modal': 100,
              'harga_jual': 150,
              'rekening_modal_id': 1,
              'rekening_tujuan_id': 1,
              'status_lunas': 1,
              'tanggal': '2026-01-01',
              'dibuat_pada': '2026-01-01T00:00:00Z',
            });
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
      final produk = (await db.query('produk_jualan')).single;
      expect(produk['id'], 9);
      expect(produk['is_produk_fisik'], 0);
      expect(produk['stok'], 0);
      final penjualan = (await db.query('penjualan')).single;
      expect(penjualan['id'], 12);
      expect(penjualan['harga_jual'], 150);
      expect(penjualan['qty'], 1);
      expect(penjualan['potong_rekening_modal'], 1);
      expect(penjualan['produk_fisik_id'], isNull);
      expect(penjualan['sn'], isNull);
      expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    },
  );
}
