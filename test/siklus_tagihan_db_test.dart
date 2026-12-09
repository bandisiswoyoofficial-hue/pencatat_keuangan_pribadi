import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:pencatat_keuangan_pribadi/services/db_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test(
    'cycles preserve old paid records, isolate new payments and backups',
    () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final directory = await Directory.systemTemp.createTemp(
        'siklus_tagihan_',
      );
      await databaseFactory.setDatabasesPath(directory.path);
      final filename = path.join(directory.path, 'keuangan_pribadi.db');
      final old = await databaseFactory.openDatabase(
        filename,
        options: OpenDatabaseOptions(
          version: 13,
          onCreate: (db, _) async {
            await db.execute('''
            CREATE TABLE transaksi (
              id INTEGER PRIMARY KEY AUTOINCREMENT, judul TEXT,
              nominal INTEGER, jenis TEXT, rekening_id INTEGER, kategori TEXT,
              kategori_ikon TEXT, nama_orang TEXT, nomor_hp TEXT, tanggal TEXT,
              dibuat_pada TEXT, lunas INTEGER,
              ditandai_lunas INTEGER NOT NULL DEFAULT 0,
              ditandai_lunas_pada TEXT, uang_muka INTEGER NOT NULL DEFAULT 0,
              bunga_cicilan INTEGER NOT NULL DEFAULT 0
            )
          ''');
            await db.execute('''
            CREATE TABLE angsuran (
              id INTEGER PRIMARY KEY AUTOINCREMENT, transaksi_id INTEGER NOT NULL,
              nominal INTEGER NOT NULL, tanggal TEXT NOT NULL,
              keterangan TEXT NOT NULL DEFAULT '',
              gunakan_nomor_urut INTEGER NOT NULL DEFAULT 1,
              FOREIGN KEY(transaksi_id) REFERENCES transaksi(id) ON DELETE CASCADE
            )
          ''');
            await db.execute('''
            CREATE TABLE jadwal_angsuran (
              id INTEGER PRIMARY KEY AUTOINCREMENT, transaksi_id INTEGER NOT NULL,
              nomor INTEGER NOT NULL, nominal INTEGER NOT NULL,
              tanggal_jatuh_tempo TEXT NOT NULL, angsuran_id INTEGER,
              FOREIGN KEY(transaksi_id) REFERENCES transaksi(id) ON DELETE CASCADE
            )
          ''');
            await db.execute('''
            CREATE TABLE rekening (
              id INTEGER PRIMARY KEY, nama TEXT NOT NULL,
              saldo_awal INTEGER NOT NULL DEFAULT 0, dibuat_pada TEXT NOT NULL
            )
          ''');
            await db.execute('''
            CREATE TABLE transfer (
              id INTEGER PRIMARY KEY, rekening_asal_id INTEGER,
              rekening_tujuan_id INTEGER, nominal INTEGER, tanggal TEXT,
              keterangan TEXT
            )
          ''');
            await db.insert('rekening', {
              'id': 1,
              'nama': 'Kas',
              'dibuat_pada': '2026-01-01',
            });
            for (final item in [
              {
                'id': 1,
                'nama_orang': 'Budi',
                'jenis': 'piutang',
                'nominal': 100,
                'lunas': 1,
              },
              {
                'id': 2,
                'nama_orang': ' BUDI ',
                'jenis': 'piutang',
                'nominal': 80,
                'lunas': 0,
              },
              {
                'id': 3,
                'nama_orang': 'Budi',
                'jenis': 'hutang',
                'nominal': 30,
                'lunas': 0,
              },
            ]) {
              await db.insert('transaksi', {
                ...item,
                'judul': 'Lama',
                'tanggal': '2026-01-01',
              });
            }
            await db.insert('angsuran', {
              'transaksi_id': 1,
              'nominal': 100,
              'tanggal': '2026-01-02',
            });
          },
        ),
      );
      await old.close();

      final helper = DBHelper();
      final db = await helper.database;
      addTearDown(() async {
        if (db.isOpen) await db.close();
        await directory.delete(recursive: true);
      });

      Future<Map<String, dynamic>> row(int id) async =>
          (await helper.ambilSemuaTransaksi()).singleWhere(
            (item) => item['id'] == id,
          );
      expect((await row(1))['siklus_tagihan'], 0);
      expect((await row(2))['siklus_tagihan'], 1);
      expect((await row(3))['siklus_tagihan'], 0);

      Future<void> bayar(int jumlah, int siklus) => helper.catatArusTagihan(
        namaOrang: 'budi',
        jenis: 'piutang',
        terima: true,
        nominal: jumlah,
        tanggal: '2026-02-01',
        keterangan: '',
        siklusTagihan: siklus,
      );
      await expectLater(bayar(1, 0), throwsStateError);
      await bayar(80, 1);
      await helper.catatArusTagihan(
        namaOrang: 'Budi',
        jenis: 'piutang',
        terima: false,
        nominal: 60,
        tanggal: '2026-03-01',
        keterangan: 'Baru',
        siklusTagihan: 1,
      );
      final added = (await helper.ambilSemuaTransaksi()).singleWhere(
        (item) => item['judul'] == 'Baru',
      );
      expect(added['siklus_tagihan'], 2);
      await expectLater(bayar(1, 1), throwsStateError);
      await bayar(20, 2);
      expect((await row(1))['total_terbayar'], 100);
      expect((await row(2))['total_terbayar'], 0);
      expect((await row(added['id'] as int))['total_terbayar'], 0);
      expect(await helper.ambilSemuaPembayaranKelompok(), hasLength(2));
      final another = await helper.tambahTransaksi({
        'judul': 'Tambahan',
        'nama_orang': 'Budi',
        'jenis': 'piutang',
        'nominal': 10,
        'tanggal': '2026-03-02',
        'lunas': 0,
      });
      expect((await row(another))['siklus_tagihan'], 2);
      final backup = await helper.buatDataCadangan();
      await helper.pulihkanDataCadangan(backup);
      expect((await row(added['id'] as int))['siklus_tagihan'], 2);
      expect(await helper.hapusSiklusTagihan(' BUDI ', 'piutang', 1), 1);
      expect((await row(1))['total_terbayar'], 100);
      expect((await row(added['id'] as int))['total_terbayar'], 0);
      expect(await helper.ambilSemuaPembayaranKelompok(), hasLength(1));
      expect((await row(3))['jenis'], 'hutang');

      final legacy = jsonDecode(backup) as Map<String, dynamic>;
      legacy['versi'] = 1;
      legacy.remove('pembayaran_kelompok');
      for (final item in legacy['transaksi'] as List) {
        (item as Map<String, dynamic>).remove('siklus_tagihan');
      }
      await helper.pulihkanDataCadangan(jsonEncode(legacy));
      expect((await row(1))['siklus_tagihan'], 0);
      expect((await row(2))['siklus_tagihan'], 1);
      expect((await row(added['id'] as int))['siklus_tagihan'], 1);

      Future<int> tambahSari(String judul, {int? siklus}) =>
          helper.tambahTransaksi({
            'judul': judul,
            'nama_orang': 'Sari',
            'jenis': 'hutang',
            'nominal': 100,
            'tanggal': '2026-03-01',
            'lunas': 0,
            'jadwal_angsuran': [
              {'nominal': 50, 'tanggal_jatuh_tempo': '2026-04-01'},
              {'nominal': 50, 'tanggal_jatuh_tempo': '2026-05-01'},
            ],
          }, siklusTagihan: siklus);
      Future<void> tandai(int id, bool lunas) async {
        await helper.aturTagihanDitandaiLunas(
          transaksiId: id,
          ditandaiLunas: lunas,
        );
      }

      final lama = await tambahSari('Sari lama');
      await tandai(lama, true);
      final baru = await tambahSari('Sari baru');
      expect((await row(baru))['siklus_tagihan'], 1);
      await tandai(lama, false);
      final padaLama = await tambahSari('Sari tambahan', siklus: 0);
      expect((await row(padaLama))['siklus_tagihan'], 0);
      expect(
        (await helper.ambilSemuaJadwalAngsuran()).where(
          (item) => item['transaksi_id'] == padaLama,
        ),
        hasLength(2),
      );
      await tandai(lama, true);
      await tandai(padaLama, true);
      final padaAktif = await tambahSari('Sari aktif', siklus: 0);
      expect((await row(padaAktif))['siklus_tagihan'], 1);
      await tandai(baru, true);
      await tandai(padaAktif, true);
      final siklusBaru = await tambahSari('Sari siklus baru', siklus: 0);
      expect((await row(siklusBaru))['siklus_tagihan'], 2);
    },
  );
}
