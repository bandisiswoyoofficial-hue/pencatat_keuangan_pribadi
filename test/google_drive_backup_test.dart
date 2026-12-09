import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:pencatat_keuangan_pribadi/services/db_helper.dart';
import 'package:pencatat_keuangan_pribadi/services/foto_profil_lokal.dart';
import 'package:pencatat_keuangan_pribadi/services/google_drive_backup.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('backup and restore photo with account and legacy safeguards', () async {
    SharedPreferences.setMockInitialValues({});
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final root = await Directory.systemTemp.createTemp('cadangan_foto_test_');
    final dbDir = await Directory(path.join(root.path, 'db')).create();
    await databaseFactory.setDatabasesPath(dbDir.path);
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async => root.path);
    final dbHelper = DBHelper();
    final db = await dbHelper.database;
    addTearDown(() async {
      messenger.setMockMethodCallHandler(channel, null);
      if (db.isOpen) await db.close();
      for (final folder in [
        Directory(path.join(root.path, 'foto_profil')),
        dbDir,
      ]) {
        if (await folder.exists()) {
          await for (final entry in folder.list()) {
            if (entry is File) await entry.delete();
          }
          await folder.delete();
        }
      }
      await root.delete();
    });

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawRect(const ui.Rect.fromLTWH(0, 0, 1, 1), ui.Paint());
    final picture = recorder.endRecording();
    final image = await picture.toImage(1, 1);
    final png = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer
        .asUint8List();
    image.dispose();
    picture.dispose();

    final foto = FotoProfilLokal();
    final data = DataCadanganDenganFoto(dbHelper, foto: foto);
    Future<void> periksa() async {}
    final fotoAwal = await foto.simpanBytes('user-1', png);
    final fotoAkunLain = await foto.simpanBytes('user-2', png);
    await db.insert('transaksi', {
      'judul': 'Cadangan',
      'nominal': 100,
      'jenis': 'pemasukan',
      'tanggal': '2026-01-01',
    });
    final backup = await data.buat('user-1');
    final json = jsonDecode(backup) as Map<String, dynamic>;
    expect(json['foto_profil']['uid'], 'user-1');
    expect(base64Decode(json['foto_profil']['data'] as String), png);

    await foto.hapusPengaturan('user-1');
    await File(fotoAwal).delete();
    await db.delete('transaksi');
    await data.pulihkan(backup, 'user-1', pastikanAkun: periksa);
    final fotoDipulihkan = (await foto.muat('user-1'))!;
    expect(await File(fotoDipulihkan).readAsBytes(), png);
    expect(await foto.muat('user-2'), fotoAkunLain);
    expect((await db.query('transaksi')).single['judul'], 'Cadangan');

    final lama = Map<String, dynamic>.from(json)..remove('foto_profil');
    await data.pulihkan(jsonEncode(lama), 'user-1', pastikanAkun: periksa);
    expect(await foto.muat('user-1'), fotoDipulihkan);

    await db.delete('transaksi');
    await expectLater(
      data.pulihkan(backup, 'user-2', pastikanAkun: periksa),
      throwsFormatException,
    );
    expect(await db.query('transaksi'), isEmpty);
    expect(await foto.muat('user-2'), fotoAkunLain);

    final rusak = Map<String, dynamic>.from(json)
      ..['foto_profil'] = {
        'uid': 'user-1',
        'data': base64Encode([1, 2, 3]),
      };
    await expectLater(
      data.pulihkan(jsonEncode(rusak), 'user-1', pastikanAkun: periksa),
      throwsFormatException,
    );
    expect(await db.query('transaksi'), isEmpty);
    expect(await foto.muat('user-1'), fotoDipulihkan);

    var pemeriksaan = 0;
    await expectLater(
      data.pulihkan(
        backup,
        'user-1',
        pastikanAkun: () async {
          if (++pemeriksaan == 2) throw StateError('Akun telah berubah');
        },
      ),
      throwsA(isA<PemulihanFotoException>()),
    );
    expect((await db.query('transaksi')).single['judul'], 'Cadangan');
    expect(await foto.muat('user-1'), fotoDipulihkan);

    messenger.setMockMethodCallHandler(channel, (call) async {
      throw PlatformException(code: 'disk-error');
    });
    await expectLater(
      data.pulihkan(backup, 'user-1', pastikanAkun: periksa),
      throwsA(isA<PemulihanFotoException>()),
    );
    expect(await foto.muat('user-1'), fotoDipulihkan);
    expect((await db.query('transaksi')).single['judul'], 'Cadangan');
    messenger.setMockMethodCallHandler(channel, (call) async => root.path);

    final google = Map<String, dynamic>.from(json)
      ..['foto_profil'] = {'uid': 'user-1', 'data': null};
    await data.pulihkan(jsonEncode(google), 'user-1', pastikanAkun: periksa);
    expect(await foto.muat('user-1'), isNull);
    expect(await File(fotoDipulihkan).exists(), isFalse);
    expect(await foto.muat('user-2'), fotoAkunLain);
    final tanpaFoto = jsonDecode(await data.buat('user-1'));
    expect(tanpaFoto['foto_profil']['data'], isNull);

    final hilang = await foto.simpanBytes('user-1', png);
    await File(hilang).delete();
    await expectLater(data.buat('user-1'), throwsStateError);
  });
}
