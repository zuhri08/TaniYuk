import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'kelola_profil.dart';
import 'data_lahan.dart';
import 'catatan_aktivitas.dart';
import 'konten_tersimpan.dart';
import 'keamanan_akun.dart';
import 'kelola_notifikasi.dart';
import 'pusat_bantuan.dart';
import '../awal/login_screen.dart';
import '../services/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/fx.dart';

class AkunScreen extends StatelessWidget {
  const AkunScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) => SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context, store),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
                  child: _buildMenus(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  //  HEADER PROFIL
  // ------------------------------------------------------------

  Widget _buildHeader(BuildContext context, AppStore store) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
      child: Stack(
        children: [
          const Positioned.fill(child: AuroraBackground()),
          const Positioned.fill(child: LeafField(count: 7)),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 12, 24),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Akun Saya',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      GlassIconButton(
                        icon: Icons.settings_outlined,
                        tooltip: 'Keamanan akun',
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const KeamananAkunScreen()),
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Reveal(
                      from: const Offset(0, 0.2),
                      child: Column(
                        children: [
                          const _AvatarRing(),
                          const SizedBox(height: 14),
                          Text(
                            store.profile.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${store.profile.role} • ${store.profile.location.split(',').first.trim()}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 13, color: Colors.white70),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Bergabung sejak ${store.profile.joinedSince}',
                            style: const TextStyle(fontSize: 11.5, color: AppColors.mint),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Row(
                      children: [
                        Expanded(child: _statTile(store.lands.length.toDouble(), 'Lahan', 0)),
                        const SizedBox(width: 10),
                        Expanded(child: _statTile(12, 'Postingan', 1)),
                        const SizedBox(width: 10),
                        Expanded(child: _statTile(128, 'Pengikut', 2)),
                      ],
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

  Widget _statTile(double value, String label, int index) {
    return Reveal(
      delay: Duration(milliseconds: 250 + index * 110),
      from: const Offset(0, 0.4),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        radius: 20,
        blur: 14,
        child: Column(
          children: [
            CountUp(
              value: value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  //  MENU
  // ------------------------------------------------------------

  Widget _buildMenus(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Reveal(
          delay: const Duration(milliseconds: 200),
          child: _group('Profil & Aktivitas', [
            _menuTile(
              title: 'Kelola Profil',
              icon: Icons.person_outline_rounded,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const KelolaProfilScreen()),
                );
              },
            ),
            _menuTile(
              title: 'Data Lahan',
              icon: Icons.landscape_outlined,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const DataLahanScreen()),
                );
              },
            ),
            _menuTile(
              title: 'Catatan Aktivitas',
              icon: Icons.assignment_outlined,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const CatatanAktivitasScreen()),
                );
              },
            ),
            _menuTile(
              title: 'Konten Tersimpan',
              icon: Icons.bookmark_border_rounded,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const KontenTersimpanScreen()),
                );
              },
            ),
          ]),
        ),
        const SizedBox(height: 20),
        Reveal(
          delay: const Duration(milliseconds: 320),
          child: _group('Keamanan & Bantuan', [
            _menuTile(
              title: 'Kelola Notifikasi',
              icon: Icons.notifications_none_rounded,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const KelolaNotifikasiScreen()),
                );
              },
            ),
            _menuTile(
              title: 'Keamanan Akun',
              icon: Icons.shield_outlined,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const KeamananAkunScreen()),
                );
              },
            ),
            _menuTile(
              title: 'Pusat Bantuan',
              icon: Icons.help_outline_rounded,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const PusatBantuanScreen()),
                );
              },
            ),
          ]),
        ),
        const SizedBox(height: 20),
        Reveal(
          delay: const Duration(milliseconds: 440),
          child: _group(null, [
            _menuTile(
              title: 'Keluar',
              icon: Icons.logout_rounded,
              textColor: Colors.red,
              iconColor: Colors.red,
              tint: const Color(0xFFFFE4E6),
              showChevron: false,
              onTap: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              },
            ),
          ]),
        ),
      ],
    );
  }

  Widget _group(String? label, List<Widget> tiles) {
    final List<Widget> rows = [];
    for (int i = 0; i < tiles.length; i++) {
      rows.add(tiles[i]);
      if (i != tiles.length - 1) {
        rows.add(Divider(height: 1, thickness: 1, color: Colors.grey.shade100, indent: 70));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null)
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 10),
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.3,
                color: AppColors.moss,
              ),
            ),
          ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: AppShadows.card,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Column(children: rows),
          ),
        ),
      ],
    );
  }

  Widget _menuTile({
    required String title,
    required IconData icon,
    required VoidCallback onTap,
    Color textColor = const Color(0xFF374151),
    Color iconColor = AppColors.forestMid,
    Color tint = const Color(0xFFD7F2E4),
    bool showChevron = true,
  }) {
    return Pressable(
      onTap: onTap,
      scale: 0.98,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: iconColor, size: 21),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
            ),
            if (showChevron)
              const Icon(Icons.chevron_right_rounded, color: Colors.grey, size: 22),
          ],
        ),
      ),
    );
  }
}

/// Foto profil dengan cincin warna yang berputar pelan.
class _AvatarRing extends StatefulWidget {
  const _AvatarRing();

  @override
  State<_AvatarRing> createState() => _AvatarRingState();
}

class _AvatarRingState extends State<_AvatarRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 104,
      height: 104,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _c,
            builder: (context, child) =>
                Transform.rotate(angle: _c.value * 2 * math.pi, child: child),
            child: Container(
              width: 104,
              height: 104,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(
                  colors: [
                    AppColors.lime,
                    AppColors.mint,
                    AppColors.moss,
                    AppColors.lime,
                  ],
                ),
              ),
            ),
          ),
          Container(
            width: 94,
            height: 94,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.forestMid,
            ),
          ),
          Container(
            width: 86,
            height: 86,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [AppColors.mint, AppColors.lime],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: const Icon(
              Icons.person_rounded,
              size: 52,
              color: AppColors.forest,
            ),
          ),
        ],
      ),
    );
  }
}
