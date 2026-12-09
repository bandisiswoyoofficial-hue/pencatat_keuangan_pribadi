import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pencatat_keuangan_pribadi/services/db_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test('stok, penjualan dan cadangan fisik tetap atomik', () async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final direktori = await Directory.systemTemp.createTemp('stok_toko_');
    await databaseFactory.setDatabasesPath(direktori.path);
    final helper = DBHelper();
    final db = await helper.database;
    addTearDown(() async {
      await db.close();
      await direktori.delete(recursive: true);
    });

    await helper.ubahSaldoAwalRekening(1, 1000);
    final bank = await helper.tambahRekening('Bank');
    final digital = await helper.simpanProdukJualan(
      nama: 'Pulsa',
      hargaModal: 20,
      hargaJual: 30,
    );
    final fisik = await helper.simpanProdukJualan(
      nama: 'Buku',
      hargaModal: 100,
      hargaJual: 150,
      isProdukFisik: true,
      stok: 2,
    );

    Future<Map<String, dynamic>> produk(int id) async =>
        (await helper.ambilSemuaProdukJualan()).singleWhere(
          (item) => item['id'] == id,
        );
    Future<int> saldo(int id) async =>
        (await helper.ambilSemuaRekening()).singleWhere(
              (item) => item['id'] == id,
            )['saldo']
            as int;

    expect((await produk(digital))['is_produk_fisik'], 0);
    await expectLater(helper.tambahStokProduk(digital, 1), throwsStateError);
    await expectLater(helper.tambahStokProduk(fisik, 0), throwsArgumentError);
    await expectLater(
      helper.tambahStokProduk(fisik, 1, totalBiaya: 100),
      throwsArgumentError,
    );
    await expectLater(
      helper.tambahStokProduk(
        fisik,
        3,
        catatPengeluaran: true,
        rekeningId: 999,
        totalBiaya: 300,
      ),
      throwsArgumentError,
    );
    expect((await produk(fisik))['stok'], 2);
    await helper.tambahStokProduk(
      fisik,
      3,
      catatPengeluaran: true,
      rekeningId: 1,
      totalBiaya: 300,
    );
    expect((await produk(fisik))['stok'], 5);
    expect(await saldo(1), 700);
    final kulakan = (await helper.ambilSemuaTransaksi()).single;
    expect(kulakan['jenis'], 'pengeluaran');
    expect(kulakan['judul'], 'Kulakan Buku');
    expect(kulakan['nominal'], 300);
    await db.execute(
      "CREATE TRIGGER gagal_kulakan BEFORE INSERT ON transaksi "
      "WHEN NEW.jenis = 'pengeluaran' BEGIN SELECT RAISE(ABORT, 'gagal'); END",
    );
    await expectLater(
      helper.tambahStokProduk(
        fisik,
        2,
        catatPengeluaran: true,
        rekeningId: 1,
        totalBiaya: 100,
      ),
      throwsA(isA<DatabaseException>()),
    );
    await db.execute('DROP TRIGGER gagal_kulakan');
    expect((await produk(fisik))['stok'], 5);
    expect(await saldo(1), 700);

    final terbatas = await helper.simpanProdukJualan(
      nama: 'Stok Terakhir',
      hargaModal: 10,
      hargaJual: 20,
      isProdukFisik: true,
    );
    await helper.tambahStokProduk(terbatas, 1);
    Future<Object> jualTerakhir() async {
      try {
        return await helper.simpanPenjualan(
          produk: 'Stok Terakhir',
          hargaModal: 10,
          hargaJual: 20,
          rekeningModalId: 1,
          rekeningTujuanId: 1,
          statusLunas: true,
          tanggal: '2026-01-01',
        );
      } on StateError catch (error) {
        return error;
      }
    }

    final bersamaan = await Future.wait([jualTerakhir(), jualTerakhir()]);
    expect(bersamaan.whereType<int>(), hasLength(1));
    expect(bersamaan.whereType<StateError>(), hasLength(1));
    expect((await produk(terbatas))['stok'], 0);
    await helper.hapusPenjualan(bersamaan.whereType<int>().single);
    expect((await produk(terbatas))['stok'], 1);
    await helper.hapusProdukJualan(terbatas);

    final tunai = await helper.simpanPenjualan(
      produk: 'Buku',
      hargaModal: 100,
      hargaJual: 150,
      rekeningModalId: 1,
      rekeningTujuanId: 1,
      statusLunas: true,
      tanggal: '2026-01-01',
      qty: 2,
      simpanKeKatalog: false,
    );
    var jual = (await helper.ambilSemuaPenjualan()).single;
    expect(jual['harga_modal'], 200);
    expect(jual['harga_jual'], 300);
    expect(jual['qty'], 2);
    expect(jual['potong_rekening_modal'], 0);
    expect(jual['produk_fisik_id'], fisik);
    expect((await produk(fisik))['stok'], 3);
    expect(await saldo(1), 1000);
    await helper.pindahkanSaldo(
      rekeningAsalId: 1,
      rekeningTujuanId: bank,
      nominal: 900,
      tanggal: '2026-01-01',
      keterangan: 'Transfer',
    );
    await helper.pindahkanSaldo(
      rekeningAsalId: bank,
      rekeningTujuanId: 1,
      nominal: 900,
      tanggal: '2026-01-01',
      keterangan: 'Transfer',
    );
    await expectLater(
      helper.simpanPenjualan(
        produk: 'Buku',
        hargaModal: 100,
        hargaJual: 150,
        rekeningModalId: 1,
        rekeningTujuanId: 1,
        statusLunas: true,
        tanggal: '2026-01-01',
        qty: 4,
      ),
      throwsStateError,
    );
    expect((await produk(fisik))['stok'], 3);
    expect(await helper.ambilSemuaPenjualan(), hasLength(1));
    for (final jumlah in [0, -1]) {
      await expectLater(
        helper.simpanPenjualan(
          produk: 'Buku',
          hargaModal: 100,
          hargaJual: 150,
          rekeningModalId: 1,
          rekeningTujuanId: 1,
          statusLunas: true,
          tanggal: '2026-01-01',
          qty: jumlah,
        ),
        throwsArgumentError,
      );
    }
    await expectLater(
      helper.simpanPenjualan(
        produk: 'Buku',
        hargaModal: 100,
        hargaJual: 9223372036854775807,
        rekeningModalId: 1,
        rekeningTujuanId: 1,
        statusLunas: true,
        tanggal: '2026-01-01',
        qty: 2,
      ),
      throwsArgumentError,
    );
    expect((await produk(fisik))['stok'], 3);

    final beralih = await helper.simpanPenjualan(
      produk: 'Pulsa',
      hargaModal: 20,
      hargaJual: 30,
      rekeningModalId: 1,
      rekeningTujuanId: 1,
      statusLunas: true,
      tanggal: '2026-01-01',
    );
    await helper.simpanPenjualan(
      id: beralih,
      produk: 'Buku',
      hargaModal: 100,
      hargaJual: 150,
      rekeningModalId: 1,
      rekeningTujuanId: 1,
      statusLunas: true,
      tanggal: '2026-01-01',
      qty: 2,
    );
    expect((await produk(fisik))['stok'], 1);
    expect(await saldo(1), 1300);
    await helper.simpanPenjualan(
      id: beralih,
      produk: 'Pulsa',
      hargaModal: 20,
      hargaJual: 30,
      rekeningModalId: 1,
      rekeningTujuanId: 1,
      statusLunas: true,
      tanggal: '2026-01-01',
    );
    expect((await produk(fisik))['stok'], 3);
    expect(await saldo(1), 1010);
    await helper.hapusPenjualan(beralih);
    expect(await saldo(1), 1000);
    await expectLater(helper.hapusProdukJualan(fisik), throwsStateError);
    await expectLater(
      helper.ubahProdukJualan(
        id: fisik,
        nama: 'Buku',
        hargaModal: 100,
        hargaJual: 150,
        isProdukFisik: false,
        stok: 0,
      ),
      throwsStateError,
    );
    await helper.ubahProdukJualan(
      id: fisik,
      nama: 'Buku Baru',
      hargaModal: 100,
      hargaJual: 150,
    );
    await helper.simpanPenjualan(
      id: tunai,
      produk: 'Buku',
      hargaModal: 120,
      hargaJual: 160,
      rekeningModalId: 1,
      rekeningTujuanId: 1,
      statusLunas: true,
      tanggal: '2026-01-02',
      qty: 3,
    );
    jual = (await helper.ambilSemuaPenjualan()).single;
    expect(jual['harga_modal'], 360);
    expect(jual['harga_jual'], 480);
    expect(jual['produk_fisik_id'], fisik);
    expect((await produk(fisik))['nama'], 'Buku Baru');
    expect((await produk(fisik))['harga_modal_default'], 120);
    expect((await produk(fisik))['stok'], 2);
    expect(await saldo(1), 1180);
    await helper.simpanPenjualan(
      id: tunai,
      produk: 'Buku Baru',
      hargaModal: 120,
      hargaJual: 160,
      rekeningModalId: 1,
      rekeningTujuanId: 1,
      statusLunas: true,
      tanggal: '2026-01-02',
    );
    expect((await helper.ambilSemuaPenjualan()).single['qty'], 3);
    expect((await produk(fisik))['stok'], 2);

    final kasbon = await helper.simpanPenjualan(
      produk: 'Buku Baru',
      hargaModal: 50,
      hargaJual: 110,
      rekeningModalId: 1,
      namaPembeli: 'Budi',
      statusLunas: false,
      tanggal: '2026-01-03',
      qty: 2,
      potongRekeningModal: true,
    );
    expect((await produk(fisik))['stok'], 0);
    expect(await saldo(1), 1080);
    expect(
      (await helper.ambilSemuaTransaksi()).singleWhere(
        (item) => item['jenis'] == 'piutang',
      )['nominal'],
      220,
    );
    await helper.simpanPenjualan(
      id: kasbon,
      produk: 'Buku Baru',
      hargaModal: 50,
      hargaJual: 110,
      rekeningModalId: 1,
      namaPembeli: 'Budi',
      statusLunas: false,
      tanggal: '2026-01-03',
    );
    expect((await produk(fisik))['stok'], 0);
    expect(await saldo(1), 1080);
    await expectLater(
      helper.simpanPenjualan(
        id: tunai,
        produk: 'Buku Baru',
        hargaModal: 120,
        hargaJual: 160,
        rekeningModalId: 1,
        rekeningTujuanId: 1,
        statusLunas: true,
        tanggal: '2026-01-02',
        qty: 4,
      ),
      throwsStateError,
    );
    expect((await produk(fisik))['stok'], 0);
    expect(await helper.ambilSemuaPenjualan(), hasLength(2));
    expect(await saldo(1), 1080);

    final cadangan =
        jsonDecode(await helper.buatDataCadangan()) as Map<String, dynamic>;
    expect(cadangan['versi'], 8);
    await helper.pulihkanDataCadangan(jsonEncode(cadangan));
    expect((await produk(fisik))['stok'], 0);
    expect(await saldo(1), 1080);
    expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    for (final ubah in <void Function(Map<String, dynamic>)>[
      (data) => data['produk_jualan'][1]['stok'] = -1,
      (data) => data['produk_jualan'][1]['is_produk_fisik'] = 2,
      (data) => data['penjualan'][0]['qty'] = 0,
      (data) => data['penjualan'][0]['potong_rekening_modal'] = 2,
      (data) => data['penjualan'][0]['produk_fisik_id'] = 9999,
      (data) => data['penjualan'][0].remove('produk_fisik_id'),
    ]) {
      final rusak = jsonDecode(jsonEncode(cadangan)) as Map<String, dynamic>;
      ubah(rusak);
      await expectLater(
        helper.pulihkanDataCadangan(jsonEncode(rusak)),
        throwsFormatException,
      );
      expect((await produk(fisik))['stok'], 0);
    }

    await helper.hapusPenjualan(kasbon);
    expect((await produk(fisik))['stok'], 2);
    expect(await saldo(1), 1180);
    await helper.hapusPenjualan(tunai);
    expect((await produk(fisik))['stok'], 5);
    expect(await saldo(1), 700);

    final lama = await helper.simpanPenjualan(
      produk: 'Buku Baru',
      hargaModal: 100,
      hargaJual: 150,
      rekeningModalId: 1,
      rekeningTujuanId: 1,
      statusLunas: true,
      tanggal: '2026-01-01',
    );
    await db.update(
      'penjualan',
      {
        'dibuat_pada': DateTime.now()
            .toUtc()
            .subtract(const Duration(hours: 25))
            .toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [lama],
    );
    await helper.hapusProdukJualan(fisik);
    expect(
      (await helper.ambilSemuaPenjualan()).single['produk_fisik_id'],
      isNull,
    );
    await expectLater(helper.hapusPenjualan(lama), throwsStateError);

    final versi6 = jsonDecode(jsonEncode(cadangan)) as Map<String, dynamic>;
    versi6['versi'] = 6;
    for (final item in versi6['produk_jualan'] as List) {
      item.remove('is_produk_fisik');
      item.remove('stok');
    }
    for (final item in versi6['penjualan'] as List) {
      item.remove('qty');
      item.remove('potong_rekening_modal');
      item.remove('produk_fisik_id');
    }
    await helper.pulihkanDataCadangan(jsonEncode(versi6));
    expect((await produk(fisik))['is_produk_fisik'], 0);
    expect((await produk(fisik))['stok'], 0);
    for (final item in await helper.ambilSemuaPenjualan()) {
      expect(item['qty'], 1);
      expect(item['potong_rekening_modal'], 1);
      expect(item['produk_fisik_id'], isNull);
    }
  });
}
