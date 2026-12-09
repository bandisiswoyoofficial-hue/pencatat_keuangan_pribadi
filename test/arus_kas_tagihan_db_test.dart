import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:pencatat_keuangan_pribadi/services/db_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test('migration, linked cash flows, reversals and backups are atomic', () async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final directory = await Directory.systemTemp.createTemp(
      'arus_kas_tagihan_',
    );
    await databaseFactory.setDatabasesPath(directory.path);
    final old = await databaseFactory.openDatabase(
      path.join(directory.path, 'keuangan_pribadi.db'),
      options: OpenDatabaseOptions(
        version: 16,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE rekening (
              id INTEGER PRIMARY KEY, nama TEXT NOT NULL,
              saldo_awal INTEGER NOT NULL DEFAULT 0, dibuat_pada TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE transaksi (
              id INTEGER PRIMARY KEY AUTOINCREMENT, judul TEXT, nominal INTEGER,
              jenis TEXT, rekening_id INTEGER REFERENCES rekening(id),
              kategori TEXT, kategori_ikon TEXT, nama_orang TEXT, nomor_hp TEXT,
              tanggal TEXT, dibuat_pada TEXT, lunas INTEGER,
              ditandai_lunas INTEGER NOT NULL DEFAULT 0, ditandai_lunas_pada TEXT,
              uang_muka INTEGER NOT NULL DEFAULT 0, bunga_cicilan INTEGER NOT NULL DEFAULT 0,
              siklus_tagihan INTEGER NOT NULL DEFAULT 0
            )
          ''');
          await db.execute('''
            CREATE TABLE angsuran (
              id INTEGER PRIMARY KEY AUTOINCREMENT, transaksi_id INTEGER NOT NULL,
              nominal INTEGER NOT NULL, tanggal TEXT NOT NULL,
              keterangan TEXT NOT NULL DEFAULT '', gunakan_nomor_urut INTEGER NOT NULL DEFAULT 1,
              dibuat_pada TEXT, arus_pembayaran_id INTEGER,
              FOREIGN KEY(transaksi_id) REFERENCES transaksi(id) ON DELETE CASCADE
            )
          ''');
          await db.execute('''
            CREATE TABLE jadwal_angsuran (
              id INTEGER PRIMARY KEY AUTOINCREMENT, transaksi_id INTEGER NOT NULL,
              nomor INTEGER NOT NULL, nominal INTEGER NOT NULL, tanggal_jatuh_tempo TEXT NOT NULL,
              angsuran_id INTEGER UNIQUE,
              FOREIGN KEY(transaksi_id) REFERENCES transaksi(id) ON DELETE CASCADE,
              FOREIGN KEY(angsuran_id) REFERENCES angsuran(id) ON DELETE SET NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE pembayaran_kelompok (
              id INTEGER PRIMARY KEY AUTOINCREMENT, nama_kunci TEXT NOT NULL,
              jenis TEXT NOT NULL, siklus_tagihan INTEGER NOT NULL,
              nominal INTEGER NOT NULL, tanggal TEXT NOT NULL, dibuat_pada TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE transfer (
              id INTEGER PRIMARY KEY, rekening_asal_id INTEGER NOT NULL,
              rekening_tujuan_id INTEGER NOT NULL, nominal INTEGER NOT NULL,
              tanggal TEXT NOT NULL, keterangan TEXT NOT NULL
            )
          ''');
          await db.execute(
            'CREATE TABLE sumber_notifikasi (notification_id TEXT PRIMARY KEY)',
          );
          await db.insert('rekening', {
            'id': 1,
            'nama': 'Kas',
            'saldo_awal': 1000,
            'dibuat_pada': '2026-01-01',
          });
          await db.insert('transaksi', {
            'id': 1,
            'judul': 'Lama',
            'nama_orang': 'Lama',
            'nominal': 20,
            'jenis': 'hutang',
            'tanggal': '2026-01-01',
            'dibuat_pada': '2026-01-01T00:00:00Z',
            'lunas': 0,
          });
          await db.insert('pembayaran_kelompok', {
            'nama_kunci': 'lama',
            'jenis': 'hutang',
            'siklus_tagihan': 0,
            'nominal': 10,
            'tanggal': '2026-01-01',
            'dibuat_pada': '2026-01-01T00:00:00Z',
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

    Future<int> saldo() async =>
        (await helper.ambilSemuaRekening()).single['saldo'] as int;
    Future<List<Map<String, Object?>>> kas() =>
        db.query('transaksi', where: 'is_arus_kas_hutang = 1', orderBy: 'id');
    expect(await saldo(), 1000);
    expect((await db.query('transaksi')).single['pengaruhi_saldo'], 0);
    final pembayaranLama = await db.query('pembayaran_kelompok');
    expect(pembayaranLama.single['keterangan'], 'Pembayaran');
    await db.delete(
      'pembayaran_kelompok',
      where: 'id = ?',
      whereArgs: [pembayaranLama.single['id']],
    );

    final legacy =
        jsonDecode(await helper.buatDataCadangan()) as Map<String, dynamic>;
    legacy['versi'] = 2;
    for (final name in ['transaksi', 'angsuran', 'pembayaran_kelompok']) {
      for (final item in legacy[name] as List) {
        item.remove('pengaruhi_saldo');
        if (name != 'transaksi') item.remove('rekening_id');
        item.remove('is_arus_kas_hutang');
        item.remove('sumber_hutang_id');
        item.remove('sumber_angsuran_id');
        item.remove('sumber_pembayaran_id');
      }
    }

    Future<int> tambah(
      String jenis,
      String nama,
      int nominal,
      int pengaruh, {
      List<Map<String, dynamic>>? jadwal,
    }) => helper.tambahTransaksi({
      'judul': 'Pinjaman $nama',
      'nama_orang': nama,
      'nominal': nominal,
      'jenis': jenis,
      'tanggal': '2026-02-01',
      'lunas': 0,
      'pengaruhi_saldo': pengaruh,
      'rekening_id': pengaruh == 1 ? 1 : null,
      'jadwal_angsuran': jadwal,
    });
    final hutang = await tambah('hutang', 'Andi', 100, 1);
    await tambah('hutang', 'Andi', 80, 0);
    final piutang = await tambah('piutang', 'Budi', 200, 1);
    expect(await saldo(), 900);
    expect(await kas(), hasLength(2));
    expect(
      (await kas()).singleWhere(
        (item) => item['sumber_hutang_id'] == hutang,
      )['kategori'],
      'Hutang',
    );
    expect(
      (await kas()).singleWhere(
        (item) => item['sumber_hutang_id'] == piutang,
      )['kategori'],
      'Piutang',
    );
    expect(
      (await helper.ambilTransaksiDashboard()).where(
        (item) => item['is_arus_kas_hutang'] == 1,
      ),
      isEmpty,
    );

    await helper.catatArusTagihan(
      namaOrang: 'Andi',
      jenis: 'hutang',
      terima: false,
      nominal: 30,
      tanggal: '2026-02-02',
      keterangan: '',
      pengaruhiSaldo: 1,
      rekeningId: 1,
    );
    await helper.catatArusTagihan(
      namaOrang: 'Budi',
      jenis: 'piutang',
      terima: true,
      nominal: 50,
      tanggal: '2026-02-02',
      keterangan: '',
      pengaruhiSaldo: 1,
      rekeningId: 1,
    );
    expect(await saldo(), 920);
    final kasPembayaran = (await kas())
        .where((item) => item['sumber_pembayaran_id'] != null)
        .toList();
    expect(kasPembayaran, hasLength(2));
    expect(kasPembayaran.map((item) => item['kategori']), [
      'Hutang',
      'Piutang',
    ]);
    final pembayaranAndi = (await db.query(
      'pembayaran_kelompok',
      where: 'nama_kunci = ?',
      whereArgs: ['andi'],
    )).single;
    await db.update(
      'pembayaran_kelompok',
      {
        'dibuat_pada': DateTime.now()
            .toUtc()
            .subtract(const Duration(days: 2))
            .toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [pembayaranAndi['id']],
    );
    await expectLater(
      helper.hapusPembayaranKelompok(pembayaranAndi['id'] as int),
      throwsStateError,
    );
    expect(await saldo(), 920);
    await db.update(
      'pembayaran_kelompok',
      {'dibuat_pada': pembayaranAndi['dibuat_pada']},
      where: 'id = ?',
      whereArgs: [pembayaranAndi['id']],
    );
    final pembayaranBudi = (await db.query(
      'pembayaran_kelompok',
      where: 'nama_kunci = ?',
      whereArgs: ['budi'],
    )).single;
    await helper.hapusPembayaranKelompok(pembayaranBudi['id'] as int);
    expect(await saldo(), 870);
    await helper.catatArusTagihan(
      namaOrang: 'Budi',
      jenis: 'piutang',
      terima: true,
      nominal: 50,
      tanggal: '2026-02-02',
      keterangan: '',
      pengaruhiSaldo: 1,
      rekeningId: 1,
    );
    await helper.catatArusTagihan(
      namaOrang: 'Lama',
      jenis: 'hutang',
      terima: true,
      nominal: 10,
      tanggal: '2026-02-02',
      keterangan: 'Tambahan',
      pengaruhiSaldo: 1,
      rekeningId: 1,
    );
    expect(await saldo(), 930);
    await helper.catatArusTagihan(
      namaOrang: 'Lama',
      jenis: 'hutang',
      terima: false,
      nominal: 3,
      tanggal: '2026-02-02',
      keterangan: '',
      pengaruhiSaldo: 1,
      rekeningId: 1,
    );
    expect(await saldo(), 927);
    await helper.hapusSiklusTagihan('Lama', 'hutang', 0);
    expect(await saldo(), 920);
    final scheduled = await tambah(
      'hutang',
      'Cici',
      120,
      1,
      jadwal: [
        {'nominal': 40, 'tanggal_jatuh_tempo': '2026-03-01'},
        {'nominal': 80, 'tanggal_jatuh_tempo': '2026-04-01'},
      ],
    );
    final jadwal = (await helper.ambilSemuaJadwalAngsuran()).first;
    await helper.aturJadwalAngsuran(
      transaksiId: scheduled,
      jadwalId: jadwal['id'] as int,
      sudahDibayar: true,
      pengaruhiSaldo: 1,
      rekeningId: 1,
    );
    await helper.aturJadwalAngsuran(
      transaksiId: scheduled,
      jadwalId: jadwal['id'] as int,
      sudahDibayar: true,
      pengaruhiSaldo: 1,
      rekeningId: 1,
    );
    expect(await saldo(), 1000);
    expect(await helper.ambilAngsuran(scheduled), hasLength(1));
    final cicilan = (await helper.ambilAngsuran(scheduled)).single;
    await helper.ubahAngsuran(
      transaksiId: scheduled,
      angsuranId: cicilan['id'] as int,
      nominal: 50,
      tanggal: '2026-02-03',
    );
    expect(await saldo(), 990);
    expect(
      (await kas()).singleWhere(
        (item) => item['sumber_angsuran_id'] == cicilan['id'],
      )['kategori'],
      'Hutang',
    );
    await helper.aturJadwalAngsuran(
      transaksiId: scheduled,
      jadwalId: jadwal['id'] as int,
      sudahDibayar: false,
    );
    expect(await saldo(), 1040);
    final dp = await helper.tambahAngsuran(
      transaksiId: scheduled,
      nominal: 10,
      tanggal: '2026-02-03',
      keterangan: 'DP',
      pengaruhiSaldo: 1,
      rekeningId: 1,
    );
    expect(await saldo(), 1030);
    await helper.hapusAngsuran(transaksiId: scheduled, angsuranId: dp);
    expect(await saldo(), 1040);
    await expectLater(
      tambah(
        'hutang',
        'Gagal',
        50,
        1,
        jadwal: [
          {'nominal': 50, 'tanggal_jatuh_tempo': 'tidak-valid'},
        ],
      ),
      throwsArgumentError,
    );
    await expectLater(
      helper.hapusTransaksi((await kas()).first['id'] as int),
      throwsStateError,
    );
    final jumlahSebelum = (await db.query('transaksi')).length;
    await db.execute('''
      CREATE TRIGGER gagal_kas BEFORE INSERT ON transaksi
      WHEN NEW.is_arus_kas_hutang = 1
      BEGIN SELECT RAISE(ABORT, 'forced failure'); END
    ''');
    try {
      await expectLater(
        tambah('piutang', 'Gagal', 25, 1),
        throwsA(isA<DatabaseException>()),
      );
    } finally {
      await db.execute('DROP TRIGGER gagal_kas');
    }
    expect((await db.query('transaksi')).length, jumlahSebelum);
    expect(await saldo(), 1040);

    final dpAktif = await helper.tambahAngsuran(
      transaksiId: scheduled,
      nominal: 10,
      tanggal: '2026-02-03',
      keterangan: 'DP',
      pengaruhiSaldo: 1,
      rekeningId: 1,
    );
    final backup = await helper.buatDataCadangan();
    await helper.pulihkanDataCadangan(backup);
    expect(await saldo(), 1030);
    final backupV5Lama = jsonDecode(backup) as Map<String, dynamic>;
    for (final item in backupV5Lama['transaksi'] as List) {
      if (item['is_arus_kas_hutang'] == 1) {
        item['kategori'] = 'Hutang/Piutang';
      }
    }
    await helper.pulihkanDataCadangan(jsonEncode(backupV5Lama));
    expect(
      (await kas()).singleWhere(
        (item) => item['sumber_hutang_id'] == piutang,
      )['kategori'],
      'Piutang',
    );
    final backupLama = jsonDecode(backup) as Map<String, dynamic>;
    backupLama['versi'] = 4;
    for (final item in backupLama['transaksi'] as List) {
      if (item['is_arus_kas_hutang'] == 1) {
        item['kategori'] = null;
        item['kategori_ikon'] = null;
      }
    }
    await helper.pulihkanDataCadangan(jsonEncode(backupLama));
    final kasDipulihkan = await kas();
    expect(
      kasDipulihkan.singleWhere(
        (item) => item['sumber_hutang_id'] == hutang,
      )['kategori'],
      'Hutang',
    );
    expect(
      kasDipulihkan.singleWhere(
        (item) => item['sumber_hutang_id'] == piutang,
      )['kategori'],
      'Piutang',
    );
    expect(
      kasDipulihkan
          .where((item) => item['sumber_pembayaran_id'] != null)
          .map((item) => item['kategori']),
      ['Hutang', 'Piutang'],
    );
    expect(
      kasDipulihkan.singleWhere(
        (item) => item['sumber_angsuran_id'] == dpAktif,
      )['kategori'],
      'Hutang',
    );
    expect(
      await db.query(
        'kategori_buatan',
        where: 'kunci = ?',
        whereArgs: [kunciKategori('Hutang')],
      ),
      isEmpty,
    );
    final denganKategoriBuatan = jsonDecode(backup) as Map<String, dynamic>;
    (denganKategoriBuatan['kategori_buatan'] as List).add({
      'kunci': kunciKategori('Hutang'),
      'nama': 'Hutang',
      'ikon': 'category',
    });
    (denganKategoriBuatan['transaksi'] as List).add({
      'id': 1000000,
      'judul': 'Manual',
      'nominal': 1,
      'jenis': 'pengeluaran',
      'tanggal': '2026-02-01',
      'rekening_id': 1,
      'kategori': 'Hutang',
      'kategori_ikon': 'category',
      'is_arus_kas_hutang': 0,
    });
    await helper.pulihkanDataCadangan(jsonEncode(denganKategoriBuatan));
    expect(
      await db.query(
        'kategori_buatan',
        where: 'kunci = ?',
        whereArgs: [kunciKategori('Hutang')],
      ),
      hasLength(1),
    );
    final manual = (await db.query(
      'transaksi',
      where: 'id = ?',
      whereArgs: [1000000],
    )).single;
    expect(manual['kategori'], 'Hutang');
    expect(manual['kategori_ikon'], 'category');
    await helper.pulihkanDataCadangan(backup);
    final invalid = jsonDecode(backup) as Map<String, dynamic>;
    final transactions = invalid['transaksi'] as List;
    final generated = transactions.firstWhere(
      (row) => row['is_arus_kas_hutang'] == 1,
    );
    generated['nominal'] = 9999;
    await expectLater(
      helper.pulihkanDataCadangan(jsonEncode(invalid)),
      throwsFormatException,
    );
    expect(await saldo(), 1030);
    await helper.hapusAngsuran(transaksiId: scheduled, angsuranId: dpAktif);
    expect(await saldo(), 1040);

    await helper.ubahTransaksi(hutang, {
      'judul': 'Pinjaman Andi',
      'nama_orang': 'Andi',
      'nominal': 120,
      'jenis': 'hutang',
      'tanggal': '2026-02-01',
    });
    expect(await saldo(), 1060);
    expect(
      (await kas()).singleWhere(
        (item) => item['sumber_hutang_id'] == hutang,
      )['kategori'],
      'Hutang',
    );
    await helper.ubahTransaksi(hutang, {
      'judul': 'Belanja',
      'nominal': 120,
      'jenis': 'pengeluaran',
      'rekening_id': 1,
      'tanggal': '2026-02-01',
    });
    expect(await saldo(), 820);
    await helper.hapusSiklusTagihan('Andi', 'hutang', 0);
    expect(await saldo(), 850);
    await helper.hapusTransaksi(scheduled);
    expect(await saldo(), 730);
    await helper.hapusSiklusTagihan('Budi', 'piutang', 0);
    expect(await saldo(), 880);
    final kasBiasa = await helper.tambahTransaksi({
      'judul': 'Kas',
      'nominal': 70,
      'jenis': 'pemasukan',
      'rekening_id': 1,
      'tanggal': '2026-02-01',
      'lunas': 0,
    });
    expect(await saldo(), 950);
    await helper.ubahTransaksi(kasBiasa, {
      'judul': 'Piutang',
      'nama_orang': 'Dina',
      'nominal': 70,
      'jenis': 'piutang',
      'rekening_id': 1,
      'pengaruhi_saldo': 1,
      'tanggal': '2026-02-01',
    });
    expect(await saldo(), 810);
    await helper.ubahTransaksi(kasBiasa, {
      'judul': 'Hutang',
      'nama_orang': 'Dina',
      'nominal': 70,
      'jenis': 'hutang',
      'rekening_id': 1,
      'pengaruhi_saldo': 1,
      'tanggal': '2026-02-01',
    });
    expect(
      (await kas()).singleWhere(
        (item) => item['sumber_hutang_id'] == kasBiasa,
      )['kategori'],
      'Hutang',
    );
    await helper.ubahTransaksi(kasBiasa, {
      'judul': 'Piutang',
      'nama_orang': 'Dina',
      'nominal': 70,
      'jenis': 'piutang',
      'rekening_id': 1,
      'pengaruhi_saldo': 1,
      'tanggal': '2026-02-01',
    });
    expect(
      (await kas()).singleWhere(
        (item) => item['sumber_hutang_id'] == kasBiasa,
      )['kategori'],
      'Piutang',
    );
    await helper.ubahTransaksi(kasBiasa, {
      'judul': 'Piutang',
      'nama_orang': 'Dina',
      'nominal': 70,
      'jenis': 'piutang',
      'pengaruhi_saldo': 0,
      'tanggal': '2026-02-01',
    });
    expect(await saldo(), 880);
    await helper.pulihkanDataCadangan(jsonEncode(legacy));
    expect(await saldo(), 1000);
    expect(await kas(), isEmpty);
    expect((await db.query('transaksi')).single['pengaruhi_saldo'], 0);

    final bank = await helper.tambahRekening('Bank', saldoAwal: 500);
    Future<int> saldoBank() async =>
        (await helper.ambilSemuaRekening()).singleWhere(
              (item) => item['id'] == bank,
            )['saldo']
            as int;
    Map<String, dynamic> dataDp(String jenis, int pengaruh) => {
      'judul': 'Cicilan $jenis',
      'nama_orang': 'DP $jenis',
      'jenis': jenis,
      'nominal': 100,
      'uang_muka': 20,
      'bunga_cicilan': 0,
      'tanggal': '2026-02-01',
      'lunas': 0,
      'pengaruhi_saldo': pengaruh,
      'rekening_id': pengaruh == 1 ? bank : null,
      'catat_uang_muka': true,
      'jadwal_angsuran': [
        {'nominal': 40, 'tanggal_jatuh_tempo': '2026-03-01'},
        {'nominal': 40, 'tanggal_jatuh_tempo': '2026-04-01'},
      ],
    };
    final denganDp = await helper.tambahTransaksi(dataDp('hutang', 1));
    expect(await saldoBank(), 580);
    final dpTersimpan = (await helper.ambilAngsuran(denganDp)).single;
    expect(dpTersimpan['nominal'], 20);
    expect(dpTersimpan['keterangan'], 'DP');
    expect(dpTersimpan['pengaruhi_saldo'], 1);
    expect(dpTersimpan['rekening_id'], bank);
    expect(
      (await helper.ambilSemuaTransaksi()).singleWhere(
        (item) => item['id'] == denganDp,
      )['total_terbayar'],
      20,
    );
    expect(
      (await helper.ambilSemuaJadwalAngsuran()).where(
        (item) => item['transaksi_id'] == denganDp,
      ),
      hasLength(2),
    );
    final piutangDenganDp = await helper.tambahTransaksi(dataDp('piutang', 1));
    final dpPiutang = (await helper.ambilAngsuran(piutangDenganDp)).single;
    expect(
      (await kas()).singleWhere(
        (item) => item['sumber_angsuran_id'] == dpPiutang['id'],
      )['kategori'],
      'Piutang',
    );
    expect(await saldoBank(), 500);
    final tanpaPengaruh = await helper.tambahTransaksi(dataDp('hutang', 0));
    expect((await helper.ambilAngsuran(tanpaPengaruh)).single['nominal'], 20);
    expect(await saldoBank(), 500);
    expect(await kas(), hasLength(4));
    final backupDp = await helper.buatDataCadangan();
    await helper.pulihkanDataCadangan(backupDp);
    expect(await saldoBank(), 500);
    expect((await helper.ambilAngsuran(denganDp)).single['nominal'], 20);

    final sebelumGagal = (await db.query('transaksi')).length;
    final cicilanSebelumGagal = (await db.query('angsuran')).length;
    final jadwalSebelumGagal = (await db.query('jadwal_angsuran')).length;
    await db.execute('''
      CREATE TRIGGER gagal_dp BEFORE INSERT ON transaksi
      WHEN NEW.sumber_angsuran_id IS NOT NULL
      BEGIN SELECT RAISE(ABORT, 'forced failure'); END
    ''');
    try {
      await expectLater(
        helper.tambahTransaksi(dataDp('hutang', 1)),
        throwsA(isA<DatabaseException>()),
      );
    } finally {
      await db.execute('DROP TRIGGER gagal_dp');
    }
    expect((await db.query('transaksi')).length, sebelumGagal);
    expect((await db.query('angsuran')).length, cicilanSebelumGagal);
    expect((await db.query('jadwal_angsuran')).length, jadwalSebelumGagal);
    expect(await saldoBank(), 500);
  });
}
