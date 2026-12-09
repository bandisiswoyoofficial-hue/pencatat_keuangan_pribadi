import 'dart:io';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pencatat_keuangan_pribadi/services/db_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test(
    'penjualan beberapa item atomik termasuk stok, saldo dan piutang',
    () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final folder = await Directory.systemTemp.createTemp('multi_penjualan_');
      await databaseFactory.setDatabasesPath(folder.path);
      final helper = DBHelper();
      final db = await helper.database;
      addTearDown(() async {
        await db.close();
        await folder.delete(recursive: true);
      });

      await helper.ubahSaldoAwalRekening(1, 1000);
      final id = await helper.simpanProdukJualan(
        nama: 'Buku',
        hargaModal: 20,
        hargaJual: 30,
        isProdukFisik: true,
        stok: 3,
      );
      const buku = ItemPenjualanBaru(
        produk: 'Buku',
        hargaModal: 21,
        hargaJual: 31,
        qty: 2,
        potongRekeningModal: true,
        simpanKeKatalog: true,
        sn: '  BUKU-123  ',
      );
      await expectLater(
        helper.simpanDaftarPenjualan(
          daftarPenjualan: [buku, buku],
          rekeningModalId: 1,
          statusLunas: false,
          namaPembeli: 'Budi',
          tanggal: '2026-01-01',
        ),
        throwsStateError,
      );
      expect(await helper.ambilSemuaPenjualan(), isEmpty);
      expect(await helper.ambilSemuaTransaksi(), isEmpty);
      expect((await helper.ambilSemuaRekening()).single['saldo'], 1000);
      expect((await helper.ambilSemuaProdukJualan()).single['stok'], 3);
      expect(
        (await helper.ambilSemuaProdukJualan()).single['harga_jual_default'],
        30,
      );

      final hasil = await helper.simpanDaftarPenjualan(
        daftarPenjualan: [
          buku,
          const ItemPenjualanBaru(
            produk: 'Pulsa',
            hargaModal: 10,
            hargaJual: 15,
            qty: 1,
            potongRekeningModal: true,
            simpanKeKatalog: false,
          ),
        ],
        rekeningModalId: 1,
        statusLunas: false,
        namaPembeli: 'Budi',
        tanggal: '2026-01-01',
      );
      expect(hasil.map((item) => item['produk']), ['Buku', 'Pulsa']);
      expect(hasil.map((item) => item['harga_jual']), [62, 15]);
      expect(hasil.map((item) => item['sn']), ['BUKU-123', null]);
      expect(hasil.map((item) => item['id']).toSet(), hasLength(2));
      expect(
        (await helper.ambilSemuaProdukJualan()).singleWhere(
          (p) => p['id'] == id,
        )['stok'],
        1,
      );
      expect((await helper.ambilSemuaRekening()).single['saldo'], 948);
      final piutang = await helper.ambilSemuaTransaksi();
      expect(piutang.map((item) => item['nominal']).toSet(), {62, 15});
      expect(piutang.every((item) => item['nama_orang'] == 'Budi'), isTrue);
      expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);

      final cadangan =
          jsonDecode(await helper.buatDataCadangan()) as Map<String, dynamic>;
      expect(cadangan['versi'], 8);
      expect(
        (cadangan['penjualan'] as List).map((item) => item['sn']),
        contains('BUKU-123'),
      );
      await helper.pulihkanDataCadangan(jsonEncode(cadangan));
      expect(
        (await helper.ambilSemuaPenjualan()).singleWhere(
          (item) => item['produk'] == 'Buku',
        )['sn'],
        'BUKU-123',
      );
      for (final ubah in <void Function(Map<String, dynamic>)>[
        (data) => data['penjualan'][0]['sn'] = 123,
        (data) => data['penjualan'][0]['sn'] = ' ',
        (data) => data['penjualan'][0].remove('sn'),
      ]) {
        final rusak = jsonDecode(jsonEncode(cadangan)) as Map<String, dynamic>;
        ubah(rusak);
        await expectLater(
          helper.pulihkanDataCadangan(jsonEncode(rusak)),
          throwsFormatException,
        );
        expect(
          (await helper.ambilSemuaPenjualan()).singleWhere(
            (item) => item['produk'] == 'Buku',
          )['sn'],
          'BUKU-123',
        );
      }
      Future<void> ubahBuku({String? sn}) async {
        await helper.simpanPenjualan(
          id: hasil.first['id'] as int,
          produk: 'Buku',
          hargaModal: 21,
          hargaJual: 31,
          rekeningModalId: 1,
          statusLunas: false,
          namaPembeli: 'Budi',
          tanggal: '2026-01-01',
          sn: sn,
        );
      }

      await ubahBuku();
      expect(
        (await helper.ambilSemuaPenjualan()).singleWhere(
          (item) => item['produk'] == 'Buku',
        )['sn'],
        'BUKU-123',
      );
      await ubahBuku(sn: '');
      expect(
        (await helper.ambilSemuaPenjualan()).singleWhere(
          (item) => item['produk'] == 'Buku',
        )['sn'],
        isNull,
      );
      final lama = jsonDecode(jsonEncode(cadangan)) as Map<String, dynamic>;
      lama['versi'] = 7;
      for (final item in lama['penjualan'] as List) {
        item.remove('sn');
      }
      await helper.pulihkanDataCadangan(jsonEncode(lama));
      expect(
        (await helper.ambilSemuaPenjualan()).every(
          (item) => item['sn'] == null,
        ),
        isTrue,
      );
    },
  );
}
