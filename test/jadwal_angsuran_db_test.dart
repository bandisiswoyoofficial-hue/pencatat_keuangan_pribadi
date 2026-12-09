import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pencatat_keuangan_pribadi/services/db_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test(
    'monthly schedules create linked payments and survive backups',
    () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final directory = await Directory.systemTemp.createTemp(
        'jadwal_angsuran_db_test_',
      );
      await databaseFactory.setDatabasesPath(directory.path);
      final helper = DBHelper();
      final db = await helper.database;
      addTearDown(() async {
        if (db.isOpen) await db.close();
        await directory.delete(recursive: true);
      });

      final transaksiId = await helper.tambahTransaksi({
        'judul': 'Pinjaman bulanan',
        'nominal': 100,
        'jenis': 'hutang',
        'tanggal': '2026-01-01',
        'lunas': 0,
        'jadwal_angsuran': [
          {'nominal': 60, 'tanggal_jatuh_tempo': '2026-02-01'},
          {'nominal': 40, 'tanggal_jatuh_tempo': '2026-03-01'},
        ],
      });
      final jadwal = await helper.ambilSemuaJadwalAngsuran();
      expect(jadwal, hasLength(2));
      expect(jadwal.first['transaksi_id'], transaksiId);
      expect(jadwal.first['nomor'], 1);
      expect(jadwal.first['nominal'], 60);

      final jadwalId = jadwal.first['id'] as int;
      await helper.aturJadwalAngsuran(
        transaksiId: transaksiId,
        jadwalId: jadwalId,
        sudahDibayar: true,
      );
      var payments = await helper.ambilAngsuran(transaksiId);
      expect(payments, hasLength(1));
      expect(
        payments.single['tanggal'],
        DateTime.now().toIso8601String().substring(0, 10),
      );
      expect(payments.single['gunakan_nomor_urut'], 1);
      expect(
        (await helper.ambilSemuaJadwalAngsuran()).first['angsuran_id'],
        payments.single['id'],
      );

      await helper.aturJadwalAngsuran(
        transaksiId: transaksiId,
        jadwalId: jadwalId,
        sudahDibayar: false,
      );
      expect(await helper.ambilAngsuran(transaksiId), isEmpty);

      await helper.tambahAngsuran(
        transaksiId: transaksiId,
        nominal: 50,
        tanggal: '2026-03-05',
        keterangan: 'Bayar sebagian',
        gunakanNomorUrut: false,
      );
      payments = await helper.ambilAngsuran(transaksiId);
      expect(payments.single['keterangan'], 'Bayar sebagian');
      expect(payments.single['gunakan_nomor_urut'], 0);

      final transaksiDenganBungaId = await helper.tambahTransaksi({
        'judul': 'Pinjaman dengan uang muka',
        'nominal': 100,
        'uang_muka': 10,
        'bunga_cicilan': 20,
        'jenis': 'hutang',
        'tanggal': '2026-01-01',
        'lunas': 0,
        'jadwal_angsuran': [
          {'nominal': 55, 'tanggal_jatuh_tempo': '2026-02-01'},
          {'nominal': 55, 'tanggal_jatuh_tempo': '2026-03-01'},
        ],
      });
      final transaksiDenganBunga = (await db.query(
        'transaksi',
        where: 'id = ?',
        whereArgs: [transaksiDenganBungaId],
      )).single;
      expect(transaksiDenganBunga['nominal'], 100);
      expect(transaksiDenganBunga['uang_muka'], 10);
      expect(transaksiDenganBunga['bunga_cicilan'], 20);
      final jadwalDenganBunga = (await helper.ambilSemuaJadwalAngsuran())
          .where((item) => item['transaksi_id'] == transaksiDenganBungaId)
          .toList();
      for (final item in jadwalDenganBunga) {
        await helper.aturJadwalAngsuran(
          transaksiId: transaksiDenganBungaId,
          jadwalId: item['id'] as int,
          sudahDibayar: true,
        );
      }
      var pembayaranDenganBunga = await helper.ambilAngsuran(
        transaksiDenganBungaId,
      );
      expect(
        pembayaranDenganBunga.fold<int>(
          0,
          (total, item) => total + (item['nominal'] as int),
        ),
        110,
      );
      await helper.tambahAngsuran(
        transaksiId: transaksiDenganBungaId,
        nominal: 10,
        tanggal: '2026-03-05',
      );
      pembayaranDenganBunga = await helper.ambilAngsuran(
        transaksiDenganBungaId,
      );
      expect(
        pembayaranDenganBunga.fold<int>(
          0,
          (total, item) => total + (item['nominal'] as int),
        ),
        120,
      );
      expect(
        (await db.query(
          'transaksi',
          columns: ['lunas'],
          where: 'id = ?',
          whereArgs: [transaksiDenganBungaId],
        )).single['lunas'],
        1,
      );

      final backup = await helper.buatDataCadangan();
      await helper.pulihkanDataCadangan(backup);
      expect(await helper.ambilAngsuran(transaksiId), hasLength(1));
      expect(
        (await db.query(
          'transaksi',
          columns: ['uang_muka', 'bunga_cicilan'],
          where: 'id = ?',
          whereArgs: [transaksiDenganBungaId],
        )).single,
        {'uang_muka': 10, 'bunga_cicilan': 20},
      );
      expect(await helper.ambilSemuaJadwalAngsuran(), hasLength(4));
      expect(
        (await helper.ambilAngsuran(transaksiId)).single['gunakan_nomor_urut'],
        0,
      );
      await expectLater(
        helper.tambahTransaksi({
          'judul': 'Pinjaman tidak valid',
          'nominal': 100,
          'jenis': 'hutang',
          'tanggal': '2026-01-01',
          'lunas': 0,
          'uang_muka': 10,
          'bunga_cicilan': 1,
          'jadwal_angsuran': [
            {'nominal': 40, 'tanggal_jatuh_tempo': '2026-02-01'},
            {'nominal': 40, 'tanggal_jatuh_tempo': '2026-03-01'},
          ],
        }),
        throwsArgumentError,
      );
      expect(await db.query('transaksi'), hasLength(2));
    },
  );
}
