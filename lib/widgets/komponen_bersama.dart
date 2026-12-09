part of '../screens/aplikasi_keuangan.dart';

typedef PemuatanTransaksi = Future<List<Map<String, dynamic>>> Function();
typedef PemuatanAngsuran = Future<List<Map<String, dynamic>>> Function();
typedef PemuatanJadwalAngsuran = Future<List<Map<String, dynamic>>> Function();
typedef PencatatanTransaksi = Future<int> Function(
  Map<String, dynamic> transaksi,
);
typedef PerubahanTransaksi = Future<int> Function(
  int transaksiId,
  Map<String, dynamic> transaksi,
);
typedef PenghapusanTransaksi = Future<int> Function(int transaksiId);
typedef PerubahanNamaOrangTagihan = Future<int> Function(
  String namaLama,
  String namaBaru,
);
typedef PenghapusanTagihanOrang = Future<int> Function(
  String nama,
  String jenis,
  int siklus,
);
typedef PencatatanArusTagihan = Future<void> Function({
  required String namaOrang,
  required String jenis,
  required bool terima,
  required int nominal,
  required String tanggal,
  required String keterangan,
  int? siklusTagihan,
  int pengaruhiSaldo,
  int? rekeningId,
  String? buktiPembayaran,
});
typedef PencatatanAngsuran = Future<int> Function({
  required int transaksiId,
  required int nominal,
  required String tanggal,
  int pengaruhiSaldo,
  int? rekeningId,
  String? buktiPembayaran,
});
typedef PerubahanAngsuran = Future<void> Function({
  required int transaksiId,
  required int angsuranId,
  required int nominal,
  required String tanggal,
});
typedef PenghapusanAngsuran = Future<void> Function({
  required int transaksiId,
  required int angsuranId,
});
typedef PenghapusanPembayaranNonCicilan = Future<void> Function({
  required int angsuranId,
});
typedef SimpanAngsuranDenganMetadata = Future<int> Function({
  required int transaksiId,
  required int nominal,
  required String tanggal,
  required String keterangan,
  required bool gunakanNomorUrut,
  int pengaruhiSaldo,
  int? rekeningId,
  String? buktiPembayaran,
});
typedef AturJadwalAngsuran = Future<void> Function({
  required int transaksiId,
  required int jadwalId,
  required bool sudahDibayar,
  int pengaruhiSaldo,
  int? rekeningId,
  String? buktiPembayaran,
});
typedef PerubahanStatusLunas = Future<void> Function(
  int transaksiId,
  bool ditandaiLunas,
);

enum _ModePeriodeLaporan { bulanan, tahunan, kustom }

Color _warnaUtamaDashboard(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color.fromARGB(255, 0, 123, 111)
    : Colors.teal.shade700;

Color _warnaPemasukan(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? Colors.green.shade300
    : Colors.green.shade600;

Color _warnaPengeluaran(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? Colors.orange.shade300
    : Colors.deepOrange;

Color _warnaHutang(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? Colors.orange.shade300
    : Colors.orange.shade700;

Color _warnaPiutang(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? Colors.teal.shade300
    : Colors.teal.shade600;

Color _warnaTagihan(BuildContext context) => _warnaHutang(context);

Color _warnaPembayaran(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? Colors.green.shade300
    : Colors.green.shade700;

Color _warnaIkon(BuildContext context, MaterialColor warna) =>
    Theme.of(context).brightness == Brightness.dark
    ? warna.shade200
    : warna.shade800;

Widget _kotakAngka(
  BuildContext context,
  String angka, {
  Key? key,
  Key? kunciTeks,
}) {
  final warna = Theme.of(context).colorScheme;
  return Container(
    key: key,
    width: 40,
    height: 40,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: warna.primaryContainer,
      borderRadius: BorderRadius.circular(8),
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        angka,
        key: kunciTeks,
        maxLines: 1,
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: warna.onPrimaryContainer,
        ),
      ),
    ),
  );
}

MaterialColor _paletIkonKategori(IconData ikon) {
  const palet = [
    Colors.deepOrange,
    Colors.blue,
    Colors.purple,
    Colors.teal,
    Colors.red,
    Colors.indigo,
    Colors.pink,
    Colors.green,
  ];
  final index = _ikonKategoriPilihan.indexWhere(
    (pilihan) => pilihan.ikon == ikon,
  );
  return palet[(index < 0 ? 0 : index) % palet.length];
}

final _kategoriDefault = [
  for (final kategori in kategoriBawaan.entries)
    MapEntry(
      kategori.key,
      _ikonKategoriPilihan
          .firstWhere((ikon) => ikon.kunci == kategori.value)
          .ikon,
    ),
];

class _PilihanIkonKategori {
  const _PilihanIkonKategori(this.kunci, this.label, this.ikon);

  final String kunci;
  final String label;
  final IconData ikon;
}

const _ikonKategoriPilihan = <_PilihanIkonKategori>[
  _PilihanIkonKategori('restaurant', 'Makanan', Icons.restaurant),
  _PilihanIkonKategori('directions_car', 'Mobil', Icons.directions_car),
  _PilihanIkonKategori('shopping_bag', 'Belanja', Icons.shopping_bag),
  _PilihanIkonKategori('receipt_long', 'Tagihan', Icons.receipt_long),
  _PilihanIkonKategori('medical_services', 'Kesehatan', Icons.medical_services),
  _PilihanIkonKategori('school', 'Pendidikan', Icons.school),
  _PilihanIkonKategori('movie', 'Hiburan', Icons.movie),
  _PilihanIkonKategori('payments', 'Gaji', Icons.payments),
  _PilihanIkonKategori('redeem', 'Hadiah', Icons.redeem),
  _PilihanIkonKategori('home', 'Rumah', Icons.home),
  _PilihanIkonKategori('pets', 'Hewan', Icons.pets),
  _PilihanIkonKategori('sports_soccer', 'Olahraga', Icons.sports_soccer),
  _PilihanIkonKategori('phone_android', 'Telepon', Icons.phone_android),
  _PilihanIkonKategori('local_cafe', 'Kafe', Icons.local_cafe),
  _PilihanIkonKategori('fastfood', 'Makanan cepat saji', Icons.fastfood),
  _PilihanIkonKategori(
    'local_grocery_store',
    'Bahan pokok',
    Icons.local_grocery_store,
  ),
  _PilihanIkonKategori('agriculture', 'Pertanian', Icons.agriculture),
  _PilihanIkonKategori('yard', 'Perkebunan', Icons.yard),
  _PilihanIkonKategori('eco', 'Tanaman', Icons.eco),
  _PilihanIkonKategori('grass', 'Hasil kebun', Icons.grass),
  _PilihanIkonKategori('water_drop', 'Air', Icons.water_drop),
  _PilihanIkonKategori('electric_bolt', 'Listrik', Icons.electric_bolt),
  _PilihanIkonKategori('wifi', 'Internet', Icons.wifi),
  _PilihanIkonKategori('lightbulb', 'Perlengkapan', Icons.lightbulb),
  _PilihanIkonKategori(
    'cleaning_services',
    'Kebersihan',
    Icons.cleaning_services,
  ),
  _PilihanIkonKategori('weekend', 'Furnitur', Icons.weekend),
  _PilihanIkonKategori('build', 'Perbaikan', Icons.build),
  _PilihanIkonKategori('directions_bus', 'Bus', Icons.directions_bus),
  _PilihanIkonKategori('two_wheeler', 'Motor', Icons.two_wheeler),
  _PilihanIkonKategori('directions_bike', 'Sepeda', Icons.directions_bike),
  _PilihanIkonKategori('flight', 'Pesawat', Icons.flight),
  _PilihanIkonKategori('train', 'Kereta', Icons.train),
  _PilihanIkonKategori('local_taxi', 'Taksi', Icons.local_taxi),
  _PilihanIkonKategori('work', 'Pekerjaan', Icons.work),
  _PilihanIkonKategori('account_balance', 'Bank', Icons.account_balance),
  _PilihanIkonKategori('savings', 'Tabungan', Icons.savings),
  _PilihanIkonKategori('trending_up', 'Investasi', Icons.trending_up),
  _PilihanIkonKategori('sell', 'Penjualan', Icons.sell),
  _PilihanIkonKategori('point_of_sale', 'Kasir', Icons.point_of_sale),
  _PilihanIkonKategori(
    'shopping_cart',
    'Keranjang belanja',
    Icons.shopping_cart,
  ),
  _PilihanIkonKategori('card_giftcard', 'Voucher', Icons.card_giftcard),
  _PilihanIkonKategori('music_note', 'Musik', Icons.music_note),
  _PilihanIkonKategori('fitness_center', 'Kebugaran', Icons.fitness_center),
  _PilihanIkonKategori('child_care', 'Anak', Icons.child_care),
  _PilihanIkonKategori(
    'volunteer_activism',
    'Donasi',
    Icons.volunteer_activism,
  ),
  _PilihanIkonKategori('computer', 'Teknologi', Icons.computer),
  _PilihanIkonKategori('brush', 'Kecantikan', Icons.brush),
  _PilihanIkonKategori('beach_access', 'Liburan', Icons.beach_access),
  _PilihanIkonKategori('local_hospital', 'Rumah sakit', Icons.local_hospital),
  _PilihanIkonKategori('construction', 'Bangunan', Icons.construction),
  _PilihanIkonKategori('storefront', 'Toko', Icons.storefront),
  _PilihanIkonKategori('event', 'Acara', Icons.event),
  _PilihanIkonKategori('library_books', 'Buku', Icons.library_books),
  _PilihanIkonKategori('security', 'Asuransi', Icons.security),
  _PilihanIkonKategori('camera_alt', 'Fotografi', Icons.camera_alt),
  _PilihanIkonKategori('category', 'Lainnya', Icons.category),
];

class _PemformatNominalInput extends TextInputFormatter {
  const _PemformatNominalInput();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final formatted = digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );

    int digitCountBefore(int offset) {
      final posisi = offset < 0
          ? newValue.text.length
          : offset.clamp(0, newValue.text.length).toInt();
      return newValue.text
          .substring(0, posisi)
          .replaceAll(RegExp(r'\D'), '')
          .length;
    }

    int offsetForDigitCount(int count) {
      if (count == 0) return 0;
      var digitCount = 0;
      for (var index = 0; index < formatted.length; index++) {
        if (RegExp(r'\d').hasMatch(formatted[index]) && ++digitCount == count) {
          return index + 1;
        }
      }
      return formatted.length;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection(
        baseOffset: offsetForDigitCount(
          digitCountBefore(newValue.selection.baseOffset),
        ),
        extentOffset: offsetForDigitCount(
          digitCountBefore(newValue.selection.extentOffset),
        ),
      ),
      composing: TextRange.empty,
    );
  }
}

class _ItemGrafik {
  const _ItemGrafik(this.label, this.nilai, this.warna);

  final String label;
  final int nilai;
  final Color warna;
}

class _AnimasiGrafik extends StatefulWidget {
  const _AnimasiGrafik({
    required this.data,
    required this.builder,
    this.tabIndex,
  });

  final List<Object?> data;
  final Widget Function(BuildContext, Animation<double>) builder;
  final int? tabIndex;

  @override
  State<_AnimasiGrafik> createState() => _AnimasiGrafikState();
}

class _AnimasiGrafikState extends State<_AnimasiGrafik>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animasi;
  TabController? _tabController;
  bool _aktif = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _animasi = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tabController = widget.tabIndex == null
        ? null
        : DefaultTabController.of(context);
    if (_tabController != tabController) {
      _tabController?.removeListener(_ubahTab);
      _tabController = tabController;
      _tabController?.addListener(_ubahTab);
    }
    _ubahTab();
  }

  @override
  void didUpdateWidget(_AnimasiGrafik oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tabIndex != oldWidget.tabIndex) _ubahTab();
    if (_aktif && !listEquals(widget.data, oldWidget.data)) {
      _controller.forward(from: 0);
    }
  }

  void _ubahTab() {
    final aktif =
        widget.tabIndex == null || _tabController?.index == widget.tabIndex;
    if (_aktif == aktif) return;
    _aktif = aktif;
    if (aktif) {
      _controller.forward(from: 0);
    } else {
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _tabController?.removeListener(_ubahTab);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(
    context,
    MediaQuery.disableAnimationsOf(context)
        ? const AlwaysStoppedAnimation(1.0)
        : _animasi,
  );
}

class _RingkasanArusKas {
  const _RingkasanArusKas({
    required this.label,
    required this.jumlahTransaksi,
    required this.total,
  });

  final String label;
  final int jumlahTransaksi;
  final int total;
}

class _PosisiKeteranganGrafik {
  const _PosisiKeteranganGrafik({
    required this.index,
    required this.sudut,
    required this.kanan,
    required this.posisiY,
  });

  final int index;
  final double sudut;
  final bool kanan;
  final double posisiY;
}

class _DiagramLingkarArusKasPainter extends CustomPainter {
  const _DiagramLingkarArusKasPainter({
    required this.porsi,
    required this.warna,
    required this.adaTransaksi,
    required this.radius,
    required this.warnaLatar,
    required this.keterangan,
    required this.progres,
  });

  final List<double> porsi;
  final List<Color> warna;
  final bool adaTransaksi;
  final double radius;
  final Color warnaLatar;
  final List<_PosisiKeteranganGrafik> keterangan;
  final double progres;

  @override
  void paint(Canvas canvas, Size size) {
    final pusat = Offset(size.width / 2, size.height / 2);
    final rect = Rect.fromCircle(center: pusat, radius: radius);
    if (!adaTransaksi) {
      canvas.drawCircle(
        pusat,
        radius,
        Paint()..color = const Color(0xFFE0E0E0),
      );
      canvas.drawCircle(pusat, radius * 0.5, Paint()..color = warnaLatar);
      return;
    }

    var sudutAwal = -math.pi / 2;
    var sisaSapuan = progres * 2 * math.pi;
    for (var index = 0; index < porsi.length; index++) {
      final sapuan = porsi[index] * 2 * math.pi;
      final sapuanTerlihat = math.min(sapuan, math.max(0.0, sisaSapuan));
      if (sapuanTerlihat > 0) {
        canvas.drawArc(
          rect,
          sudutAwal,
          sapuanTerlihat,
          true,
          Paint()..color = warna[index % warna.length],
        );
      }
      sudutAwal += sapuan;
      sisaSapuan -= sapuan;
    }

    canvas.drawCircle(pusat, radius * 0.5, Paint()..color = warnaLatar);

    final penaGaris = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;
    for (final item in keterangan) {
      final arah = Offset(math.cos(item.sudut), math.sin(item.sudut));
      final titikMulai = pusat + arah * (radius + 1);
      final radiusGaris = radius + 10;
      final titikLuar = pusat + arah * radiusGaris;
      final jalur = Path()
        ..moveTo(titikMulai.dx, titikMulai.dy)
        ..lineTo(titikLuar.dx, titikLuar.dy);
      final xBelok = pusat.dx + (item.kanan ? radius + 14 : -radius - 14);
      final xLabel = pusat.dx + (item.kanan ? radius + 22 : -radius - 22);
      jalur
        ..lineTo(xBelok, item.posisiY)
        ..lineTo(xLabel, item.posisiY);
      penaGaris.color = warna[item.index % warna.length].withValues(
        alpha: progres,
      );
      canvas.drawPath(jalur, penaGaris);
    }
  }

  @override
  bool shouldRepaint(_DiagramLingkarArusKasPainter oldDelegate) =>
      porsi != oldDelegate.porsi ||
      warna != oldDelegate.warna ||
      adaTransaksi != oldDelegate.adaTransaksi ||
      radius != oldDelegate.radius ||
      warnaLatar != oldDelegate.warnaLatar ||
      keterangan != oldDelegate.keterangan ||
      progres != oldDelegate.progres;
}
