part of 'aplikasi_keuangan.dart';

class _KonfirmasiPembayaran {
  const _KonfirmasiPembayaran(
    this.bukti, {
    this.pengaruhiSaldo,
    this.rekeningId,
  });
  final String? bukti;
  final bool? pengaruhiSaldo;
  final int? rekeningId;
}

Future<_KonfirmasiPembayaran?> _konfirmasiPembayaran(
  BuildContext context, {
  required String pertanyaan,
  bool batalkan = false,
  List<Map<String, dynamic>>? rekening,
}) {
  return showDialog<_KonfirmasiPembayaran>(
    context: context,
    builder: (_) => _DialogKonfirmasiPembayaran(
      pertanyaan: pertanyaan,
      batalkan: batalkan,
      rekening: rekening,
    ),
  );
}

class _DialogKonfirmasiPembayaran extends StatefulWidget {
  const _DialogKonfirmasiPembayaran({
    required this.pertanyaan,
    required this.batalkan,
    this.rekening,
  });

  final String pertanyaan;
  final bool batalkan;
  final List<Map<String, dynamic>>? rekening;

  @override
  State<_DialogKonfirmasiPembayaran> createState() =>
      _DialogKonfirmasiPembayaranState();
}

class _DialogKonfirmasiPembayaranState
    extends State<_DialogKonfirmasiPembayaran> {
  String? _bukti;
  String? _error;
  bool _memilih = false;
  bool _pengaruhiSaldo = true;
  int? _rekeningId;
  String? _errorRekening;

  @override
  void initState() {
    super.initState();
    _rekeningId = widget.rekening?.firstOrNull?['id'] as int?;
  }

  Future<void> _pilihBukti() async {
    setState(() {
      _memilih = true;
      _error = null;
    });
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (file == null) return;
      if (await file.length() > ukuranMaksimumBuktiPembayaran) {
        throw const FormatException('Bukti pembayaran maksimal 5 MB.');
      }
      final bytes = await file.readAsBytes();
      final bukti = base64Encode(bytes);
      await validasiBuktiPembayaran(bukti);
      if (mounted) setState(() => _bukti = bukti);
    } on PlatformException {
      if (mounted) setState(() => _error = 'Bukti pembayaran gagal dipilih.');
    } on MissingPluginException {
      if (mounted) setState(() => _error = 'Bukti pembayaran gagal dipilih.');
    } on IOException {
      if (mounted) setState(() => _error = 'Bukti pembayaran gagal dibaca.');
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _memilih = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_memilih,
    child: AlertDialog(
      title: Text.label(
        widget.batalkan ? 'Batalkan pembayaran?' : 'Konfirmasi pembayaran',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text.label(widget.pertanyaan),
            if (widget.rekening != null) ...[
              const SizedBox(height: 12),
              _PilihanPengaruhSaldo(
                aktif: _pengaruhiSaldo,
                rekening: widget.rekening!,
                rekeningTerpilih: _rekeningId,
                enabled: !_memilih,
                ubahPengaruh: (value) => setState(() {
                  _pengaruhiSaldo = value;
                  _errorRekening = null;
                }),
                ubahRekening: (value) => setState(() {
                  _rekeningId = value;
                  _errorRekening = null;
                }),
              ),
              if (_errorRekening != null)
                Text(
                  _errorRekening!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
            if (!widget.batalkan) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('pilih-bukti-pembayaran'),
                onPressed: _memilih ? null : _pilihBukti,
                icon: const Icon(Icons.upload_file),
                label: const Text.label('Pilih bukti pembayaran (opsional)'),
              ),
              if (_bukti != null) ...[
                Image.memory(
                  base64Decode(_bukti!),
                  height: 100,
                  cacheWidth: 1024,
                ),
                TextButton(
                  onPressed: _memilih
                      ? null
                      : () => setState(() => _bukti = null),
                  child: const Text.label('Hapus bukti'),
                ),
              ],
              if (_error != null)
                Text(
                  teksLokal(context, _error!),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _memilih ? null : () => Navigator.pop(context),
          child: const Text.label('Batal'),
        ),
        FilledButton(
          key: const Key('konfirmasi-pembayaran'),
          onPressed: _memilih
              ? null
              : () {
                  if (widget.rekening != null &&
                      _pengaruhiSaldo &&
                      !widget.rekening!.any(
                        (item) => item['id'] == _rekeningId,
                      )) {
                    setState(
                      () => _errorRekening = teksLokal(
                        context,
                        'Pilih rekening yang valid.',
                      ),
                    );
                    return;
                  }
                  Navigator.pop(
                    context,
                    _KonfirmasiPembayaran(
                      _bukti,
                      pengaruhiSaldo: widget.rekening == null
                          ? null
                          : _pengaruhiSaldo,
                      rekeningId: _pengaruhiSaldo ? _rekeningId : null,
                    ),
                  );
                },
          child: const Text.label('Ya, lanjutkan'),
        ),
      ],
    ),
  );
}

void _lihatBuktiPembayaran(BuildContext context, String bukti) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text.label('Bukti pembayaran'),
      content: SingleChildScrollView(
        child: Image.memory(
          base64Decode(bukti),
          cacheWidth: 1024,
          errorBuilder: (_, _, _) =>
              const Text.label('Bukti pembayaran tidak dapat ditampilkan.'),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text.label('Tutup'),
        ),
      ],
    ),
  );
}
