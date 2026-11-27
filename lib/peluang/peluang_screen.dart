import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../akun/notifikasi.dart';
import '../services/bmkg_weather_service.dart';
import '../services/market_price_service.dart';
import 'map_picker_screen.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../widgets/fx.dart';

class PeluangScreen extends StatefulWidget {
  const PeluangScreen({super.key});

  @override
  State<PeluangScreen> createState() => _PeluangScreenState();
}

class _PeluangScreenState extends State<PeluangScreen> {
  int _selectedSubTab = 0; // 0: Rekomendasi, 1: Harga Pasar, 2: Cuaca
  String _selectedLocation = 'Kec. Tegalsari / Gubeng / Wonokromo, Surabaya Pusat, Kota Surabaya (-7.258, 112.752)';
  final TextEditingController _luasLahanController = TextEditingController(text: '1.000 m²');
  DateTime _selectedDate = DateTime(2024, 10, 15);

  final List<String> _subTabs = ['Rekomendasi', 'Harga Pasar', 'Cuaca'];

  late Future<BmkgWeatherData> _weatherFuture;
  late Future<List<MarketItem>> _marketFuture;

  @override
  void initState() {
    super.initState();
    _weatherFuture = BmkgWeatherService.fetchLiveWeather(location: _selectedLocation);
    _marketFuture = MarketPriceService.fetchLiveMarketPrices(region: _selectedLocation);
  }

  @override
  void dispose() {
    _luasLahanController.dispose();
    super.dispose();
  }

  void _changeLocation(String location) {
    setState(() {
      _selectedLocation = location;
      _weatherFuture = BmkgWeatherService.fetchLiveWeather(location: location);
      _marketFuture = MarketPriceService.fetchLiveMarketPrices(region: location);
    });
  }

  String _getDetailedAddress(double lat, double lon) {
    String zona = '';
    String kecamatan = '';

    if (lat > -7.24) {
      if (lon < 112.73) {
        zona = 'Surabaya Utara';
        kecamatan = 'Kec. Krembangan / Pabean Cantian / Semampir';
      } else if (lon < 112.77) {
        zona = 'Surabaya Pusat / Utara';
        kecamatan = 'Kec. Genteng / Simokerto / Kenjeran';
      } else {
        zona = 'Surabaya Timur';
        kecamatan = 'Kec. Mulyorejo / Bulak / Kenjeran';
      }
    } else if (lat > -7.30) {
      if (lon < 112.72) {
        zona = 'Surabaya Barat';
        kecamatan = 'Kec. Tandes / Sukomanunggal / Asemrowo';
      } else if (lon < 112.76) {
        zona = 'Surabaya Pusat';
        kecamatan = 'Kec. Tegalsari / Gubeng / Wonokromo';
      } else {
        zona = 'Surabaya Timur';
        kecamatan = 'Kec. Sukolilo / Tambaksari / Rungkut';
      }
    } else {
      if (lon < 112.71) {
        zona = 'Surabaya Barat';
        kecamatan = 'Kec. Lakarsantri / Pakal / Benowo';
      } else if (lon < 112.75) {
        zona = 'Surabaya Selatan';
        kecamatan = 'Kec. Wiyung / Karang Pilang / Gayungan / Jambangan';
      } else {
        zona = 'Surabaya Timur / Selatan';
        kecamatan = 'Kec. Gunung Anyar / Rungkut / Tenggilis Mejoyo';
      }
    }
    return '$kecamatan, $zona, Kota Surabaya (${lat.toStringAsFixed(3)}, ${lon.toStringAsFixed(3)})';
  }

  Future<void> _getGpsLocationForLahan() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('⚠️ Layanan GPS tidak aktif.')),
          );
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );

      final locName = _getDetailedAddress(position.latitude, position.longitude);
      _changeLocation(locName);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('📍 Lokasi terkini disesuaikan: $locName')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('⚠️ Gagal mendeteksi lokasi terkini.')),
        );
      }
    }
  }

  Future<void> _openMapPicker() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (context) => const MapPickerScreen()),
    );
    if (result != null) {
      _changeLocation(result);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('🗺️ Lokasi lahan dipilih dari peta: $result')),
        );
      }
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2023),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF2C5E4A),
              onPrimary: Colors.white,
              surface: Color(0xFFFFF4E1),
              onSurface: Color(0xFF132E25),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  String _getSoilTypeForLocation(String location) {
    if (location.toLowerCase().contains('bandung') || location.toLowerCase().contains('lembang')) {
      return 'Andosol / Humus Vulkanik (Sangat Subur)';
    } else if (location.toLowerCase().contains('garut')) {
      return 'Latosol / Humus Dataran Tinggi';
    } else {
      return 'Aluvial / Lempung Berpasir (Dataran Rendah)';
    }
  }

  List<Map<String, dynamic>> _getRecommendationsForLocation(String location) {
    if (location.toLowerCase().contains('bandung') || location.toLowerCase().contains('lembang')) {
      return [
        {
          'cropName': 'Wortel Lokal Super',
          'matchPercentage': 96,
          'duration': '90-100 Hari',
          'profit': 'Tinggi (Rp 18jt/musim)',
          'weatherSuitability': 'Sangat cocok dengan suhu sejuk dataran tinggi Lembang.',
        },
        {
          'cropName': 'Selada Keriting',
          'matchPercentage': 91,
          'duration': '45-50 Hari',
          'profit': 'Cepat Panen (Rp 12jt/musim)',
          'weatherSuitability': 'Optimal pada kelembapan dan suhu sejuk pegunungan.',
        },
      ];
    } else {
      return [
        {
          'cropName': 'Tomat Arthaloka',
          'matchPercentage': 94,
          'duration': '60-70 Hari',
          'profit': 'Tinggi (Rp 15jt/musim)',
          'weatherSuitability': 'Sangat cocok dengan suhu hangat dan irigasi teratur.',
        },
        {
          'cropName': 'Cabai Merah Keriting',
          'matchPercentage': 88,
          'duration': '90-100 Hari',
          'profit': 'Sangat Tinggi (Rp 25jt/musim)',
          'weatherSuitability': 'Cocok di dataran rendah, pastikan drainase lahan terjaga.',
        },
      ];
    }
  }

  double _marketTurns = 0;
  double _weatherTurns = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                child: TweenAnimationBuilder<double>(
                  key: ValueKey<int>(_selectedSubTab),
                  tween: Tween<double>(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutCubic,
                  builder: (context, v, child) => Opacity(
                    opacity: v,
                    child: Transform.translate(
                      offset: Offset(0, 18 * (1 - v)),
                      child: child,
                    ),
                  ),
                  child: _buildTabBody(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  //  HEADER + SEGMENTED CONTROL
  // ------------------------------------------------------------

  Widget _buildHeader(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
      child: Stack(
        children: [
          const Positioned.fill(child: AuroraBackground(intensity: 0.9)),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 12, 18),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Rencana Tanam',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Rencanakan hari ini, panen lebih baik',
                              style: TextStyle(fontSize: 12.5, color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Notifikasi',
                        icon: const Icon(Icons.notifications_none_rounded, color: Colors.white),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const NotifikasiScreen()),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _buildSegmented(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmented() {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth / _subTabs.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                left: w * _selectedSubTab,
                top: 0,
                bottom: 0,
                width: w,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.18),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  for (int i = 0; i < _subTabs.length; i++)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (i == _selectedSubTab) return;
                          HapticFeedback.selectionClick();
                          setState(() {
                            _selectedSubTab = i;
                          });
                        },
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 250),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: i == _selectedSubTab ? AppColors.forestMid : Colors.white,
                            ),
                            child: Text(_subTabs[i]),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTabBody() {
    switch (_selectedSubTab) {
      case 1:
        return _buildHargaPasar();
      case 2:
        return _buildCuaca();
      default:
        return _buildRekomendasi();
    }
  }

  Widget _card({
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(18),
  }) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppShadows.card,
      ),
      child: child,
    );
  }

  // ------------------------------------------------------------
  //  TAB 0: REKOMENDASI
  // ------------------------------------------------------------

  InputDecoration _fieldDecoration() {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c, width: w),
        );
    return InputDecoration(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      filled: true,
      fillColor: const Color(0xFFF6F8F6),
      border: border(Colors.grey.shade300),
      enabledBorder: border(Colors.grey.shade300),
      focusedBorder: border(AppColors.moss, 1.8),
    );
  }

  Widget _buildRekomendasi() {
    final soilType = _getSoilTypeForLocation(_selectedLocation);
    final recommendations = _getRecommendationsForLocation(_selectedLocation);
    final formattedDate =
        '${_selectedDate.day} ${_getMonthName(_selectedDate.month)} ${_selectedDate.year}';
    const labelStyle = TextStyle(
      fontSize: 12,
      color: Color(0xFF6B7280),
      fontWeight: FontWeight.w600,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AppColors.mint.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.edit_location_alt_outlined,
                      color: AppColors.forestMid,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Informasi Lahan',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.forestMid,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Text('Lokasi Lahan', style: labelStyle),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF6EF),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.mint.withValues(alpha: 0.6)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.location_on, color: AppColors.moss, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            layoutBuilder: (current, previous) => Stack(
                              alignment: Alignment.centerLeft,
                              children: [...previous, if (current != null) current],
                            ),
                            child: Text(
                              _selectedLocation,
                              key: ValueKey<String>(_selectedLocation),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.forestMid,
                                height: 1.3,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _getGpsLocationForLahan,
                            icon: const Icon(Icons.my_location, size: 14),
                            label: const Text('Sesuaikan Lokasi Terkini'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.moss,
                              side: const BorderSide(color: AppColors.moss),
                              textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _openMapPicker,
                            icon: const Icon(Icons.map, size: 14),
                            label: const Text('Pilih di Maps'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.moss,
                              foregroundColor: Colors.white,
                              textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Luas Lahan', style: labelStyle),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _luasLahanController,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.forestMid,
                          ),
                          decoration: _fieldDecoration(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Tanggal Tanam', style: labelStyle),
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: _pickDate,
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF6F8F6),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    formattedDate,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.forestMid,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.calendar_month_outlined,
                                  size: 18,
                                  color: AppColors.moss,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              _analyzeButton(),
            ],
          ),
        ),
        const SizedBox(height: 26),
        const Text(
          'Rekomendasi Tanaman',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.forestMid,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Berdasarkan kondisi cuaca BMKG & wilayah lahanmu',
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.moss.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              const Icon(Icons.terrain_rounded, size: 20, color: AppColors.moss),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Estimasi Jenis Tanah: $soilType',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.forestMid,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (int i = 0; i < recommendations.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Reveal(
              delay: Duration(milliseconds: 150 + i * 130),
              child: _recommendationCard(
                cropName: recommendations[i]['cropName'],
                matchPercentage: recommendations[i]['matchPercentage'],
                duration: recommendations[i]['duration'],
                profit: recommendations[i]['profit'],
                weatherSuitability: recommendations[i]['weatherSuitability'],
              ),
            ),
          ),
      ],
    );
  }

  Widget _analyzeButton() {
    return Pressable(
      scale: 0.97,
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✨ Analisis lahan dan rekomendasi tanam diperbarui!')),
        );
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.forestMid.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SheenSweep(
            child: Container(
              height: 52,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.forestMid, AppColors.moss],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.auto_awesome_rounded, color: AppColors.lime, size: 20),
                  SizedBox(width: 10),
                  Text(
                    'Analisis Kesesuaian Lahan',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _recommendationCard({
    required String cropName,
    required int matchPercentage,
    required String duration,
    required String profit,
    required String weatherSuitability,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _MatchRing(percent: matchPercentage),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cropName,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.forestMid,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    _iconText(Icons.timer_outlined, duration, Colors.grey.shade600, FontWeight.w500),
                    _iconText(Icons.trending_up_rounded, profit, Colors.green.shade700, FontWeight.w700),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  weatherSuitability,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF428475),
                    fontWeight: FontWeight.w500,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconText(IconData icon, String text, Color color, FontWeight weight) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            style: TextStyle(fontSize: 12, fontWeight: weight, color: color),
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  //  TAB 1: HARGA PASAR
  // ------------------------------------------------------------

  Widget _buildHargaPasar() {
    return FutureBuilder<List<MarketItem>>(
      future: _marketFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _marketSkeleton();
        }
        final items = snapshot.data ?? [];
        final now = DateTime.now();
        final timeStr =
            '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')} WIB';

        return _card(
          padding: const EdgeInsets.fromLTRB(18, 14, 8, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Harga Komoditas Pasar Hari Ini',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.forestMid,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const PulseDot(color: Color(0xFF1B8A3F), size: 5),
                              const SizedBox(width: 2),
                              Flexible(
                                child: Text(
                                  'Live Realtime API • Diperbarui $timeStr',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF047857),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    icon: AnimatedRotation(
                      turns: _marketTurns,
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeOutCubic,
                      child: const Icon(Icons.refresh_rounded, size: 22, color: AppColors.moss),
                    ),
                    tooltip: 'Perbarui Harga Realtime',
                    onPressed: () {
                      setState(() {
                        _marketTurns += 1;
                        _marketFuture = MarketPriceService.fetchLiveMarketPrices(region: _selectedLocation);
                      });
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('⚡ Harga komoditas pasar berhasil diperbarui secara realtime!')),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Column(
                  children: [
                    for (int i = 0; i < items.length; i++) ...[
                      Reveal(
                        delay: Duration(milliseconds: i * 70),
                        from: const Offset(0.06, 0),
                        child: _MarketPriceRow(
                          crop: items[i].crop,
                          price: items[i].price,
                          change: items[i].change,
                          isUp: items[i].isUp,
                          category: items[i].category,
                          note: items[i].marketNote,
                        ),
                      ),
                      if (i != items.length - 1)
                        Divider(height: 22, color: Colors.grey.shade200),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _marketSkeleton() {
    Widget bar(double w, double h, [double r = 8]) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(r),
          ),
        );

    Widget row() => Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              bar(42, 42, 14),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [bar(120, 14), const SizedBox(height: 8), bar(160, 10)],
                ),
              ),
              bar(70, 28, 10),
            ],
          ),
        );

    return _card(
      child: Shimmer(
        base: const Color(0xFFE6ECE8),
        highlight: const Color(0xFFF7FAF8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            bar(200, 18),
            const SizedBox(height: 18),
            row(),
            row(),
            row(),
            row(),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  //  TAB 2: CUACA
  // ------------------------------------------------------------

  Widget _buildCuaca() {
    return FutureBuilder<BmkgWeatherData>(
      future: _weatherFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _weatherSkeleton();
        }
        final weather =
            snapshot.data ?? BmkgWeatherData.fallback(location: _selectedLocation);

        return ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            children: [
              const Positioned.fill(child: AuroraBackground()),
              const Positioned.fill(child: LeafField(count: 6)),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.location_on, color: AppColors.mint, size: 18),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            weather.location,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          icon: AnimatedRotation(
                            turns: _weatherTurns,
                            duration: const Duration(milliseconds: 600),
                            curve: Curves.easeOutCubic,
                            child: const Icon(Icons.refresh_rounded, color: Colors.white, size: 20),
                          ),
                          tooltip: 'Perbarui Cuaca',
                          onPressed: () {
                            setState(() {
                              _weatherTurns += 1;
                              _weatherFuture =
                                  BmkgWeatherService.fetchLiveWeather(location: _selectedLocation);
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('🌤️ Memperbarui data cuaca BMKG terkini...')),
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CountUp(
                              value: weather.temperature.toDouble(),
                              decimals: 1,
                              suffix: '°C',
                              style: const TextStyle(
                                fontSize: 48,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                height: 1.05,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              weather.condition,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: AppColors.mint,
                              ),
                            ),
                          ],
                        ),
                        WeatherGlyph(condition: weather.condition, size: 68),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: _weatherMetricItem(
                            Icons.water_drop_outlined,
                            'Kelembapan',
                            '${weather.humidity}%',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _weatherMetricItem(
                            Icons.air_rounded,
                            'Angin',
                            '${weather.windSpeed} km/j',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _weatherMetricItem(
                            Icons.update_rounded,
                            'Pembaruan',
                            'Live BMKG',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    GlassCard(
                      padding: const EdgeInsets.all(14),
                      radius: 18,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.tips_and_updates_rounded,
                            color: AppColors.mint,
                            size: 22,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              weather.recommendation,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Colors.white,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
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

    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.forestMid, AppColors.moss],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Shimmer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              bar(180, 14),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [bar(130, 44, 12), const SizedBox(height: 10), bar(90, 16)],
                  ),
                  Container(
                    width: 68,
                    height: 68,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              Row(
                children: [
                  Expanded(child: bar(double.infinity, 70, 16)),
                  const SizedBox(width: 10),
                  Expanded(child: bar(double.infinity, 70, 16)),
                  const SizedBox(width: 10),
                  Expanded(child: bar(double.infinity, 70, 16)),
                ],
              ),
              const SizedBox(height: 16),
              bar(double.infinity, 64, 18),
            ],
          ),
        ),
      ),
    );
  }

  Widget _weatherMetricItem(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.mint, size: 20),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 10.5, color: Colors.white70)),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  String _getMonthName(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
    ];
    return months[month - 1];
  }
}

/// Cincin persentase kecocokan yang terisi dengan animasi.
class _MatchRing extends StatelessWidget {
  final int percent;

  const _MatchRing({required this.percent});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      height: 64,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: percent / 100),
        duration: const Duration(milliseconds: 1200),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) {
          return Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: v,
                  strokeWidth: 6,
                  strokeCap: StrokeCap.round,
                  backgroundColor: AppColors.mint.withValues(alpha: 0.30),
                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.moss),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${(v * 100).round()}%',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.forestMid,
                      height: 1.1,
                    ),
                  ),
                  const Text(
                    'cocok',
                    style: TextStyle(fontSize: 9.5, color: Color(0xFF6B7280)),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MarketPriceRow extends StatelessWidget {
  final String crop;
  final String price;
  final String change;
  final bool isUp;
  final String? category;
  final String? note;

  const _MarketPriceRow({
    required this.crop,
    required this.price,
    required this.change,
    required this.isUp,
    this.category,
    this.note,
  });

  @override
  Widget build(BuildContext context) {
    final Color tone = isUp ? Colors.green.shade700 : Colors.red.shade700;
    final Color toneBg = isUp ? Colors.green.shade50 : Colors.red.shade50;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.mint.withValues(alpha: 0.30),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.grass_rounded, color: AppColors.moss, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                crop,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1F2937),
                ),
              ),
              if (note != null || category != null) ...[
                const SizedBox(height: 2),
                Text(
                  '${category ?? 'Hortikultura'} • ${note ?? 'Harga Terkini'}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              price,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.forestMid,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.fromLTRB(2, 2, 7, 2),
              decoration: BoxDecoration(
                color: toneBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isUp ? Icons.arrow_drop_up_rounded : Icons.arrow_drop_down_rounded,
                    size: 18,
                    color: tone,
                  ),
                  Text(
                    change,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: tone,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
