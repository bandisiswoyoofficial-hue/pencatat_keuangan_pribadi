part of '../aplikasi_keuangan.dart';

extension _TampilanHalamanUtama on _HalamanUtamaState {
  Widget _buildHalamanUtama(BuildContext context) {
    final warnaAppBar = Theme.of(context).colorScheme.inversePrimary;
    final tanggalAwalPeriode = _tanggalAwalPeriode;
    final tanggalAkhirPeriode = _tanggalAkhirPeriodeEksklusif;
    final transaksiSemuaPeriode = _transaksiDalamRentang(
      tanggalAwalPeriode,
      tanggalAkhirPeriode,
    );
    final transaksiPemasukanPeriode = _transaksiArusKasPeriode(
      transaksiSemuaPeriode,
      'pemasukan',
    );
    final transaksiPengeluaranPeriode = _transaksiArusKasPeriode(
      transaksiSemuaPeriode,
      'pengeluaran',
    );
    final totalMasukPeriode = _hitungArusKas(transaksiPemasukanPeriode);
    final totalKeluarPeriode = _hitungArusKas(transaksiPengeluaranPeriode);
    final sisaSaldoPeriode = totalMasukPeriode - totalKeluarPeriode;
    final totalHutangPeriode = _hitungSaldoTagihanPadaTanggal(
      'hutang',
      tanggalAkhirPeriode,
    );
    final totalPiutangPeriode = _hitungSaldoTagihanPadaTanggal(
      'piutang',
      tanggalAkhirPeriode,
    );
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        bottom: _memulihkanOtomatis
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(),
              )
            : null,
        title: judulAppBarBerikon(
          switch (_tabAktif) {
            0 => Icons.bar_chart,
            1 => Icons.account_balance_wallet_outlined,
            2 => Icons.receipt_long_outlined,
            4 => Icons.storefront_outlined,
            _ => Icons.account_balance_outlined,
          },
          Text.label(switch (_tabAktif) {
            0 => 'Dashboard Laporan',
            1 => 'Arus Kas Harian',
            2 => 'Hutang & Piutang',
            4 => 'Toko',
            _ => 'Rekening',
          }),
        ),
        actions: [
          IconButton(
            key: const Key('menu-pengguna'),
            tooltip: teksLokal(context, 'Menu pengguna'),
            color:
                ThemeData.estimateBrightnessForColor(warnaAppBar) ==
                    Brightness.dark
                ? Colors.indigo.shade100
                : Colors.indigo.shade900,
            onPressed: _bukaMenuPengguna,
            icon: FotoProfilAkun(
              layanan: _layananAkun,
              ukuran: 34,
              versi: _versiFotoProfil,
            ),
          ),
        ],
        backgroundColor: warnaAppBar,
      ),
      body: _tabAktif == 0
          ? _AnimasiGrafik(
              data: [
                _modePeriode,
                totalHutangPeriode,
                totalPiutangPeriode,
                ..._dataAnimasiGrafik(transaksiSemuaPeriode),
              ],
              builder: (context, animasi) => _buildDashboard(
                totalMasuk: totalMasukPeriode,
                totalKeluar: totalKeluarPeriode,
                sisaSaldo: sisaSaldoPeriode,
                totalHutang: totalHutangPeriode,
                totalPiutang: totalPiutangPeriode,
                transaksiPemasukan: transaksiPemasukanPeriode,
                transaksiPengeluaran: transaksiPengeluaranPeriode,
                animasi: animasi,
              ),
            )
          : _tabAktif == 4
          ? AbsorbPointer(
              absorbing: _memuatUlangKatalog,
              child: _buildTabToko(),
            )
          : _tabAktif == 3
          ? _buildTabRekening()
          : _tabAktif == 1
          ? _buildTabTransaksiHarian()
          : _buildTabHutang(),
      floatingActionButton: _tabAktif == 0
          ? null
          : FloatingActionButton(
              onPressed: _tabAktif == 4
                  ? (_memuatUlangKatalog ? null : _tampilkanFormPenjualan)
                  : _tabAktif == 3
                  ? _tampilkanFormRekening
                  : _tampilkanFormTambah,
              tooltip: teksLokal(
                context,
                _tabAktif == 4
                    ? 'Tambah penjualan'
                    : _tabAktif == 3
                    ? 'Tombol tambah rekening'
                    : 'Tambah catatan',
              ),
              child: const Icon(Icons.add),
            ),
      bottomNavigationBar: LayoutBuilder(
        builder: (context, constraints) {
          final destinations = [
            NavigationDestination(
              icon: Icon(
                Icons.bar_chart,
                color: _warnaIkon(context, Colors.blue),
              ),
              label: teksLokal(context, 'Navigasi: Dashboard'),
            ),
            NavigationDestination(
              icon: Icon(
                Icons.account_balance_wallet,
                color: _warnaIkon(context, Colors.green),
              ),
              label: teksLokal(context, 'Navigasi: Arus Kas'),
            ),
            NavigationDestination(
              icon: Icon(
                Icons.handshake,
                color: _warnaIkon(context, Colors.deepOrange),
              ),
              label: teksLokal(context, 'Navigasi: Hutang'),
            ),
            NavigationDestination(
              icon: Icon(
                Icons.account_balance,
                color: _warnaIkon(context, Colors.purple),
              ),
              label: teksLokal(context, 'Navigasi: Rekening'),
            ),
            if (_modeToko)
              NavigationDestination(
                icon: Icon(
                  Icons.storefront,
                  color: _warnaIkon(context, Colors.teal),
                ),
                label: teksLokal(context, 'Toko'),
              ),
          ];
          final labels = destinations.map((item) => item.label).toList();
          final style = Theme.of(context).textTheme.labelMedium!;
          final scaler = MediaQuery.textScalerOf(context)
              .clamp(maxScaleFactor: 1.3);
          final batasLebar = math.max(
            0.0,
            constraints.maxWidth / labels.length - 8,
          );

          bool labelMuat(double ukuran) {
            for (final label in labels) {
              final painter = TextPainter(
                text: TextSpan(
                  text: label,
                  style: style.copyWith(fontSize: ukuran),
                ),
                textDirection: Directionality.of(context),
                textScaler: scaler,
                locale: Localizations.localeOf(context),
              )..layout();
              final muat = painter.width <= batasLebar;
              painter.dispose();
              if (!muat) return false;
            }
            return true;
          }

          final ukuranAwal = style.fontSize ?? 12;
          var ukuranLabel = ukuranAwal;
          if (!labelMuat(ukuranAwal)) {
            var minimum = 0.0;
            var maksimum = ukuranAwal;
            for (var i = 0; i < 12; i++) {
              final tengah = (minimum + maksimum) / 2;
              if (labelMuat(tengah)) {
                minimum = tengah;
              } else {
                maksimum = tengah;
              }
            }
            ukuranLabel = minimum;
          }

          final warna = Theme.of(context).colorScheme;
          return NavigationBar(
            selectedIndex: _tabAktif,
            onDestinationSelected: (idx) =>
                _perbaruiTampilan(() => _tabAktif = idx),
            labelTextStyle: WidgetStateProperty.resolveWith(
              (states) => style.copyWith(
                fontSize: ukuranLabel,
                color: states.contains(WidgetState.selected)
                    ? warna.onSurface
                    : warna.onSurfaceVariant,
              ),
            ),
            destinations: destinations,
          );
        },
      ),
    );
  }
}
