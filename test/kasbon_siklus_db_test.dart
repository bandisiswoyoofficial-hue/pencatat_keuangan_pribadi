import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pencatat_keuangan_pribadi/services/db_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test(
    'kasbon memakai siklus piutang aktif atau membuat siklus baru',
    () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final direktori = await Directory.systemTemp.createTemp('kasbon_siklus_');
      await databaseFactory.setDatabasesPath(direktori.path);
      final helper = DBHelper();
      final db = await helper.database;
      addTearDown(() async {
        await db.close();
        await direktori.delete(recursive: true);
      });

      await helper.tambahTransaksi({
        'judul': 'Hutang',
        'nama_orang': 'Budi',
        'jenis': 'hutang',
        'nominal': 20,
        'tanggal': '2026-01-01',
        'lunas': 0,
      });
      final piutang = await helper.tambahTransaksi({
        'judul': 'Piutang awal',
        'nama_orang': 'Budi',
        'jenis': 'piutang',
        'nominal': 100,
        'tanggal': '2026-01-01',
        'lunas': 0,
      });
      Future<void> bayar(int nominal) => helper.catatArusTagihan(
        namaOrang: ' BUDI ',
        jenis: 'piutang',
        terima: true,
        nominal: nominal,
        tanggal: '2026-01-02',
        keterangan: 'Bayar',
      );
      Future<Map<String, dynamic>> kasbon(String produk, int harga) async {
        final id = await helper.simpanPenjualan(
          produk: produk,
          hargaModal: 5,
          hargaJual: harga,
          rekeningModalId: 1,
          statusLunas: false,
          namaPembeli: '  bUdi  ',
          tanggal: '2026-01-02',
          simpanKeKatalog: false,
        );
        final penjualan = (await helper.ambilSemuaPenjualan()).singleWhere(
          (item) => item['id'] == id,
        );
        return (await helper.ambilSemuaTransaksi()).singleWhere(
          (item) => item['id'] == penjualan['piutang_transaksi_id'],
        );
      }

      final aktif = await kasbon('Pulsa aktif', 50);
      expect(aktif['judul'], 'Pulsa aktif');
      expect(aktif['jenis'], 'piutang');
      expect(aktif['nama_orang'], 'bUdi');
      expect(aktif['siklus_tagihan'], 0);
      expect(aktif['pengaruhi_saldo'], 0);
      expect(aktif['nominal'], 50);

      await bayar(100);
      final masihAktif = await kasbon('Token listrik', 30);
      expect(masihAktif['siklus_tagihan'], 0);
      expect(masihAktif['judul'], 'Token listrik');
      await bayar(80);
      final baru = await kasbon('Paket data', 40);
      expect(baru['siklus_tagihan'], 1);
      expect(baru['judul'], 'Paket data');
      expect(
        (await helper.ambilSemuaTransaksi()).singleWhere(
          (item) => item['id'] == piutang,
        )['siklus_tagihan'],
        0,
      );
      final berikutnya = await kasbon('Pulsa lagi', 20);
      expect(berikutnya['siklus_tagihan'], 1);
      expect((await helper.ambilSemuaRekening()).single['saldo'], -20);

      final manual = await helper.tambahTransaksi({
        'judul': 'Piutang Sari',
        'nama_orang': 'Sari',
        'jenis': 'piutang',
        'nominal': 100,
        'tanggal': '2026-01-01',
        'lunas': 0,
      });
      await helper.aturTagihanDitandaiLunas(
        transaksiId: manual,
        ditandaiLunas: true,
      );
      final penjualanSari = await helper.simpanPenjualan(
        produk: 'Kartu',
        hargaModal: 5,
        hargaJual: 25,
        rekeningModalId: 1,
        statusLunas: false,
        namaPembeli: 'sari',
        tanggal: '2026-01-02',
        simpanKeKatalog: false,
      );
      final dataSari = (await helper.ambilSemuaPenjualan()).singleWhere(
        (item) => item['id'] == penjualanSari,
      );
      final tagihanSari = (await helper.ambilSemuaTransaksi()).singleWhere(
        (item) => item['id'] == dataSari['piutang_transaksi_id'],
      );
      expect(tagihanSari['judul'], 'Kartu');
      expect(tagihanSari['siklus_tagihan'], 1);
    },
  );
}
