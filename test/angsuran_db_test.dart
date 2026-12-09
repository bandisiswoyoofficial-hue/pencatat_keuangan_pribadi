import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:pencatat_keuangan_pribadi/services/db_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test(
    'editing and deleting payments are atomic and recalculate paid status',
    () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final directory = await Directory.systemTemp.createTemp(
        'angsuran_db_test_',
      );
      await databaseFactory.setDatabasesPath(directory.path);
      final helper = DBHelper();
      final db = await helper.database;
      addTearDown(() async {
        if (db.isOpen) await db.close();
        await directory.delete(recursive: true);
      });
      final transaction = await db.insert('transaksi', {
        'judul': 'Pinjaman',
        'nominal': 100,
        'jenis': 'hutang',
        'lunas': 0,
      });
      final other = await db.insert('transaksi', {
        'judul': 'Lain',
        'nominal': 100,
        'jenis': 'piutang',
        'lunas': 0,
      });
      final first = await helper.tambahAngsuran(
        transaksiId: transaction,
        nominal: 60,
        tanggal: '2026-01-01',
      );
      final second = await helper.tambahAngsuran(
        transaksiId: transaction,
        nominal: 40,
        tanggal: '2026-01-02',
      );
      Future<Map<String, Object?>> data() async => (await db.query(
        'transaksi',
        where: 'id = ?',
        whereArgs: [transaction],
      )).single;
      expect((await data())['lunas'], 1);
      await helper.ubahAngsuran(
        transaksiId: transaction,
        angsuranId: first,
        nominal: 20,
        tanggal: '2026-01-03',
      );
      expect((await data())['lunas'], 0);
      await expectLater(
        helper.ubahAngsuran(
          transaksiId: transaction,
          angsuranId: first,
          nominal: 70,
          tanggal: '2026-01-03',
        ),
        throwsArgumentError,
      );
      await expectLater(
        helper.ubahAngsuran(
          transaksiId: transaction,
          angsuranId: first,
          nominal: 1,
          tanggal: '2026-02-30',
        ),
        throwsArgumentError,
      );
      await expectLater(
        helper.hapusAngsuran(transaksiId: other, angsuranId: first),
        throwsStateError,
      );
      expect(
        (await helper.ambilAngsuran(transaction)).map((row) => row['nominal']),
        [20, 40],
      );

      await db.execute('''
      CREATE TRIGGER reject_status_update BEFORE UPDATE OF lunas ON transaksi
      BEGIN SELECT RAISE(ABORT, 'forced failure'); END
    ''');
      await expectLater(
        helper.hapusAngsuran(transaksiId: transaction, angsuranId: second),
        throwsA(isA<DatabaseException>()),
      );
      expect(await helper.ambilAngsuran(transaction), hasLength(2));
      await db.execute('DROP TRIGGER reject_status_update');
      await helper.hapusAngsuran(transaksiId: transaction, angsuranId: second);
      await helper.aturTagihanDitandaiLunas(
        transaksiId: transaction,
        ditandaiLunas: true,
      );
      await helper.ubahAngsuran(
        transaksiId: transaction,
        angsuranId: first,
        nominal: 25,
        tanggal: '2026-01-04',
      );
      expect((await data())['ditandai_lunas'], 1);
      await db.close();
      final reopened = await databaseFactory.openDatabase(
        path.join(directory.path, 'keuangan_pribadi.db'),
      );
      try {
        final rows = await reopened.query('angsuran');
        expect(rows, hasLength(1));
        expect(rows.single['nominal'], 25);
        expect(rows.single['tanggal'], '2026-01-04');
        final stored = (await reopened.query(
          'transaksi',
          where: 'id = ?',
          whereArgs: [transaction],
        )).single;
        expect(stored['lunas'], 0);
        expect(stored['ditandai_lunas'], 1);
      } finally {
        await reopened.close();
      }
    },
  );
}
