import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../akun/notifikasi.dart';
import '../services/bmkg_weather_service.dart';
import '../services/gemini_tanicare_service.dart';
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
  DateTime _selectedDate = DateTime.now();

  bool _isAnalyzingLahan = false;
  String? _aiAnalysisResult;
  List<Map<String, dynamic>> _dynamicRecommendations = [];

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
      _dynamicRecommendations.clear();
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
        _dynamicRecommendations.clear();
      });
    }
  }

  String _getSoilTypeForLocation(String location) {
    final loc = location.toLowerCase();
    if (loc.contains('bandung') || loc.contains('lembang')) {
      return 'Andosol / Humus Vulkanik (Sangat Subur - Dataran Tinggi)';
    } else if (loc.contains('garut')) {
      return 'Latosol / Humus Dataran Tinggi';
    } else if (loc.contains('surabaya') || loc.contains('sidoarjo') || loc.contains('gresik')) {
      return 'Aluvial / Lempung Berpasir & Grumusol (Dataran Rendah Delta)';
    } else if (loc.contains('malang') || loc.contains('batu')) {
      return 'Andosol Vulkanik Gunung Berapi (Subur)';
    } else if (loc.contains('jember') || loc.contains('banyuwangi') || loc.contains('lumajang')) {
      return 'Regosol & Aluvial Vulkanik (Subur untuk Hortikultura)';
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
    final recommendations = _dynamicRecommendations.isNotEmpty
        ? _dynamicRecommendations
        : _getRecommendationsForLocation(_selectedLocation);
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
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.forestMid,
                                height: 1.25,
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
        if (_aiAnalysisResult != null) ...[
          const SizedBox(height: 14),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.mint.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        color: AppColors.forestMid,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Hasil Analisis Lahan AI',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.forestMid,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _showAiAnalysisModal(_aiAnalysisResult!),
                      child: const Text(
                        'Lihat Detail',
                        style: TextStyle(
                          color: AppColors.moss,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  _cleanMarkdown(_aiAnalysisResult!),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: Color(0xFF374151),
                  ),
                ),
              ],
            ),
          ),
        ],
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
                marketPrice: recommendations[i]['marketPrice'],
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _runLahanAnalysis() async {
    if (_isAnalyzingLahan) return;

    setState(() {
      _isAnalyzingLahan = true;
    });

    HapticFeedback.mediumImpact();

    final formattedDate =
        '${_selectedDate.day} ${_getMonthName(_selectedDate.month)} ${_selectedDate.year}';
    final soilType = _getSoilTypeForLocation(_selectedLocation);
    final luas = _luasLahanController.text.trim();

    final prompt = '''
Lakukan analisis kesesuaian lahan secara mendalam, cerdas, dan berbasis data real-time untuk pertanian TaniYuk dengan parameter berikut:
- Lokasi Lahan: $_selectedLocation
- Luas Lahan: ${luas.isEmpty ? '1.000 m²' : luas}
- Target Tanggal Tanam: $formattedDate
- Estimasi Jenis Tanah: $soilType

Berikan laporan analisis profesional dalam format yang ringkas & rapi mencakup:
1. Analisis Kecocokan Tanaman & Tanggal Tanam: Identifikasi tanaman apa saja yang PALING COCOK ditanam di lokasi tersebut pada tanggal $formattedDate (mempertimbangkan musim hujan/kemarau, suhu, dan karakteristik jenis tanah $soilType).
2. Rekomendasi Tanaman Utama & Pilihan Cadangan: Sebutkan jenis tanaman hortikultura/pangan unggulan, estimasi masa panen, dan proyeksi hasil.
3. Analisis Harga Pasar & Potensi Keuntungan: Sertakan perkiraan harga jual di pasaran saat panen dan estimasi potensi pendapatan per musim berdasarkan harga pasar saat ini.
4. Analisis Kebutuhan Air, Irigasi & Pemupukan Awal.
5. Potensi Risiko Hama/Penyakit & Cara Mitigasinya.

PENTING: Di akhir jawaban Anda, sertakan blok kode JSON persis seperti format berikut berisi 2 rekomendasi tanaman terbaik berdasarkan analisis lokasi dan tanggal di atas:
```json
[
  {
    "cropName": "Nama Tanaman",
    "matchPercentage": 95,
    "duration": "90 Hari",
    "profit": "Tinggi (Rp 20jt/musim)",
    "marketPrice": "Rp 35.000/kg",
    "weatherSuitability": "Alasan kecocokan di tanggal dan lokasi tersebut."
  },
  {
    "cropName": "Nama Tanaman 2",
    "matchPercentage": 91,
    "duration": "70 Hari",
    "profit": "Tinggi (Rp 15jt/musim)",
    "marketPrice": "Rp 15.000/kg",
    "weatherSuitability": "Alasan kecocokan di tanggal dan lokasi tersebut."
  }
]
```
''';

    try {
      final result = await GeminiTaniCareService.askTaniCareAi(prompt);
      if (!mounted) return;

      _parseAiRecommendations(result);

      setState(() {
        _isAnalyzingLahan = false;
        _aiAnalysisResult = result;
      });

      _showAiAnalysisModal(result);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isAnalyzingLahan = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('⚠️ Gagal melakukan analisis lahan: $e'),
          backgroundColor: const Color(0xFF991B1B),
        ),
      );
    }
  }

  void _parseAiRecommendations(String aiText) {
    try {
      final jsonRegex = RegExp(r'```(?:json)?\s*(\[\s*\{[\s\S]*?\}\s*\])\s*```');
      final match = jsonRegex.firstMatch(aiText);
      if (match != null && match.group(1) != null) {
        final jsonStr = match.group(1)!;
        final List<dynamic> decoded = jsonDecode(jsonStr);
        setState(() {
          _dynamicRecommendations = decoded.map((item) => {
                'cropName': item['cropName'] ?? 'Tanaman Unggulan',
                'matchPercentage': item['matchPercentage'] ?? 92,
                'duration': item['duration'] ?? '70 Hari',
                'profit': item['profit'] ?? 'Tinggi',
                'marketPrice': item['marketPrice'] ?? 'Stabil',
                'weatherSuitability': item['weatherSuitability'] ?? 'Cocok dengan kondisi lahan dan tanggal.',
              }).toList();
        });
      }
    } catch (e) {
      debugPrint('Error parsing AI recommendations JSON: $e');
    }
  }

  String _cleanMarkdown(String input) {
    String cleaned = input;
    cleaned = cleaned.replaceAll(RegExp(r'```(?:json)?[\s\S]*?```'), '');
    cleaned = cleaned.replaceAll(RegExp(r'#{1,6}\s*'), '');
    cleaned = cleaned.replaceAll('**', '');
    cleaned = cleaned.replaceAll('*', '');
    cleaned = cleaned.replaceAll('---', '');
    return cleaned.trim();
  }

  void _showAiAnalysisModal(String result) {
    final formattedDate =
        '${_selectedDate.day} ${_getMonthName(_selectedDate.month)} ${_selectedDate.year}';
    final soilType = _getSoilTypeForLocation(_selectedLocation);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.85,
          decoration: const BoxDecoration(
            color: AppColors.cream,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.mint.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        color: AppColors.forestMid,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hasil Analisis Kesesuaian Lahan',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.forestMid,
                            ),
                          ),
                          Text(
                            'Didukung oleh TaniCare AI',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.moss,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: Colors.grey),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(height: 24),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: AppShadows.card,
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.location_on_rounded,
                                    size: 16, color: AppColors.moss),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    _selectedLocation,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.forestMid,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _infoBadge(
                                  Icons.square_foot_rounded,
                                  _luasLahanController.text.trim().isEmpty
                                      ? '1.000 m²'
                                      : _luasLahanController.text.trim(),
                                ),
                                _infoBadge(Icons.calendar_today_rounded, formattedDate),
                                _infoBadge(
                                  Icons.landscape_rounded,
                                  soilType.split('/')[0].trim(),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.mint.withValues(alpha: 0.6),
                            width: 1.2,
                          ),
                          boxShadow: AppShadows.card,
                        ),
                        child: SelectableText(
                          _cleanMarkdown(result),
                          style: const TextStyle(
                            fontSize: 13.5,
                            height: 1.6,
                            color: Color(0xFF1F2937),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: _cleanMarkdown(result)));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('📋 Hasil analisis berhasil disalin!'),
                              ),
                            );
                          },
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          label: const Text('Salin Hasil Analisis'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.forestMid,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _infoBadge(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF6EF),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.moss),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.forestMid,
            ),
          ),
        ],
      ),
    );
  }

  Widget _analyzeButton() {
    return Pressable(
      scale: 0.97,
      onTap: _isAnalyzingLahan ? null : _runLahanAnalysis,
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
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_isAnalyzingLahan) ...[
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'Menganalisis Lahan dengan AI...',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ] else ...[
                    const Icon(Icons.auto_awesome_rounded, color: AppColors.lime, size: 20),
                    const SizedBox(width: 10),
                    const Text(
                      'Analisis Kesesuaian Lahan',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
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
    String? marketPrice,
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
                    if (marketPrice != null && marketPrice.isNotEmpty)
                      _iconText(Icons.storefront_rounded, 'Harga: $marketPrice', Colors.amber.shade800, FontWeight.w700),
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
                                  'Realtime • Diperbarui $timeStr',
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

        final Widget card = ClipRRect(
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

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            card,
            const SizedBox(height: 24),
            Reveal(delay: const Duration(milliseconds: 150), child: _buildSaranHarian(weather)),
            const SizedBox(height: 18),
            Reveal(delay: const Duration(milliseconds: 300), child: _buildIndikator(weather)),
            const SizedBox(height: 18),
            Reveal(delay: const Duration(milliseconds: 450), child: _buildTipsCuaca(weather)),
          ],
        );
      },
    );
  }

  // ---- Tambahan tab Cuaca: semua dihitung dari data cuaca saat ini ----

  static String _two(int v) => v.toString().padLeft(2, '0');

  List<_Saran> _hitungSaran(BmkgWeatherData w) {
    final bool rain = w.condition.contains('Hujan');
    final double wind = w.windSpeed;

    final _Saran siram;
    if (rain) {
      siram = const _Saran(Icons.water_drop_outlined, 'Penyiraman', 'Hujan turun, tanah sudah cukup basah.', 1);
    } else if (w.temperature >= 32 || w.humidity < 60) {
      siram = const _Saran(Icons.water_drop_outlined, 'Penyiraman', 'Udara panas atau kering, siram pagi atau sore.', 0);
    } else {
      siram = const _Saran(Icons.water_drop_outlined, 'Penyiraman', 'Siram secukupnya, pagi hari paling ideal.', 0);
    }

    final _Saran semprot;
    if (rain) {
      semprot = const _Saran(Icons.sanitizer_outlined, 'Penyemprotan', 'Hujan akan mencuci pestisida dari daun.', 2);
    } else if (wind > 15) {
      semprot = const _Saran(Icons.sanitizer_outlined, 'Penyemprotan', 'Angin kencang, semprotan mudah terbawa angin.', 2);
    } else if (wind > 10) {
      semprot = const _Saran(Icons.sanitizer_outlined, 'Penyemprotan', 'Angin cukup kencang, tunggu sampai mereda.', 1);
    } else {
      semprot = const _Saran(Icons.sanitizer_outlined, 'Penyemprotan', 'Angin tenang, waktu baik untuk menyemprot.', 0);
    }

    final _Saran pupuk;
    if (rain) {
      pupuk = const _Saran(Icons.compost_rounded, 'Pemupukan', 'Pupuk bisa hanyut terbawa air, tunggu hujan reda.', 1);
    } else {
      pupuk = const _Saran(Icons.compost_rounded, 'Pemupukan', 'Tanah tidak terlalu basah, baik untuk memupuk.', 0);
    }
    return [siram, semprot, pupuk];
  }

  Widget _buildSaranHarian(BmkgWeatherData w) {
    final saran = _hitungSaran(w);
    const levelLabel = ['Cocok', 'Tunda', 'Hindari'];
    final levelFg = [Colors.green.shade700, Colors.amber.shade800, Colors.red.shade700];
    final levelBg = [Colors.green.shade50, Colors.amber.shade50, Colors.red.shade50];

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Saran Aktivitas Hari Ini',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.forestMid),
          ),
          const SizedBox(height: 2),
          const Text(
            'Berdasarkan kondisi cuaca saat ini',
            style: TextStyle(fontSize: 11.5, color: Colors.grey),
          ),
          const SizedBox(height: 14),
          for (int i = 0; i < saran.length; i++) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.mint.withValues(alpha: 0.30),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(saran[i].icon, color: AppColors.moss, size: 21),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        saran[i].title,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF1F2937)),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        saran[i].reason,
                        style: const TextStyle(fontSize: 12, color: Color(0xFF4B5563), height: 1.3),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: levelBg[saran[i].level],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    levelLabel[saran[i].level],
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: levelFg[saran[i].level],
                    ),
                  ),
                ),
              ],
            ),
            if (i != saran.length - 1) Divider(height: 22, color: Colors.grey.shade200),
          ],
        ],
      ),
    );
  }

  Widget _gauge({
    required IconData icon,
    required String label,
    required String valueText,
    required double fraction,
    required String status,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: AppColors.moss),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF374151)),
              ),
            ),
            Text(
              valueText,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.forestMid),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                status,
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: color),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Stack(
            children: [
              Container(height: 8, width: double.infinity, color: Colors.grey.shade200),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: fraction.clamp(0.0, 1.0).toDouble()),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => FractionallySizedBox(
                  widthFactor: v,
                  child: Container(height: 8, color: color),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildIndikator(BmkgWeatherData w) {
    // Kelembapan
    final String humStatus = w.humidity < 50 ? 'Kering' : (w.humidity <= 80 ? 'Ideal' : 'Lembap');
    final Color humColor = w.humidity < 50
        ? Colors.amber.shade800
        : (w.humidity <= 80 ? Colors.green.shade700 : Colors.blue.shade700);
    // Angin
    final String windStatus = w.windSpeed < 8 ? 'Tenang' : (w.windSpeed < 15 ? 'Sedang' : 'Kencang');
    final Color windColor = w.windSpeed < 8
        ? Colors.green.shade700
        : (w.windSpeed < 15 ? Colors.amber.shade800 : Colors.red.shade700);
    // Suhu
    final String tempStatus = w.temperature < 24 ? 'Sejuk' : (w.temperature <= 31 ? 'Hangat' : 'Panas');
    final Color tempColor = w.temperature < 24
        ? Colors.blue.shade700
        : (w.temperature <= 31 ? Colors.green.shade700 : Colors.red.shade700);

    final u = w.updatedAt;

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Kondisi Saat Ini',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.forestMid),
          ),
          const SizedBox(height: 16),
          _gauge(
            icon: Icons.thermostat_rounded,
            label: 'Suhu udara',
            valueText: '${w.temperature.toStringAsFixed(1)}°C',
            fraction: (w.temperature - 20) / 20,
            status: tempStatus,
            color: tempColor,
          ),
          const SizedBox(height: 16),
          _gauge(
            icon: Icons.water_drop_outlined,
            label: 'Kelembapan udara',
            valueText: '${w.humidity}%',
            fraction: w.humidity / 100,
            status: humStatus,
            color: humColor,
          ),
          const SizedBox(height: 16),
          _gauge(
            icon: Icons.air_rounded,
            label: 'Kecepatan angin',
            valueText: '${w.windSpeed.toStringAsFixed(1)} km/j',
            fraction: w.windSpeed / 30,
            status: windStatus,
            color: windColor,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.update_rounded, size: 14, color: Colors.grey),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Diperbarui ${_two(u.hour)}:${_two(u.minute)} WIB • ${w.isLive ? 'Data BMKG langsung' : 'Data perkiraan (offline)'}',
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTipsCuaca(BmkgWeatherData w) {
    final bool rain = w.condition.contains('Hujan');
    final List<String> tips;
    if (rain) {
      tips = const [
        'Pastikan saluran drainase lahan lancar agar tidak tergenang.',
        'Tunda pemupukan supaya pupuk tidak hanyut.',
        'Periksa tanaman dari jamur dan busuk akar setelah hujan.',
      ];
    } else if (w.temperature >= 31) {
      tips = const [
        'Siram pagi (06.00-09.00) atau sore (16.00-18.00).',
        'Beri mulsa agar tanah tidak cepat kering.',
        'Lindungi bibit muda dari sinar terik siang hari.',
      ];
    } else {
      tips = const [
        'Waktu yang baik untuk memupuk dan menyiangi gulma.',
        'Pantau hama dan penyakit, terutama saat udara lembap.',
        'Catat aktivitas hari ini di menu Catatan Tani.',
      ];
    }

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.sun.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(Icons.tips_and_updates_rounded, size: 18, color: Colors.amber.shade800),
              ),
              const SizedBox(width: 10),
              const Text(
                'Tips Perawatan',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.forestMid),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final tip in tips)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(Icons.check_circle_rounded, size: 17, color: AppColors.moss),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      tip,
                      style: const TextStyle(fontSize: 12.5, color: Color(0xFF374151), height: 1.4),
                    ),
                  ),
                ],
              ),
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
  static const Map<String, String> _cropImages = {
    'Cabai Rawit Merah': 'assets/komoditas/cabai_rawit.jpg',
    'Tomat Merah Super': 'assets/komoditas/tomat.jpg',
    'Bawang Merah Brebes': 'assets/komoditas/bawang_merah.webp',
    'Wortel Lokal Berastagi': 'assets/komoditas/wortel.jpg',
    'Beras Premium TaniYuk': 'assets/komoditas/beras.webp',
    'Jagung Manis Pipil': 'assets/komoditas/jagung.webp',
  };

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
    final imageAsset = _cropImages[crop];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            width: 42,
            height: 42,
            child: imageAsset == null
                ? const ColoredBox(
                    color: Color(0xFFF3F4F6),
                    child: Icon(Icons.image_not_supported_outlined, color: Colors.grey),
                  )
                : Image.asset(imageAsset, fit: BoxFit.cover),
          ),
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

/// Satu saran aktivitas harian. level: 0 = cocok, 1 = tunda, 2 = hindari.
class _Saran {
  final IconData icon;
  final String title;
  final String reason;
  final int level;

  const _Saran(this.icon, this.title, this.reason, this.level);
}
