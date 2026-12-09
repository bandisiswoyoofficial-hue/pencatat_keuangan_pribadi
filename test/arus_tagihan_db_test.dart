import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:pencatat_keuangan_pribadi/services/db_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test(
    'cash flow follows selected type and excludes scheduled transactions',
    () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final directory = await Directory.systemTemp.createTemp(
        'arus_tagihan_db_test_',
      );
      await databaseFactory.setDatabasesPath(directory.path);
      final helper = DBHelper();
      final db = await helper.database;
      addTearDown(() async {
        if (db.isOpen) await db.close();
        await directory.delete(recursive: true);
      });

      Future<int> add(
        String person,
        String kind,
        int amount,
        String date, {
        bool manual = false,
      }) => db.insert('transaksi', {
        'judul': 'Pinjaman',
        'nama_orang': person,
        'nominal': amount,
        'jenis': kind,
        'tanggal': date,
        'lunas': 0,
        'ditandai_lunas': manual ? 1 : 0,
      });

      final newer = await add('Budi', 'hutang', 70, '2026-03-01');
      final older = await add(' BUDI ', 'hutang', 100, '01 Jan 2026');
      final scheduled = await add('Budi', 'hutang', 80, '2025-01-01');
      await db.insert('jadwal_angsuran', {
        'transaksi_id': scheduled,
        'nomor': 1,
        'nominal': 80,
        'tanggal_jatuh_tempo': '2025-02-01',
      });
      final manual = await add(
        'Budi',
        'hutang',
        1000,
        '2024-01-01',
        manual: true,
      );
      final receivable = await add('Budi', 'piutang', 40, '2026-02-01');
      final scheduledReceivable = await add(
        'Budi',
        'piutang',
        90,
        '2025-01-01',
      );
      await db.insert('jadwal_angsuran', {
        'transaksi_id': scheduledReceivable,
        'nomor': 1,
        'nominal': 90,
        'tanggal_jatuh_tempo': '2025-02-01',
      });
      await add('Ani', 'hutang', 10, '2024-01-01');

      Future<void> flow({
        String jenis = 'hutang',
        required bool terima,
        required int amount,
        String description = '',
      }) => helper.catatArusTagihan(
        namaOrang: 'budi',
        jenis: jenis,
        terima: terima,
        nominal: amount,
        tanggal: '2026-04-01',
        keterangan: description,
      );

      await db.execute('''
      CREATE TRIGGER reject_group_payment BEFORE INSERT ON pembayaran_kelompok
      BEGIN SELECT RAISE(ABORT, 'forced failure'); END
    ''');
      await expectLater(
        flow(terima: false, amount: 120),
        throwsA(isA<DatabaseException>()),
      );
      expect(await db.query('angsuran'), isEmpty);
      expect(
        (await db.query(
          'transaksi',
          where: 'id = ?',
          whereArgs: [older],
        )).single['lunas'],
        0,
      );
      await db.execute('DROP TRIGGER reject_group_payment');

      await flow(terima: false, amount: 120, description: '  Biaya sekolah  ');
      final payments = await helper.ambilSemuaPembayaranKelompok();
      expect(payments.single['nominal'], 120);
      expect(payments.single['keterangan'], 'Biaya sekolah');
      expect(await db.query('angsuran'), isEmpty);
      expect(
        (await db.query(
          'transaksi',
          where: 'id = ?',
          whereArgs: [older],
        )).single['lunas'],
        0,
      );
      expect(await helper.ambilAngsuran(scheduled), isEmpty);
      expect(await helper.ambilAngsuran(manual), isEmpty);

      await expectLater(flow(terima: false, amount: 60), throwsArgumentError);
      Future<void> lunasi(int nominal) => helper.catatArusTagihan(
        namaOrang: 'budi',
        jenis: 'hutang',
        terima: false,
        nominal: nominal,
        tanggal: '2026-04-01',
        keterangan: '',
        siklusTagihan: 0,
        pengaruhiSaldo: 1,
        rekeningId: 1,
        harusLunas: true,
      );
      await expectLater(lunasi(49), throwsStateError);
      expect(await helper.ambilSemuaPembayaranKelompok(), hasLength(1));
      await lunasi(50);
      final pelunasan = (await helper.ambilSemuaPembayaranKelompok()).last;
      expect(pelunasan['nominal'], 50);
      expect(pelunasan['rekening_id'], 1);
      expect(pelunasan['keterangan'], 'Pembayaran');
      expect(await helper.ambilAngsuran(scheduled), isEmpty);
      expect(
        (await db.query(
          'transaksi',
          where: 'id = ?',
          whereArgs: [older],
        )).single['lunas'],
        0,
      );
      expect(
        (await db.query(
          'transaksi',
          where: 'sumber_pembayaran_id = ?',
          whereArgs: [pelunasan['id']],
        )).single['jenis'],
        'pengeluaran',
      );
      await helper.hapusPembayaranKelompok(pelunasan['id'] as int);
      expect(await helper.ambilAngsuran(newer), isEmpty);
      expect(await helper.ambilAngsuran(receivable), isEmpty);

      await flow(terima: true, amount: 60, description: 'Hutang baru');
      final addedDebt = (await db.query(
        'transaksi',
        where: "judul = 'Hutang baru'",
      )).single;
      expect(addedDebt['jenis'], 'hutang');
      expect(addedDebt['nominal'], 60);
      expect(await helper.ambilAngsuran(addedDebt['id'] as int), isEmpty);
      await expectLater(flow(terima: true, amount: 10), throwsArgumentError);
      await expectLater(
        flow(jenis: 'piutang', terima: true, amount: 41),
        throwsArgumentError,
      );
      await helper.catatArusTagihan(
        namaOrang: 'budi',
        jenis: 'piutang',
        terima: true,
        nominal: 40,
        tanggal: '2026-04-01',
        keterangan: 'Bayar cicilan sekolah',
        pengaruhiSaldo: 1,
        rekeningId: 1,
        harusLunas: true,
      );
      final pelunasanPiutang = (await helper.ambilSemuaPembayaranKelompok())
          .singleWhere((item) => item['jenis'] == 'piutang');
      expect(
        (await db.query(
          'transaksi',
          where: 'sumber_pembayaran_id = ?',
          whereArgs: [pelunasanPiutang['id']],
        )).single,
        containsPair('judul', 'Bayar cicilan sekolah'),
      );
      expect(pelunasanPiutang['keterangan'], 'Bayar cicilan sekolah');
      expect(await helper.ambilAngsuran(receivable), isEmpty);
      expect(await helper.ambilAngsuran(scheduledReceivable), isEmpty);
      expect(
        (await db.query(
          'transaksi',
          where: 'id = ?',
          whereArgs: [receivable],
        )).single['lunas'],
        0,
      );
      expect(await helper.ambilAngsuran(newer), isEmpty);
      await expectLater(
        flow(jenis: 'piutang', terima: true, amount: 1),
        throwsStateError,
      );
      await flow(
        jenis: 'piutang',
        terima: false,
        amount: 30,
        description: 'Piutang baru',
      );
      final addedReceivable = (await db.query(
        'transaksi',
        where: "judul = 'Piutang baru'",
      )).single;
      expect(addedReceivable['jenis'], 'piutang');
      expect(addedReceivable['nominal'], 30);
      expect(await helper.ambilAngsuran(addedReceivable['id'] as int), isEmpty);
      expect(
        (await db.query(
          'transaksi',
          where: 'id = ?',
          whereArgs: [newer],
        )).single['nominal'],
        70,
      );
      await expectLater(
        flow(jenis: 'tidak-valid', terima: true, amount: 1),
        throwsArgumentError,
      );
      await expectLater(
        helper.catatArusTagihan(
          namaOrang: 'Tidak ada',
          jenis: 'hutang',
          terima: true,
          nominal: 1,
          tanggal: '2026-04-01',
          keterangan: '',
        ),
        throwsStateError,
      );

      final creditDebt = await helper.tambahTransaksi({
        'judul': 'Kredit',
        'nama_orang': 'Cici',
        'nominal': 100,
        'jenis': 'hutang',
        'tanggal': '2026-01-01',
        'lunas': 0,
      });
      await helper.catatArusTagihan(
        namaOrang: 'Cici',
        jenis: 'hutang',
        terima: false,
        nominal: 60,
        tanggal: '2026-02-01',
        keterangan: '',
      );
      await helper.aturTagihanDitandaiLunas(
        transaksiId: creditDebt,
        ditandaiLunas: true,
      );
      await expectLater(helper.hapusTransaksi(creditDebt), throwsStateError);
      final nextCycle = await helper.tambahTransaksi({
        'judul': 'Siklus baru',
        'nama_orang': 'Cici',
        'nominal': 100,
        'jenis': 'hutang',
        'tanggal': '2026-03-01',
        'lunas': 0,
      });
      expect(
        (await db.query(
          'transaksi',
          where: 'id = ?',
          whereArgs: [nextCycle],
        )).single['siklus_tagihan'],
        1,
      );
      final backup = await helper.buatDataCadangan();
      final backupRusak = jsonDecode(backup) as Map<String, dynamic>;
      (backupRusak['pembayaran_kelompok'] as List).first['keterangan'] = 42;
      await expectLater(
        helper.pulihkanDataCadangan(jsonEncode(backupRusak)),
        throwsFormatException,
      );
      expect(
        (await helper.ambilSemuaPembayaranKelompok()).singleWhere(
          (item) => item['jenis'] == 'piutang',
        )['keterangan'],
        'Bayar cicilan sekolah',
      );
      final backupLama = jsonDecode(backup) as Map<String, dynamic>;
      for (final item in backupLama['pembayaran_kelompok'] as List) {
        (item as Map<String, dynamic>).remove('keterangan');
      }
      await helper.pulihkanDataCadangan(jsonEncode(backupLama));
      expect(
        (await helper.ambilSemuaPembayaranKelompok()).every(
          (item) => item['keterangan'] == 'Pembayaran',
        ),
        isTrue,
      );
      await helper.pulihkanDataCadangan(backup);
      expect(
        (await helper.ambilSemuaPembayaranKelompok()).singleWhere(
          (item) => item['jenis'] == 'piutang',
        )['keterangan'],
        'Bayar cicilan sekolah',
      );
      await helper.ubahNamaOrangTagihan('Cici', 'Citra');
      final credit = (await helper.ambilSemuaPembayaranKelompok()).singleWhere(
        (item) => item['nama_kunci'] == 'citra',
      );
      expect(credit['siklus_tagihan'], 0);
      expect(credit['nominal'], 60);
      await helper.hapusPembayaranKelompok(credit['id'] as int);
      expect(
        (await helper.ambilSemuaPembayaranKelompok()).where(
          (item) => item['nama_kunci'] == 'citra',
        ),
        isEmpty,
      );

      await db.close();
      final reopened = await databaseFactory.openDatabase(
        path.join(directory.path, 'keuangan_pribadi.db'),
      );
      try {
        expect(await reopened.query('angsuran'), isEmpty);
        expect(await reopened.query('pembayaran_kelompok'), hasLength(2));
        expect(
          (await reopened.query(
            'transaksi',
            where: 'id = ?',
            whereArgs: [addedDebt['id']],
          )).single['nominal'],
          60,
        );
      } finally {
        await reopened.close();
      }
    },
  );
}
