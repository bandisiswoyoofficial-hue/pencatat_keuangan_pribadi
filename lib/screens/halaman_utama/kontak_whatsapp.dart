part of '../aplikasi_keuangan.dart';

String normalisasiNomorWhatsapp(String nomor) {
  var angka = nomor.replaceAll(RegExp(r'[^0-9]'), '');
  if (angka.startsWith('00')) angka = angka.substring(2);
  if (angka.startsWith('0')) angka = '62${angka.substring(1)}';
  if (angka.startsWith('8')) angka = '62$angka';
  return angka;
}

bool nomorWhatsappValid(String nomor) {
  final angka = normalisasiNomorWhatsapp(nomor);
  return angka.length >= 8 && angka.length <= 15;
}

extension _KontakWhatsapp on _HalamanUtamaState {
  Widget _tombolPilihKontak({
    required BuildContext konteks,
    required TextEditingController namaController,
    required TextEditingController nomorController,
    VoidCallback? setelahPilih,
  }) {
    return IconButton(
      key: const Key('pilih-kontak-transaksi'),
      tooltip: teksLokal(konteks, 'Pilih dari kontak'),
      onPressed: () async {
        final hasil = await _pilihKontak(konteks);
        if (hasil == null) return;
        namaController.text = hasil.nama;
        nomorController.text = hasil.nomor ?? '';
        setelahPilih?.call();
      },
      icon: const Icon(Icons.contacts_outlined),
    );
  }

  Widget _bagianKontakTagihan({
    required TextEditingController nomorController,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TextField(
        key: const Key('nomor-hp-transaksi'),
        controller: nomorController,
        keyboardType: TextInputType.phone,
        decoration: InputDecoration(
          labelText: teksLokal(context, 'Nomor HP / WhatsApp (opsional)'),
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  // Dialog dipakai (bukan SnackBar) agar pesan tidak tertutup pop-up pemanggil.
  Future<void> _infoKontak(BuildContext konteks, String isi) {
    return showDialog<void>(
      context: konteks,
      builder: (dialog) => AlertDialog(
        content: Text.label(isi),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text.label('OK'),
          ),
        ],
      ),
    );
  }

  Future<({String nama, String? nomor})?> _pilihKontak(
    BuildContext konteks,
  ) async {
    List<Contact> kontak;
    try {
      final status = await FlutterContacts.permissions.request(
        PermissionType.read,
      );
      if (status != PermissionStatus.granted &&
          status != PermissionStatus.limited) {
        if (konteks.mounted) {
          await _infoKontak(
            konteks,
            'Izin kontak ditolak. Isi nama dan nomor secara manual.',
          );
        }
        return null;
      }
      kontak = await FlutterContacts.getAll(
        properties: {ContactProperty.phone},
      );
    } catch (_) {
      if (konteks.mounted) {
        await _infoKontak(
          konteks,
          'Kontak tidak dapat dibaca. Isi nama dan nomor secara manual.',
        );
      }
      return null;
    }
    kontak =
        kontak
            .where((item) => (item.displayName ?? '').trim().isNotEmpty)
            .toList()
          ..sort(
            (a, b) => a.displayName!.toLowerCase().compareTo(
              b.displayName!.toLowerCase(),
            ),
          );
    if (!konteks.mounted) return null;

    final terpilih = await showModalBottomSheet<Contact>(
      context: konteks,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (sheet) => _DaftarKontak(kontak: kontak),
    );
    if (terpilih == null || !konteks.mounted) return null;

    final nomor = <String>[];
    final terlihat = <String>{};
    for (final telepon in terpilih.phones) {
      final angka = normalisasiNomorWhatsapp(telepon.number);
      if (angka.isNotEmpty && terlihat.add(angka)) {
        nomor.add(telepon.number.trim());
      }
    }
    final nama = terpilih.displayName!.trim();
    if (nomor.isEmpty) return (nama: nama, nomor: null);
    if (nomor.length == 1) return (nama: nama, nomor: nomor.first);

    final nomorTerpilih = await showDialog<String>(
      context: konteks,
      builder: (dialog) => SimpleDialog(
        title: Text('${teksLokal(konteks, 'Pilih nomor untuk')} $nama'),
        children: [
          for (final item in nomor)
            SimpleDialogOption(
              key: ValueKey('pilih-nomor-$item'),
              onPressed: () => Navigator.pop(dialog, item),
              child: Text(item),
            ),
        ],
      ),
    );
    return nomorTerpilih == null ? null : (nama: nama, nomor: nomorTerpilih);
  }

  Future<String?> _mintaNomorWhatsapp(String nama) {
    final controller = TextEditingController();
    String? error;
    return showDialog<String>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (dialog, setDialogState) => AlertDialog(
          title: Text('${teksLokal(context, 'Nomor WhatsApp')} $nama'),
          content: TextField(
            key: const Key('input-nomor-whatsapp'),
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: teksLokal(context, 'Nomor HP / WhatsApp'),
              errorText: error == null ? null : teksLokal(context, error!),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text.label('Batal'),
            ),
            FilledButton(
              onPressed: () {
                if (!nomorWhatsappValid(controller.text)) {
                  setDialogState(() => error = 'Nomor HP tidak valid.');
                  return;
                }
                Navigator.pop(dialog, controller.text.trim());
              },
              child: const Text.label('Lanjutkan'),
            ),
          ],
        ),
      ),
    );
  }

  String _pesanTagihanWhatsapp(
    String nama,
    List<Map<String, dynamic>> piutang,
  ) {
    final sisa = _saldoKelompok(piutang).$1;
    return 'Halo $nama,\n'
        'Saya ingin mengingatkan tagihan berikut:\n'
        'Total Tagihan Belum Dibayar: ${_formatRupiah.format(sisa)}\n'
        'Mohon segera melakukan pembayaran.\n'
        'Terima kasih.';
  }

  Future<void> _kirimTagihanWhatsapp(
    String nama,
    List<Map<String, dynamic>> semuaTagihan,
  ) async {
    final pesan = ScaffoldMessenger.of(context);
    final piutang = semuaTagihan
        .where((item) => item['jenis'] == 'piutang' && _sisaTagihan(item) > 0)
        .toList();
    if (piutang.isEmpty || _saldoKelompok(piutang).$1 == 0) {
      pesan.showSnackBar(
        const SnackBar(
          content: Text.label('Tidak ada piutang yang belum lunas.'),
        ),
      );
      return;
    }

    var nomor = semuaTagihan
        .map((item) => item['nomor_hp']?.toString().trim() ?? '')
        .firstWhere((item) => item.isNotEmpty, orElse: () => '');
    if (nomor.isEmpty) {
      final input = await _mintaNomorWhatsapp(nama);
      if (input == null) return;
      nomor = input;
      try {
        await _dbHelper.simpanNomorOrangTagihan(nama, nomor);
        _muatDataSetelahPerubahan();
      } catch (_) {
        // Pengiriman tetap dilanjutkan walau nomor gagal disimpan.
      }
    }
    if (!nomorWhatsappValid(nomor)) {
      pesan.showSnackBar(
        const SnackBar(content: Text.label('Nomor HP tidak valid.')),
      );
      return;
    }

    final nomorBersih = normalisasiNomorWhatsapp(nomor);
    final teks = _pesanTagihanWhatsapp(nama, piutang);
    var berhasil = false;
    try {
      // Langsung buka chat WhatsApp berisi pesan, tanpa perantara browser.
      berhasil = await launchUrl(
        Uri(
          scheme: 'whatsapp',
          host: 'send',
          queryParameters: {'phone': nomorBersih, 'text': teks},
        ),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {}
    if (!berhasil) {
      try {
        berhasil = await launchUrl(
          Uri.https('wa.me', '/$nomorBersih', {'text': teks}),
          mode: LaunchMode.externalApplication,
        );
      } catch (_) {}
    }
    if (!berhasil) {
      pesan.showSnackBar(
        const SnackBar(
          content: Text.label(
            'WhatsApp tidak dapat dibuka. Pastikan WhatsApp terpasang.',
          ),
        ),
      );
    }
  }
}

class _DaftarKontak extends StatefulWidget {
  const _DaftarKontak({required this.kontak});

  final List<Contact> kontak;

  @override
  State<_DaftarKontak> createState() => _DaftarKontakState();
}

class _DaftarKontakState extends State<_DaftarKontak> {
  String _kata = '';

  @override
  Widget build(BuildContext context) {
    final kata = _kata.trim().toLowerCase();
    final kontak = widget.kontak.where((item) {
      if (kata.isEmpty) return true;
      return item.displayName!.toLowerCase().contains(kata) ||
          item.phones.any((telepon) => telepon.number.contains(kata));
    }).toList();
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.75,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  key: const Key('cari-kontak'),
                  autofocus: true,
                  onChanged: (value) => setState(() => _kata = value),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    labelText: teksLokal(context, 'Cari kontak'),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              Expanded(
                child: kontak.isEmpty
                    ? const Center(child: Text.label('Kontak tidak ditemukan.'))
                    : ListView.builder(
                        itemCount: kontak.length,
                        itemBuilder: (context, index) {
                          final item = kontak[index];
                          return ListTile(
                            key: ValueKey('kontak-${item.id}'),
                            leading: const Icon(Icons.person_outline),
                            title: Text(item.displayName!),
                            subtitle: Text(
                              item.phones.isEmpty
                                  ? teksLokal(context, 'Tidak ada nomor HP')
                                  : item.phones
                                        .map((telepon) => telepon.number)
                                        .join(', '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () => Navigator.pop(context, item),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
