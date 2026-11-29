import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../peluang/map_toko_screen.dart';
import '../akun/uang_tani.dart';
import '../akun/catatan_aktivitas.dart';
import '../akun/pasar_tani.dart';
import '../akun/notifikasi.dart';
import '../services/bmkg_weather_service.dart';
import '../services/app_store.dart';
import '../services/notif_store.dart';
import '../theme/app_theme.dart';
import '../widgets/fx.dart';
import '../services/firebase_service.dart';

class BerandaScreen extends StatefulWidget {
  final Function(int)? onNavigateToTab;

  const BerandaScreen({super.key, this.onNavigateToTab});

  @override
  State<BerandaScreen> createState() => _BerandaScreenState();
}

class _BerandaScreenState extends State<BerandaScreen> {
  final String _selectedLocation = '📍 Lokasi Saya (GPS)';
  late Future<BmkgWeatherData> _weatherFuture;
  double _refreshTurns = 0;

  @override
  void initState() {
    super.initState();
    _loadBmkgWeather();
    FirebaseService.seedInitialFirestoreCollections();
  }

  void _loadBmkgWeather() {
    setState(() {
      _weatherFuture = BmkgWeatherService.fetchLiveWeather(location: _selectedLocation);
    });
  }

  Future<void> _refreshBmkgWeather() async {
    _loadBmkgWeather();
    try {
      await _weatherFuture;
    } catch (_) {
      // Data fallback tetap ditampilkan oleh FutureBuilder.
    }
  }

  void _openNotifikasi() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const NotifikasiScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        backgroundColor: AppColors.cream,
        body: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: RefreshIndicator(
            color: AppColors.forestMid,
            edgeOffset: MediaQuery.paddingOf(context).top + 8,
            onRefresh: _refreshBmkgWeather,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(context, store),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                    child: _buildContent(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  //  HEADER RINGKAS: sapaan + cuaca satu baris
  // ------------------------------------------------------------

  Widget _buildHeader(BuildContext context, AppStore store) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
      child: Stack(
        children: [
          const Positioned.fill(child: AuroraBackground()),
          const Positioned.fill(child: LeafField(count: 6)),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 12, 18),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Reveal(
                          from: const Offset(0, 0.3),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      'Halo, ${store.profile.name}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const WavingHand(size: 21),
                                ],
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Semangat, hari baru untuk bertani!',
                                style: TextStyle(color: Colors.white70, fontSize: 12.5),
                              ),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Perbarui cuaca',
                        icon: AnimatedRotation(
                          turns: _refreshTurns,
                          duration: const Duration(milliseconds: 600),
                          curve: Curves.easeOutCubic,
                          child: const Icon(Icons.refresh_rounded, color: Colors.white),
                        ),
                        onPressed: () {
                          setState(() => _refreshTurns += 1);
                          _refreshBmkgWeather();
                        },
                      ),
                      ListenableBuilder(
                        listenable: NotifStore.instance,
                        builder: (context, _) {
                          final unread = NotifStore.instance.unreadCount;
                          return Stack(
                            alignment: Alignment.center,
                            children: [
                              IconButton(
                                tooltip: 'Notifikasi',
                                icon: const Icon(Icons.notifications_none_rounded, color: Colors.white),
                                onPressed: _openNotifikasi,
                              ),
                              // Penanda diam (tidak berkedip), hanya ada jika ada yang belum dibaca.
                              if (unread > 0)
                                Positioned(
                                  right: 11,
                                  top: 11,
                                  child: IgnorePointer(
                                    child: Container(
                                      width: 9,
                                      height: 9,
                                      decoration: BoxDecoration(
                                        color: Colors.redAccent,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: AppColors.forestMid, width: 1.5),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FutureBuilder<BmkgWeatherData>(
                      future: _weatherFuture,
                      builder: (context, snapshot) {
                        final Widget card;
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          card = _weatherSkeleton();
                        } else {
                          final weather = snapshot.data ??
                              BmkgWeatherData.fallback(location: _selectedLocation);
                          card = _weatherCard(weather);
                        }
                        return AnimatedSwitcher(
                          duration: const Duration(milliseconds: 450),
                          switchInCurve: Curves.easeOut,
                          child: card,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _weatherCard(BmkgWeatherData weather) {
    return GlassCard(
      key: const ValueKey('weather'),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              WeatherGlyph(condition: weather.condition, size: 46),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CountUp(
                      value: weather.temperature.toDouble(),
                      decimals: 1,
                      suffix: '°C',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        height: 1.05,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${weather.condition} • ${weather.location}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _pill(Icons.water_drop_outlined, '${weather.humidity}% kelembapan'),
              _pill(Icons.air_rounded, 'Angin ${weather.windSpeed.toStringAsFixed(1)} km/jam'),
              _sourcePill(weather.isLive),
            ],
          ),
        ],
      ),
    );
  }

  Widget _weatherSkeleton() {
    Widget bar(double w, double h, [double r = 8]) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(r),
          ),
        );

    return GlassCard(
      key: const ValueKey('loading'),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Shimmer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        bar(110, 28),
                        const SizedBox(height: 8),
                        bar(170, 12),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: bar(double.infinity, 28, 12)),
                    const SizedBox(width: 8),
                    Expanded(child: bar(double.infinity, 28, 12)),
                    const SizedBox(width: 8),
                    Expanded(child: bar(double.infinity, 28, 12)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Menghubungkan ke BMKG...',
            style: TextStyle(color: Colors.white70, fontSize: 12.5),
          ),
        ],
      ),
    );
  }

  Widget _pill(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 14),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sourcePill(bool live) {
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 2, 10, 2),
      decoration: BoxDecoration(
        color: AppColors.lime,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const PulseDot(color: Color(0xFF1B8A3F), size: 6),
          const SizedBox(width: 2),
          Text(
            live ? 'BMKG Realtime' : 'Data BMKG Terkini',
            style: const TextStyle(
              color: AppColors.forest,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  //  ISI: kartu fitur (di atas), banner pupuk, pemberitahuan
  // ------------------------------------------------------------

  Widget _buildContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Banner Cari Pupuk
        Reveal(
          delay: const Duration(milliseconds: 100),
          child: Pressable(
            scale: 0.97,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const MapTokoScreen()),
              );
            },
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.moss.withValues(alpha: 0.30),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: SheenSweep(
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.moss, AppColors.forestMid],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.storefront_rounded, color: AppColors.lime, size: 28),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Cari Pupuk',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Temukan kios pupuk terdekat & cek stok tersedia',
                                style: TextStyle(fontSize: 12, color: Colors.white70),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white70, size: 16),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),
        const Text(
          'Teman Bertanimu',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: AppColors.forestMid,
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 3,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.95,
          children: [
            _featureItem(
              0,
              title: 'Peluang Tani',
              icon: Icons.eco_outlined,
              color: const Color(0xFF89D7B7),
              iconColor: AppColors.forestMid,
              onTap: () {
                if (widget.onNavigateToTab != null) widget.onNavigateToTab!(1);
              },
            ),
            _featureItem(
              1,
              title: 'TaniCare',
              icon: Icons.qr_code_scanner_rounded,
              color: const Color(0xFFE0F2FE),
              iconColor: Colors.blue.shade700,
              onTap: () {
                if (widget.onNavigateToTab != null) widget.onNavigateToTab!(2);
              },
            ),
            _featureItem(
              2,
              title: 'Ruang Tani',
              icon: Icons.forum_outlined,
              color: const Color(0xFFFEF3C7),
              iconColor: Colors.amber.shade800,
              onTap: () {
                if (widget.onNavigateToTab != null) widget.onNavigateToTab!(3);
              },
            ),
            _featureItem(
              3,
              title: 'Uang Tani',
              icon: Icons.account_balance_wallet_outlined,
              color: const Color(0xFF89D7B7),
              iconColor: Colors.green.shade700,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const UangTaniScreen()),
                );
              },
            ),
            _featureItem(
              4,
              title: 'Catatan Tani',
              icon: Icons.assignment_outlined,
              color: const Color(0xFFF3E8FF),
              iconColor: Colors.purple.shade700,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const CatatanAktivitasScreen()),
                );
              },
            ),
            _featureItem(
              5,
              title: 'Pasar Tani',
              icon: Icons.storefront_outlined,
              color: const Color(0xFFFFE4E6),
              iconColor: Colors.red,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const PasarTaniScreen()),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 26),

        _buildNotifications(),
        const SizedBox(height: 22),

        // Rekomendasi pertanian BMKG
        FutureBuilder<BmkgWeatherData>(
          future: _weatherFuture,
          builder: (context, snapshot) {
            final weather = snapshot.data ??
                BmkgWeatherData.fallback(location: _selectedLocation);
            return Reveal(
              delay: const Duration(milliseconds: 800),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: AppShadows.card,
                  border: Border.all(color: AppColors.mint.withValues(alpha: 0.55)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [AppColors.moss, AppColors.forestMid],
                        ),
                      ),
                      child: const Icon(Icons.cloud_sync, color: AppColors.lime, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Rekomendasi Pertanian BMKG (${weather.condition})',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.forestMid,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            weather.recommendation,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF3C5A4D),
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  //  PEMBERITAHUAN (3 terbaru, hanya di dalam aplikasi)
  // ------------------------------------------------------------

  Widget _buildNotifications() {
    return ListenableBuilder(
      listenable: NotifStore.instance,
      builder: (context, _) {
        final store = NotifStore.instance;
        final items = store.visibleItems.take(3).toList();
        final unread = store.unreadCount;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'Pemberitahuan',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppColors.forestMid,
                  ),
                ),
                if (unread > 0) ...[
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.moss,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$unread baru',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                Pressable(
                  onTap: _openNotifikasi,
                  scale: 0.94,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      'Lihat semua',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.moss,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (items.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: AppShadows.card,
                ),
                child: const Row(
                  children: [
                    Icon(Icons.notifications_off_outlined, color: AppColors.moss),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Tidak ada pemberitahuan. Semua tenang.',
                        style: TextStyle(fontSize: 13, color: Color(0xFF4B5563)),
                      ),
                    ),
                  ],
                ),
              )
            else
              for (int i = 0; i < items.length; i++)
                Reveal(
                  key: ObjectKey(items[i]),
                  delay: Duration(milliseconds: 600 + i * 90),
                  from: const Offset(0, 0.15),
                  child: _notifTile(items[i]),
                ),
          ],
        );
      },
    );
  }

  Widget _notifTile(NotifikasiItem item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Pressable(
        scale: 0.98,
        onTap: () {
          NotifStore.instance.markRead(item);
          _openNotifikasi();
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppShadows.card,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: item.color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(item.icon, color: item.color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.forestMid,
                            ),
                          ),
                        ),
                        if (item.isNew)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(left: 6),
                            decoration: const BoxDecoration(
                              color: AppColors.moss,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.desc,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: Color(0xFF4B5563), height: 1.3),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.time,
                      style: const TextStyle(fontSize: 10.5, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _featureItem(
    int index, {
    required String title,
    required IconData icon,
    required Color color,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return Reveal(
      delay: Duration(milliseconds: 200 + index * 70),
      from: const Offset(0, 0.25),
      child: Pressable(
        onTap: onTap,
        scale: 0.93,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [color, color.withValues(alpha: 0.55)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF374151),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
