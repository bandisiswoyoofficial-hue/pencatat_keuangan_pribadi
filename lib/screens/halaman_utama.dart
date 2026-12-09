part of 'aplikasi_keuangan.dart';

class HalamanUtama extends StatefulWidget {
  const HalamanUtama({
    super.key,
    this.muatTransaksi,
    this.muatAngsuran,
    this.muatPembayaranKelompok,
    this.muatJadwalAngsuran,
    this.simpanTransaksi,
    this.ubahTransaksi,
    this.hapusTransaksi,
    this.ubahNamaOrangTagihan,
    this.hapusTagihanOrang,
    this.catatArusTagihan,
    this.simpanAngsuran,
    this.simpanAngsuranDenganMetadata,
    this.aturJadwalAngsuran,
    this.ubahAngsuran,
    this.hapusAngsuran,
    this.hapusPembayaranNonCicilan,
    this.ubahStatusLunas,
    required this.layananCadanganGoogle,
    this.layananAkunPengguna,
    required this.keamanan,
    required this.perbaruiKeamanan,
    required this.bahasa,
    required this.tema,
    required this.ukuranTeks,
    required this.jenisHuruf,
    required this.simpanPengaturan,
  });

  final PemuatanTransaksi? muatTransaksi;
  final PemuatanAngsuran? muatAngsuran;
  final PemuatanAngsuran? muatPembayaranKelompok;
  final PemuatanJadwalAngsuran? muatJadwalAngsuran;
  final PencatatanTransaksi? simpanTransaksi;
  final PerubahanTransaksi? ubahTransaksi;
  final PenghapusanTransaksi? hapusTransaksi;
  final PerubahanNamaOrangTagihan? ubahNamaOrangTagihan;
  final PenghapusanTagihanOrang? hapusTagihanOrang;
  final PencatatanArusTagihan? catatArusTagihan;
  final PencatatanAngsuran? simpanAngsuran;
  final SimpanAngsuranDenganMetadata? simpanAngsuranDenganMetadata;
  final AturJadwalAngsuran? aturJadwalAngsuran;
  final PerubahanAngsuran? ubahAngsuran;
  final PenghapusanAngsuran? hapusAngsuran;
  final PenghapusanPembayaranNonCicilan? hapusPembayaranNonCicilan;
  final PerubahanStatusLunas? ubahStatusLunas;
  final LayananCadanganGoogle layananCadanganGoogle;
  final LayananAkunPengguna? layananAkunPengguna;
  final AppSecurityService keamanan;
  final Future<void> Function() perbaruiKeamanan;
  final String bahasa;
  final String tema;
  final String ukuranTeks;
  final String jenisHuruf;
  final SimpanPengaturanTampilan simpanPengaturan;

  @override
  State<HalamanUtama> createState() => _HalamanUtamaState();
}

class _HalamanUtamaState extends State<HalamanUtama>
    with WidgetsBindingObserver {
  static const _saluranNotifikasi = MethodChannel(
    'com.example.pencatat_keuangan_pribadi/notifikasi',
  );
  static const List<Color> _warnaDiagram = [
    Colors.teal,
    Colors.deepOrange,
    Colors.blue,
    Colors.purple,
    Colors.green,
    Colors.amber,
    Colors.pink,
    Colors.indigo,
    Colors.cyan,
  ];

  final DBHelper _dbHelper = DBHelper();
  List<Map<String, dynamic>> _semuaData = [];
  List<Map<String, dynamic>> _semuaAngsuran = [];
  List<Map<String, dynamic>> _semuaPembayaranKelompok = [];
  List<Map<String, dynamic>> _semuaJadwalAngsuran = [];
  List<Map<String, dynamic>> _rekening = [
    {'id': 1, 'nama': 'Kas', 'saldo': 0},
  ];
  List<Map<String, dynamic>> _semuaTransfer = [];
  List<Map<String, dynamic>> _kategoriBuatan = [];
  List<Map<String, dynamic>> _penjualan = [];
  bool _memilihPenjualan = false;
  final Set<int> _penjualanTerpilih = {};
  List<Map<String, dynamic>> _produkJualan = [];
  bool _memuatUlangKatalog = false;
  bool _modeToko = false;
  int _versiModeToko = 0;
  var _versiKategori = 0;
  final Map<int, Future<List<Map<String, dynamic>>>> _riwayatCicilan = {};
  final Set<int> _menghapusTagihan = {};
  final Set<int> _menghapusPembayaran = {};
  final Set<int> _menghapusPembayaranKelompok = {};
  final Set<int> _menghapusTransaksiHarian = {};
  final Set<String> _kelompokTagihanDiproses = {};
  final ValueNotifier<int> _versiData = ValueNotifier(0);
  final ScrollController _scrollDashboard = ScrollController();
  int _tabAktif = 0;
  bool _lihatTagihanLunas = false;
  String _jenisGrafikTagihan = 'hutang';
  Future<void>? _imporNotifikasiBerjalan;
  int _generasiMuatData = 0;
  _ModePeriodeLaporan _modePeriode = _ModePeriodeLaporan.bulanan;
  int _tahunTerpilih = DateTime.now().year;
  final DateTime _bulanTerpilih = DateTime(
    DateTime.now().year,
    DateTime.now().month,
  );
  late final LayananAkunPengguna _layananAkun =
      widget.layananAkunPengguna ?? FirebaseAkunPengguna();
  late final LayananAutoBackup _autoBackup = LayananAutoBackup(
    drive: widget.layananCadanganGoogle,
    akun: _layananAkun,
    database: _dbHelper,
  );
  bool _memulihkanOtomatis = false;
  Future<void>? _prosesPemulihan;
  int _versiFotoProfil = 0;
  DateTimeRange? _rentangFilterTransaksi;
  int? _tahunTerbuka;
  String? _bulanTerbukaKey;
  late DateTimeRange _rentangKustom = DateTimeRange(
    start: DateTime(DateTime.now().year, DateTime.now().month),
    end: DateTime.now(),
  );

  final NumberFormat _formatRupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  final NumberFormat _formatPersentase = NumberFormat('0.#', 'id_ID');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_muatModeToko());
    _saluranNotifikasi.setMethodCallHandler((call) async {
      if (call.method == 'notifikasiTransaksiBaru') {
        await _muatData();
      }
    });
    unawaited(_mulaiOtomatis());
  }

  Future<void> _muatModeToko() async {
    final versi = _versiModeToko;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted || versi != _versiModeToko) return;
      _perbaruiTampilan(() {
        _modeToko = prefs.getBool(kunciModeToko) ?? false;
        if (!_modeToko && _tabAktif == 4) _tabAktif = 0;
      });
    } catch (_) {
      if (mounted) {
        _laporkanKesalahanNotifikasi(
          teksLokal(context, 'Mode Toko gagal dimuat.'),
        );
      }
    }
  }

  Future<void> _simpanModeToko(bool aktif) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setBool(kunciModeToko, aktif)) {
      throw StateError('Mode Toko gagal disimpan.');
    }
    _versiModeToko++;
    if (!mounted) return;
    _perbaruiTampilan(() {
      _modeToko = aktif;
      if (!aktif && _tabAktif == 4) _tabAktif = 0;
    });
  }

  Future<void> _mulaiOtomatis() async {
    await _muatData();
    if (widget.muatTransaksi != null || !mounted) return;
    await _cekPemulihanOtomatis();
  }

  Future<void> _cekPemulihanOtomatis() async {
    if (widget.muatTransaksi != null) return;
    while (_prosesPemulihan != null) {
      await _prosesPemulihan;
    }
    if (!mounted) return;
    final proses = _jalankanPemulihanOtomatis();
    _prosesPemulihan = proses;
    try {
      await proses;
    } finally {
      _prosesPemulihan = null;
    }
  }

  Future<void> _jalankanPemulihanOtomatis() async {
    setState(() => _memulihkanOtomatis = true);
    try {
      if (await _autoBackup.cekDanPulihkanOtomatis()) {
        _riwayatCicilan.clear();
        await _muatData();
        if (mounted) setState(() => _versiFotoProfil++);
      }
    } finally {
      if (mounted) setState(() => _memulihkanOtomatis = false);
      _autoBackup.lanjutkanAntrean();
    }
  }

  Future<void> _muatDataSetelahPerubahan() async {
    if (widget.muatTransaksi == null) _autoBackup.jadwalkanAutoBackup();
    await _muatData();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _muatData();
      if (widget.muatTransaksi == null) _autoBackup.lanjutkanAntrean();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _saluranNotifikasi.setMethodCallHandler(null);
    _autoBackup.dispose();
    _versiData.dispose();
    _scrollDashboard.dispose();
    super.dispose();
  }

  void _ubahModePeriode(_ModePeriodeLaporan mode) {
    if (mode != _modePeriode && _scrollDashboard.hasClients) {
      _scrollDashboard.jumpTo(0);
    }
    _modePeriode = mode;
  }

  void _perbaruiTampilan(VoidCallback perubahan) {
    setState(perubahan);
    _versiData.value++;
  }

  @override
  Widget build(BuildContext context) => _buildHalamanUtama(context);
}
