import 'package:flutter/material.dart' as material;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pencatat_keuangan_pribadi/constants/label_aplikasi.dart';
import 'package:pencatat_keuangan_pribadi/constants/localization.dart' as lokal;

void main() {
  test('custom label values are selected independently for each language', () {
    const label = {'Simpan': (id: 'Catat', en: 'Record')};
    expect(lokal.labelUntukBahasa('Simpan', 'id', label: label), 'Catat');
    expect(lokal.labelUntukBahasa('Simpan', 'en', label: label), 'Record');
    expect(
      lokal.labelUntukBahasa('Teks lain', 'id', label: label),
      'Teks lain',
    );
  });

  testWidgets('menu and form labels use the catalog, not user-entered text', (
    tester,
  ) async {
    material.Widget aplikasi(String bahasa) => material.MaterialApp(
      locale: material.Locale(bahasa),
      supportedLocales: const [material.Locale('id'), material.Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: material.Builder(
        builder: (context) => material.Scaffold(
          body: material.Column(
            children: [
              const lokal.Text.label('Simpan', key: material.Key('label')),
              const lokal.Text('Simpan', key: material.Key('data')),
              material.TextField(
                key: const material.Key('field'),
                decoration: material.InputDecoration(
                  labelText: lokal.teksLokal(context, 'Nomor telepon'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpWidget(aplikasi('id'));
    final fixedText = tester.widget<material.Text>(
      find.descendant(
        of: find.byKey(const material.Key('label')),
        matching: find.byType(material.Text),
      ),
    );
    final dataText = tester.widget<material.Text>(
      find.descendant(
        of: find.byKey(const material.Key('data')),
        matching: find.byType(material.Text),
      ),
    );
    final field = tester.widget<material.TextField>(
      find.byKey(const material.Key('field')),
    );
    expect(fixedText.data, labelAplikasi['Simpan']!.id);
    expect(dataText.data, 'Simpan');
    expect(field.decoration!.labelText, labelAplikasi['Nomor telepon']!.id);

    await tester.pumpWidget(aplikasi('en'));
    await tester.pumpAndSettle();
    final fixedEnglish = tester.widget<material.Text>(
      find.descendant(
        of: find.byKey(const material.Key('label')),
        matching: find.byType(material.Text),
      ),
    );
    final dataEnglish = tester.widget<material.Text>(
      find.descendant(
        of: find.byKey(const material.Key('data')),
        matching: find.byType(material.Text),
      ),
    );
    expect(fixedEnglish.data, labelAplikasi['Simpan']!.en);
    expect(dataEnglish.data, 'Save');
    expect(
      tester
          .widget<material.TextField>(find.byKey(const material.Key('field')))
          .decoration!
          .labelText,
      labelAplikasi['Nomor telepon']!.en,
    );
  });
}
