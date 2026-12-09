import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pencatat_keuangan_pribadi/services/db_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test('penjualan, katalog, piutang, saldo dan cadangan atomik', () async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final direktori = await Directory.systemTemp.createTemp('toko_db_');
    await databaseFactory.setDatabasesPath(direktori.path);
    final helper = DBHelper();
    final db = await helper.database;
    addTearDown(() async {
      await db.close();
      await direktori.delete(recursive: true);
    });

    expect(await db.getVersion(), 26);
    final idProduk = await helper.simpanProdukJualan(
      nama: ' Pulsa ',
      hargaModal: 50,
      hargaJual: 70,
    );
    expect(
      await helper.simpanProdukJualan(
        nama: 'PULSA',
        hargaModal: 60,
        hargaJual: 80,
      ),
      idProduk,
    );
    expect(
      (await helper.ambilSemuaProdukJualan()).single['harga_jual_default'],
      80,
    );
    expect(await helper.databaseKosongUntukPemulihan(), isFalse);
    await expectLater(
      helper.pulihkanDataCadangan(
        await helper.buatDataCadangan(),
        hanyaJikaKosong: true,
      ),
      throwsStateError,
    );
    await helper.ubahSaldoAwalRekening(1, 1000);
    final tujuan = await helper.tambahRekening('Bank');
    await helper.ubahProdukJualan(
      id: idProduk,
      nama: 'Pulsa',
      hargaModal: 50,
      hargaJual: 75,
    );

    final tunai = await helper.simpanPenjualan(
      produk: 'Pulsa',
      hargaModal: 100,
      hargaJual: 150,
      rekeningModalId: 1,
      rekeningTujuanId: tujuan,
      statusLunas: true,
      tanggal: '2026-01-01',
    );
    final kasbon = await helper.simpanPenjualan(
      produk: 'Token',
      hargaModal: 200,
      hargaJual: 250,
      rekeningModalId: 1,
      namaPembeli: 'Budi',
      statusLunas: false,
      tanggal: '2026-01-01',
      simpanKeKatalog: false,
    );
    expect((await helper.ambilPenjualan(tunai))?['produk'], 'Pulsa');
    expect((await helper.ambilPenjualan(kasbon))?['produk'], 'Token');
    expect(await helper.ambilPenjualan(-1), isNull);
    expect(await helper.ambilSemuaProdukJualan(), hasLength(1));
    expect(
      (await helper.ambilSemuaProdukJualan()).single['harga_jual_default'],
      150,
    );
    final tagihan = (await helper.ambilSemuaTransaksi()).single;
    expect(tagihan['pengaruhi_saldo'], 0);
    expect(tagihan['jenis'], 'piutang');
    await helper.ubahNamaOrangTagihan('Budi', 'Bima');
    expect((await helper.ambilSemuaPenjualan()).first['nama_pembeli'], 'Bima');
    await helper.ubahNamaOrangTagihan('Bima', 'Budi');
    expect((await helper.ambilSemuaRekening()).map((e) => e['saldo']), [
      700,
      150,
    ]);
    await expectLater(helper.hapusRekening(tujuan), throwsStateError);
    await expectLater(
      helper.hapusTransaksi(tagihan['id'] as int),
      throwsStateError,
    );
    await expectLater(
      helper.ubahTransaksi(tagihan['id'] as int, {}),
      throwsStateError,
    );

    await expectLater(
      helper.pindahkanSaldo(
        rekeningAsalId: 1,
        rekeningTujuanId: tujuan,
        nominal: 701,
        tanggal: '2026-01-01',
        keterangan: 'Transfer',
      ),
      throwsStateError,
    );
    await db.execute(
      "CREATE TRIGGER gagal_katalog BEFORE INSERT ON produk_jualan BEGIN SELECT RAISE(ABORT, 'gagal'); END",
    );
    await expectLater(
      helper.simpanPenjualan(
        produk: 'Gagal',
        hargaModal: 1,
        hargaJual: 2,
        rekeningModalId: 1,
        namaPembeli: 'Budi',
        statusLunas: false,
        tanggal: '2026-01-01',
      ),
      throwsA(isA<DatabaseException>()),
    );
    await db.execute('DROP TRIGGER gagal_katalog');
    expect(await helper.ambilSemuaPenjualan(), hasLength(2));
    expect(await helper.ambilSemuaTransaksi(), hasLength(1));

    final cadangan =
        jsonDecode(await helper.buatDataCadangan()) as Map<String, dynamic>;
    expect(cadangan['versi'], 8);
    expect(cadangan['penjualan'], hasLength(2));
    expect(cadangan['produk_jualan'], hasLength(1));
    await helper.pulihkanDataCadangan(jsonEncode(cadangan));
    expect((await helper.ambilSemuaRekening()).map((e) => e['saldo']), [
      700,
      150,
    ]);
    expect(await helper.databaseKosongUntukPemulihan(), isFalse);
    final rusak = jsonDecode(jsonEncode(cadangan)) as Map<String, dynamic>;
    rusak['penjualan'][0]['rekening_modal_id'] = 999;
    await expectLater(
      helper.pulihkanDataCadangan(jsonEncode(rusak)),
      throwsFormatException,
    );
    expect(await helper.ambilSemuaPenjualan(), hasLength(2));
    for (final ubah in <void Function(Map<String, dynamic>)>[
      (data) => data.remove('produk_jualan'),
      (data) => data['produk_jualan'][0]['nama_kunci'] = 'salah',
      (data) => data['penjualan'][1]['piutang_transaksi_id'] = 999,
      (data) => data['transaksi'][0]['nama_orang'] = null,
    ]) {
      final invalid = jsonDecode(jsonEncode(cadangan)) as Map<String, dynamic>;
      ubah(invalid);
      await expectLater(
        helper.pulihkanDataCadangan(jsonEncode(invalid)),
        throwsFormatException,
      );
    }

    await db.execute(
      "CREATE TRIGGER gagal_restore BEFORE INSERT ON penjualan BEGIN SELECT RAISE(ABORT, 'gagal'); END",
    );
    await expectLater(
      helper.pulihkanDataCadangan(jsonEncode(cadangan)),
      throwsA(isA<DatabaseException>()),
    );
    await db.execute('DROP TRIGGER gagal_restore');
    expect(await helper.ambilSemuaPenjualan(), hasLength(2));

    final idDiubah = await helper.simpanPenjualan(
      id: kasbon,
      produk: 'Token baru',
      hargaModal: 220,
      hargaJual: 270,
      rekeningModalId: 1,
      namaPembeli: 'Budi',
      statusLunas: false,
      tanggal: '2026-01-03',
      simpanKeKatalog: false,
    );
    expect(idDiubah, kasbon);
    expect((await helper.ambilPenjualan(idDiubah))?['produk'], 'Token baru');
    final diubah = (await helper.ambilSemuaTransaksi()).single;
    expect(diubah['id'], tagihan['id']);
    expect(diubah['nominal'], 270);
    expect((await helper.ambilSemuaRekening()).map((e) => e['saldo']), [
      680,
      150,
    ]);
    await db.execute(
      "CREATE TRIGGER gagal_edit BEFORE INSERT ON penjualan BEGIN SELECT RAISE(ABORT, 'gagal'); END",
    );
    await expectLater(
      helper.simpanPenjualan(
        id: kasbon,
        produk: 'Gagal',
        hargaModal: 1,
        hargaJual: 2,
        rekeningModalId: 1,
        rekeningTujuanId: tujuan,
        statusLunas: true,
        tanggal: '2026-01-03',
      ),
      throwsA(isA<DatabaseException>()),
    );
    await db.execute('DROP TRIGGER gagal_edit');
    expect((await helper.ambilSemuaTransaksi()).single['nominal'], 270);
    final jadwal = await db.insert('jadwal_angsuran', {
      'transaksi_id': diubah['id'],
      'nomor': 1,
      'nominal': 270,
      'tanggal_jatuh_tempo': '2026-02-01',
    });
    await expectLater(
      helper.simpanPenjualan(
        id: kasbon,
        produk: 'Token baru',
        hargaModal: 220,
        hargaJual: 270,
        rekeningModalId: 1,
        rekeningTujuanId: tujuan,
        statusLunas: true,
        tanggal: '2026-01-03',
      ),
      throwsStateError,
    );
    expect(await db.query('jadwal_angsuran'), hasLength(1));
    await db.delete('jadwal_angsuran', where: 'id = ?', whereArgs: [jadwal]);
    await helper.simpanPenjualan(
      id: kasbon,
      produk: 'Token baru',
      hargaModal: 220,
      hargaJual: 270,
      rekeningModalId: 1,
      rekeningTujuanId: tujuan,
      statusLunas: true,
      tanggal: '2026-01-03',
      simpanKeKatalog: false,
    );
    expect(await helper.ambilSemuaTransaksi(), isEmpty);
    expect((await helper.ambilSemuaRekening()).map((e) => e['saldo']), [
      680,
      420,
    ]);
    await helper.simpanPenjualan(
      id: kasbon,
      produk: 'Token baru',
      hargaModal: 220,
      hargaJual: 270,
      rekeningModalId: 1,
      namaPembeli: 'Budi',
      statusLunas: false,
      tanggal: '2026-01-03',
      simpanKeKatalog: false,
    );
    expect((await helper.ambilSemuaTransaksi()).single['jenis'], 'piutang');
    await helper.pulihkanDataCadangan(jsonEncode(cadangan));

    await helper.catatArusTagihan(
      namaOrang: 'Budi',
      jenis: 'piutang',
      terima: true,
      nominal: 50,
      tanggal: '2026-01-02',
      keterangan: 'Bayar',
      pengaruhiSaldo: 1,
      rekeningId: tujuan,
    );
    expect((await helper.ambilSemuaRekening()).map((e) => e['saldo']), [
      700,
      200,
    ]);
    await helper.pulihkanDataCadangan(await helper.buatDataCadangan());
    await expectLater(helper.hapusPenjualan(kasbon), throwsStateError);
    await expectLater(
      helper.simpanPenjualan(
        id: kasbon,
        produk: 'Token',
        hargaModal: 1,
        hargaJual: 2,
        rekeningModalId: 1,
        rekeningTujuanId: tujuan,
        statusLunas: true,
        tanggal: '2026-01-03',
      ),
      throwsStateError,
    );
    final pembayaran = (await helper.ambilSemuaPembayaranKelompok()).single;
    await helper.hapusPembayaranKelompok(pembayaran['id'] as int);
    await helper.hapusPenjualan(kasbon);
    expect(await helper.ambilSemuaTransaksi(), isEmpty);
    await helper.hapusPenjualan(tunai);
    expect((await helper.ambilSemuaRekening()).map((e) => e['saldo']), [
      1000,
      0,
    ]);
    await helper.hapusProdukJualan(idProduk);

    final sama = await helper.simpanPenjualan(
      produk: 'Sama',
      hargaModal: 20,
      hargaJual: 30,
      rekeningModalId: 1,
      rekeningTujuanId: 1,
      statusLunas: true,
      tanggal: '2026-01-01',
      simpanKeKatalog: false,
    );
    expect((await helper.ambilSemuaRekening()).first['saldo'], 1010);
    await db.update(
      'penjualan',
      {
        'dibuat_pada': DateTime.now()
            .toUtc()
            .subtract(const Duration(hours: 24))
            .toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [sama],
    );
    await expectLater(helper.hapusPenjualan(sama), throwsStateError);
    await expectLater(
      helper.simpanPenjualan(
        id: sama,
        produk: 'Sama',
        hargaModal: 1,
        hargaJual: 2,
        rekeningModalId: 1,
        rekeningTujuanId: 1,
        statusLunas: true,
        tanggal: '2026-01-03',
      ),
      throwsStateError,
    );

    for (final versi in [1, 2, 3, 4, 5]) {
      final lama = jsonDecode(jsonEncode(cadangan)) as Map<String, dynamic>;
      lama['versi'] = versi;
      lama.remove('penjualan');
      lama.remove('produk_jualan');
      if (versi < 5) lama.remove('kategori_buatan');
      if (versi == 1) lama.remove('pembayaran_kelompok');
      await helper.pulihkanDataCadangan(jsonEncode(lama));
      expect(await helper.ambilSemuaPenjualan(), isEmpty);
      expect(await helper.ambilSemuaProdukJualan(), isEmpty);
      expect((await helper.ambilSemuaTransaksi()).single['jenis'], 'piutang');
    }
  });
}
