import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pencatat_keuangan_pribadi/services/db_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test(
    'non-installment payment deletion is timed, atomic, and restores balances',
    () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final directory = await Directory.systemTemp.createTemp(
        'hapus_pembayaran_',
      );
      await databaseFactory.setDatabasesPath(directory.path);
      final helper = DBHelper();
      final db = await helper.database;
      addTearDown(() async {
        if (db.isOpen) await db.close();
        await directory.delete(recursive: true);
      });

      Future<int> tambah(String judul, int nominal, String tanggal) =>
          helper.tambahTransaksi({
            'judul': judul,
            'nama_orang': 'Budi',
            'jenis': 'piutang',
            'nominal': nominal,
            'tanggal': tanggal,
            'lunas': 0,
          });
      final first = await tambah('Pertama', 100, '2026-01-01');
      final second = await tambah('Kedua', 100, '2026-01-02');
      final waktu = DateTime.now().toUtc().toIso8601String();
      final legacyId = await db.insert('angsuran', {
        'transaksi_id': first,
        'nominal': 100,
        'tanggal': '2020-01-01',
        'dibuat_pada': waktu,
      });
      await db.update(
        'angsuran',
        {'arus_pembayaran_id': legacyId},
        where: 'id = ?',
        whereArgs: [legacyId],
      );
      await db.insert('angsuran', {
        'transaksi_id': second,
        'nominal': 50,
        'tanggal': '2020-01-01',
        'dibuat_pada': waktu,
        'arus_pembayaran_id': legacyId,
      });
      await db.update(
        'transaksi',
        {'lunas': 1},
        where: 'id = ?',
        whereArgs: [first],
      );
      final entries = await db.query('angsuran', orderBy: 'id');
      expect(entries, hasLength(2));
      expect(entries.map((item) => item['nominal']), [100, 50]);
      expect(
        entries[0]['arus_pembayaran_id'],
        entries[1]['arus_pembayaran_id'],
      );
      expect(entries[0]['dibuat_pada'], entries[1]['dibuat_pada']);
      expect(
        transaksiMasihDalamBatasEdit(entries.first['dibuat_pada']),
        isTrue,
      );
      final paymentId = entries.first['id'] as int;
      await expectLater(
        helper.hapusAngsuran(transaksiId: first, angsuranId: paymentId),
        throwsStateError,
      );

      final backup = await helper.buatDataCadangan();
      await helper.pulihkanDataCadangan(backup);
      expect(
        (await db.query('angsuran')).first['dibuat_pada'],
        entries.first['dibuat_pada'],
      );

      await db.execute('''
      CREATE TRIGGER reject_status_change BEFORE UPDATE OF lunas ON transaksi
      BEGIN SELECT RAISE(ABORT, 'forced failure'); END
    ''');
      await expectLater(
        helper.hapusPembayaranNonCicilan(angsuranId: paymentId),
        throwsA(isA<DatabaseException>()),
      );
      expect(await db.query('angsuran'), hasLength(2));
      await db.execute('DROP TRIGGER reject_status_change');
      await helper.hapusPembayaranNonCicilan(angsuranId: paymentId);
      expect(await db.query('angsuran'), isEmpty);
      final rows = await helper.ambilSemuaTransaksi();
      for (final id in [first, second]) {
        final item = rows.singleWhere((row) => row['id'] == id);
        expect(item['lunas'], 0);
        expect(item['total_terbayar'], 0);
        expect(item['nominal'], 100);
      }

      final manual = await helper.tambahAngsuran(
        transaksiId: first,
        nominal: 100,
        tanggal: '2020-01-01',
      );
      expect(
        (await helper.ambilSemuaTransaksi()).singleWhere(
          (item) => item['id'] == first,
        )['lunas'],
        1,
      );
      await helper.hapusPembayaranNonCicilan(angsuranId: manual);
      expect(
        (await helper.ambilSemuaTransaksi()).singleWhere(
          (item) => item['id'] == first,
        )['lunas'],
        0,
      );
      final expired = await helper.tambahAngsuran(
        transaksiId: first,
        nominal: 30,
        tanggal: '2026-01-01',
      );
      await db.update(
        'angsuran',
        {
          'dibuat_pada': DateTime.now()
              .toUtc()
              .subtract(const Duration(hours: 24))
              .toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [expired],
      );
      await expectLater(
        helper.hapusPembayaranNonCicilan(angsuranId: expired),
        throwsStateError,
      );
      await db.update(
        'angsuran',
        {'dibuat_pada': null},
        where: 'id = ?',
        whereArgs: [expired],
      );
      await expectLater(
        helper.hapusPembayaranNonCicilan(angsuranId: expired),
        throwsStateError,
      );
      expect((await helper.ambilAngsuran(first)).single['nominal'], 30);

      final scheduled = await helper.tambahTransaksi({
        'judul': 'Cicilan',
        'nama_orang': 'Budi',
        'jenis': 'piutang',
        'nominal': 100,
        'tanggal': '2026-01-01',
        'lunas': 0,
        'jadwal_angsuran': [
          {'nominal': 100, 'tanggal_jatuh_tempo': '2026-02-01'},
        ],
      });
      final scheduledPayment = await helper.tambahAngsuran(
        transaksiId: scheduled,
        nominal: 20,
        tanggal: '2026-01-01',
      );
      await expectLater(
        helper.hapusPembayaranNonCicilan(angsuranId: scheduledPayment),
        throwsStateError,
      );
      expect(await helper.ambilAngsuran(scheduled), hasLength(1));
    },
  );
}
