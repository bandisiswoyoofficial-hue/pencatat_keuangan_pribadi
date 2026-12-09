import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:pencatat_keuangan_pribadi/services/db_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test(
    'group changes are atomic, persistent, and limited to the person',
    () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final directory = await Directory.systemTemp.createTemp(
        'tagihan_db_test_',
      );
      await databaseFactory.setDatabasesPath(directory.path);
      final helper = DBHelper();
      final db = await helper.database;
      addTearDown(() async {
        if (db.isOpen) await db.close();
        await directory.delete(recursive: true);
      });

      Future<int> tambah(String nama, String jenis, {int lunas = 0}) {
        return db.insert('transaksi', {
          'judul': 'Test',
          'nama_orang': nama,
          'jenis': jenis,
          'nominal': 100,
          'tanggal': '2026-01-01',
          'lunas': lunas,
        });
      }

      final first = await tambah(' Äni ', 'hutang');
      final second = await tambah('äNI', 'piutang', lunas: 1);
      final other = await tambah('Budi', 'hutang');
      final daily = await tambah('Äni', 'pengeluaran');
      await db.insert('angsuran', {
        'transaksi_id': first,
        'nominal': 25,
        'tanggal': '2026-01-02',
      });
      await db.insert('angsuran', {
        'transaksi_id': other,
        'nominal': 10,
        'tanggal': '2026-01-02',
      });

      await expectLater(
        helper.ubahNamaOrangTagihan('äni', '  '),
        throwsArgumentError,
      );
      await expectLater(
        helper.ubahNamaOrangTagihan('äni', ' BUDI '),
        throwsArgumentError,
      );
      await db.execute('''
        CREATE TRIGGER reject_group_rename BEFORE UPDATE OF nama_orang ON transaksi
        WHEN OLD.id = $second
        BEGIN SELECT RAISE(ABORT, 'forced failure'); END
      ''');
      await expectLater(
        helper.ubahNamaOrangTagihan('äni', 'Sari'),
        throwsA(isA<DatabaseException>()),
      );
      expect(
        (await db.query(
          'transaksi',
          orderBy: 'id',
        )).map((row) => row['nama_orang']).toList(),
        [' Äni ', 'äNI', 'Budi', 'Äni'],
      );
      await db.execute('DROP TRIGGER reject_group_rename');
      expect(await helper.ubahNamaOrangTagihan('äni', ' Sari '), 2);
      final rows = await db.query('transaksi', orderBy: 'id');
      expect(rows.map((row) => row['nama_orang']).toList(), [
        'Sari',
        'Sari',
        'Budi',
        'Äni',
      ]);

      await db.execute('''
      CREATE TRIGGER reject_group_delete BEFORE DELETE ON transaksi
      WHEN OLD.id = $second
      BEGIN SELECT RAISE(ABORT, 'forced failure'); END
    ''');
      await expectLater(
        helper.hapusTagihanOrang('sari'),
        throwsA(isA<DatabaseException>()),
      );
      expect(await db.query('transaksi'), hasLength(4));
      expect(await db.query('angsuran'), hasLength(2));
      await db.execute('DROP TRIGGER reject_group_delete');

      expect(await helper.hapusTagihanOrang(' SARI '), 2);
      await db.close();
      final reopened = await databaseFactory.openDatabase(
        path.join(directory.path, 'keuangan_pribadi.db'),
      );
      try {
        final remaining = await reopened.query('transaksi', orderBy: 'id');
        expect(remaining.map((row) => row['id']).toList(), [other, daily]);
        final installments = await reopened.query('angsuran');
        expect(installments, hasLength(1));
        expect(installments.single['transaksi_id'], other);
      } finally {
        await reopened.close();
      }
    },
  );
}
