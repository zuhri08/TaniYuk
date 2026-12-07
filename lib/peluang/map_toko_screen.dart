import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import '../services/geocoding_places_service.dart';
import 'dart:async';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../widgets/fx.dart';

typedef CariTokoPupukScreen = MapTokoScreen;

class MapTokoScreen extends StatefulWidget {
  const MapTokoScreen({super.key});

  @override
  State<MapTokoScreen> createState() => _MapTokoScreenState();
}

class _MapTokoScreenState extends State<MapTokoScreen> {
  final MapController _mapController = MapController();
  LatLng _userLocation = const LatLng(-7.2575, 112.7521); // Default Surabaya
  String _userAddress = 'Surabaya, Jawa Timur';
  String _searchQuery = '';
  String _selectedFilter = 'Semua';
  String? _selectedStoreId;
  bool _isLoadingGps = false;
  bool _isLoadingStores = false;

  List<RealTokoPupuk> _storesList = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _getCurrentGpsLocation();
    });
  }

  Future<void> _getCurrentGpsLocation() async {
    setState(() {
      _isLoadingGps = true;
      _isLoadingStores = true;
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _fetchNearbyStores(_userLocation);
        setState(() => _isLoadingGps = false);
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _fetchNearbyStores(_userLocation);
          setState(() => _isLoadingGps = false);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _fetchNearbyStores(_userLocation);
        setState(() => _isLoadingGps = false);
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );

      final realGps = LatLng(position.latitude, position.longitude);
      setState(() {
        _userLocation = realGps;
        _isLoadingGps = false;
      });

      _mapController.move(realGps, 14.5);

      // Reverse Geocoding via Nominatim API
      GeocodingPlacesService.reverseGeocode(
        lat: realGps.latitude,
        lon: realGps.longitude,
      ).then((addr) {
        if (mounted) {
          setState(() {
            _userAddress = addr;
          });
        }
      });

      // Search Places API & Calculate Distances
      await _fetchNearbyStores(realGps);
    } catch (e) {
      debugPrint('GPS Places Error: $e');
      _fetchNearbyStores(_userLocation);
      setState(() => _isLoadingGps = false);
    }
  }

  Future<void> _fetchNearbyStores(LatLng location) async {
    setState(() => _isLoadingStores = true);
    final stores = await GeocodingPlacesService.searchNearbyFertilizerStores(
      userLocation: location,
      query: _searchQuery,
    );

    if (mounted) {
      setState(() {
        _storesList = stores;
        _isLoadingStores = false;
      });
    }
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    try {
      if (await canLaunchUrl(launchUri)) {
        await launchUrl(launchUri);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Memanggil kios: $phoneNumber')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Nomor telepon: $phoneNumber')),
        );
      }
    }
  }

  Future<void> _openGoogleMapsDirections(LatLng storeLoc, String storeName) async {
    final url = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${storeLoc.latitude},${storeLoc.longitude}',
    );
    try {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Maps launch error: $e');
      try {
        await launchUrl(url, mode: LaunchMode.platformDefault);
      } catch (err) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Koordinat Rute: ${storeLoc.latitude}, ${storeLoc.longitude}')),
          );
        }
      }
    }
  }

  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredList = _storesList.where((toko) {
      if (_selectedFilter == 'Semua') return true;
      if (_selectedFilter == 'Buka') return toko.isOpen;
      return toko.availablePupuk.any((p) => p.toLowerCase().contains(_selectedFilter.toLowerCase()));
    }).toList();
    final topInset = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Stack(
          children: [
            Positioned.fill(child: _buildMap()),
            _buildTopOverlay(context, topInset),
            _buildMapControls(topInset),
            Positioned.fill(child: _buildSheet(filteredList)),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  //  PETA
  // ------------------------------------------------------------

  Widget _buildMap() {
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: _userLocation,
        initialZoom: 14.0,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
          subdomains: const ['a', 'b', 'c'],
          userAgentPackageName: 'com.TaniYuk',
        ),
        MarkerLayer(
          markers: [
            // Posisi GPS pengguna: titik biru dengan cincin yang memancar
            Marker(
              point: _userLocation,
              width: 48,
              height: 48,
              child: const PulseDot(color: Colors.blueAccent, size: 10),
            ),
            // Penanda toko
            ..._storesList.map((toko) {
              final isSelected = _selectedStoreId == toko.id;
              return Marker(
                point: toko.location,
                width: 38,
                height: 38,
                child: _storePin(toko, isSelected),
              );
            }),
          ],
        ),
      ],
    );
  }

  Widget _storePin(RealTokoPupuk toko, bool selected) {
    final Color base =
        selected ? AppColors.sun : (toko.isOpen ? AppColors.moss : Colors.red.shade600);
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedStoreId = toko.id;
        });
        _mapController.move(toko.location, 16);
      },
      child: AnimatedScale(
        scale: selected ? 1.3 : 1.0,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutBack,
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: base,
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.30),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Icon(
            Icons.storefront_rounded,
            size: 18,
            color: selected ? AppColors.forest : Colors.white,
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  //  OVERLAY ATAS: kembali, pencarian, filter
  // ------------------------------------------------------------

  Widget _roundButton(IconData icon, VoidCallback onTap, {bool loading = false, double size = 48}) {
    return Pressable(
      onTap: onTap,
      scale: 0.9,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: AppShadows.card,
        ),
        child: loading
            ? const Padding(
                padding: EdgeInsets.all(13),
                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.moss),
              )
            : Icon(icon, color: AppColors.forestMid, size: size * 0.46),
      ),
    );
  }

  Widget _buildTopOverlay(BuildContext context, double topInset) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Padding(
        padding: EdgeInsets.fromLTRB(12, topInset + 8, 12, 0),
        child: Column(
          children: [
            Row(
              children: [
                _roundButton(Icons.arrow_back_rounded, () => Navigator.maybePop(context)),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: AppShadows.card,
                    ),
                    child: TextField(
                      onChanged: (val) {
                        _searchQuery = val;
                        // Tunda pencarian agar tidak memanggil API di tiap ketukan.
                        _debounce?.cancel();
                        _debounce = Timer(const Duration(milliseconds: 600), () {
                          if (mounted) _fetchNearbyStores(_userLocation);
                        });
                      },
                      style: const TextStyle(fontSize: 14, color: Color(0xFF1F2937)),
                      decoration: InputDecoration(
                        hintText: 'Cari toko pupuk / tempat pertanian...',
                        hintStyle: const TextStyle(fontSize: 12.5, color: Colors.grey),
                        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.moss, size: 22),
                        suffixIcon: _isLoadingStores
                            ? const Padding(
                                padding: EdgeInsets.all(14),
                                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.moss),
                              )
                            : null,
                        filled: false,
                        isDense: true,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(height: 38, child: _buildFilters()),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters() {
    const filters = ['Semua', 'Buka', 'Urea', 'NPK Ponska', 'Organik'];
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: filters.length,
      separatorBuilder: (context, index) => const SizedBox(width: 8),
      itemBuilder: (context, index) {
        final filter = filters[index];
        final selected = _selectedFilter == filter;
        return Pressable(
          scale: 0.94,
          onTap: () {
            if (selected) return;
            HapticFeedback.selectionClick();
            setState(() => _selectedFilter = filter);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppColors.forestMid : Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppColors.forest.withValues(alpha: selected ? 0.30 : 0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 250),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : AppColors.forestMid,
              ),
              child: Text(filter),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMapControls(double topInset) {
    return Positioned(
      right: 12,
      top: topInset + 8 + 48 + 10 + 38 + 14,
      child: Column(
        children: [
          _roundButton(Icons.add_rounded, () {
            final zoom = _mapController.camera.zoom + 1;
            _mapController.move(_mapController.camera.center, zoom);
          }, size: 44),
          const SizedBox(height: 8),
          _roundButton(Icons.remove_rounded, () {
            final zoom = _mapController.camera.zoom - 1;
            _mapController.move(_mapController.camera.center, zoom);
          }, size: 44),
          const SizedBox(height: 8),
          _roundButton(
            Icons.my_location_rounded,
            _getCurrentGpsLocation,
            loading: _isLoadingGps,
            size: 44,
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  //  LEMBAR DAFTAR TOKO (bisa ditarik naik-turun)
  // ------------------------------------------------------------

  Widget _buildSheet(List<RealTokoPupuk> list) {
    return DraggableScrollableSheet(
      initialChildSize: 0.42,
      minChildSize: 0.16,
      maxChildSize: 0.88,
      builder: (context, scrollController) {
        const radius = BorderRadius.vertical(top: Radius.circular(28));
        return Container(
          decoration: BoxDecoration(
            color: AppColors.cream,
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 24,
                offset: const Offset(0, -6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: CustomScrollView(
              controller: scrollController,
              slivers: [
                SliverToBoxAdapter(child: _sheetHeader(list.length)),
                if (_isLoadingStores)
                  SliverToBoxAdapter(child: _skeletonList())
                else if (list.isEmpty)
                  SliverFillRemaining(hasScrollBody: false, child: _emptyView())
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final toko = list[index];
                          return Reveal(
                            key: ValueKey<String>(toko.id),
                            delay: Duration(milliseconds: (index < 5 ? index : 5) * 70),
                            from: const Offset(0, 0.12),
                            child: _storeCard(toko),
                          );
                        },
                        childCount: list.length,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sheetHeader(int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [...previous, if (current != null) current],
                  ),
                  child: Text(
                    _isLoadingStores ? 'Mencari toko terdekat...' : '$count toko ditemukan',
                    key: ValueKey<String>(_isLoadingStores ? 'loading' : '$count'),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.forestMid,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.my_location_rounded, size: 13, color: AppColors.moss),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _userAddress,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _skeletonList() {
    Widget bar(double w, double h, [double r = 8]) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(r),
          ),
        );

    Widget card() => Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              bar(46, 46, 15),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [bar(150, 14), const SizedBox(height: 8), bar(210, 10), const SizedBox(height: 10), bar(120, 20, 10)],
                ),
              ),
            ],
          ),
        );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      child: Shimmer(
        base: const Color(0xFFE6ECE8),
        highlight: const Color(0xFFF7FAF8),
        child: Column(children: [card(), card(), card()]),
      ),
    );
  }

  Widget _emptyView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.mint.withValues(alpha: 0.30),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.search_off_rounded, size: 40, color: AppColors.forestMid),
            ),
            const SizedBox(height: 14),
            const Text(
              'Tidak ada toko pupuk ditemukan.',
              style: TextStyle(
                color: Color(0xFF6B7280),
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _storeCard(RealTokoPupuk toko) {
    final isSelected = _selectedStoreId == toko.id;

    return Pressable(
      scale: 0.98,
      onTap: () {
        setState(() {
          _selectedStoreId = toko.id;
        });
        _mapController.move(toko.location, 16);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isSelected ? AppColors.sun : Colors.transparent,
            width: 1.8,
          ),
          boxShadow: AppShadows.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: toko.isOpen
                        ? AppColors.mint.withValues(alpha: 0.35)
                        : Colors.red.shade50,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(
                    Icons.storefront_rounded,
                    color: toko.isOpen ? AppColors.moss : Colors.red.shade600,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        toko.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: isSelected ? Colors.amber.shade800 : AppColors.forestMid,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined, size: 13, color: Colors.grey),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              toko.address,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11, color: Colors.grey),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: toko.isOpen ? Colors.green.shade50 : Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        toko.isOpen ? 'Buka' : 'Tutup',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: toko.isOpen ? Colors.green.shade700 : Colors.red.shade700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.near_me_rounded, size: 12, color: AppColors.moss),
                        const SizedBox(width: 3),
                        Text(
                          '${toko.distanceKm.toStringAsFixed(1)} km',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.moss,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (toko.rating > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star_rounded, size: 13, color: Color(0xFFF59E0B)),
                        const SizedBox(width: 3),
                        Text(
                          toko.rating.toStringAsFixed(1),
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ],
                    ),
                  ),
                ...toko.availablePupuk.map((p) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.mint.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      p,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.forestMid,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  );
                }),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Pressable(
                    scale: 0.95,
                    onTap: () => _openGoogleMapsDirections(toko.location, toko.name),
                    child: Container(
                      height: 42,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.moss, width: 1.3),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.directions_rounded, size: 17, color: AppColors.moss),
                          SizedBox(width: 6),
                          Text(
                            'Rute Maps',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.moss,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Pressable(
                    scale: 0.95,
                    onTap: () => _makePhoneCall(toko.phone),
                    child: Container(
                      height: 42,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: const LinearGradient(
                          colors: [AppColors.forestMid, AppColors.moss],
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.phone_rounded, size: 15, color: AppColors.lime),
                          SizedBox(width: 6),
                          Text(
                            'Telepon',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
