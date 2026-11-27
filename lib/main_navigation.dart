import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'beranda/beranda_screen.dart';
import 'peluang/peluang_screen.dart';
import 'tani_care/tani_care_screen.dart';
import 'ruang_tani/ruang_tani_screen.dart';
import 'akun/akun_screen.dart';
import 'util/permission_helper.dart';
import 'theme/app_theme.dart';
import 'widgets/fx.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;

  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    value: 1,
  );
  late final Animation<double> _fadeAnim =
      CurvedAnimation(parent: _fade, curve: Curves.easeOut);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Request Notification Permission on App Startup (like system dialog screenshot)
      PermissionHelper.requestNotificationPermission(context);
    });
  }

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  void _onTabTapped(int index) {
    if (index == _currentIndex) return;
    HapticFeedback.selectionClick();
    setState(() {
      _currentIndex = index;
    });
    _fade.forward(from: 0.2);
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      BerandaScreen(onNavigateToTab: _onTabTapped),
      const PeluangScreen(),
      const TaniCareScreen(),
      const RuangTaniScreen(),
      const AkunScreen(),
    ];

    return Scaffold(
      body: FadeTransition(
        opacity: _fadeAnim,
        child: IndexedStack(
          index: _currentIndex,
          children: pages,
        ),
      ),
      bottomNavigationBar: _FloatingNav(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
      ),
    );
  }
}

class _NavItemData {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _NavItemData(this.icon, this.activeIcon, this.label);
}

class _FloatingNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _FloatingNav({required this.currentIndex, required this.onTap});

  static const List<_NavItemData> _items = [
    _NavItemData(Icons.home_outlined, Icons.home_rounded, 'Beranda'),
    _NavItemData(Icons.eco_outlined, Icons.eco_rounded, 'Peluang'),
    _NavItemData(
      Icons.qr_code_scanner_rounded,
      Icons.qr_code_scanner_rounded,
      'TaniCare',
    ),
    _NavItemData(Icons.forum_outlined, Icons.forum_rounded, 'Ruang Tani'),
    _NavItemData(
      Icons.person_outline_rounded,
      Icons.person_rounded,
      'Akun',
    ),
  ];

  static const double _bottomGap = 4;

  // TaniCare (AI) adalah fitur andalan, jadi ikonnya selalu menyala.
  static const int _highlightIndex = 2;

  @override
  Widget build(BuildContext context) {
    // Navigasi 3 tombol (inset besar) harus tetap di atas bar sistem, sedangkan
    // gestur / home-indicator (inset kecil) boleh turun mendekati tepi layar.
    // Ubah _bottomGap untuk menaik/menurunkan navigasi.
    final inset = MediaQuery.paddingOf(context).bottom;
    final double bottom = (inset >= 40 ? inset : inset * 0.3) + _bottomGap;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 2, 16, bottom),
      child: Padding(
        padding: EdgeInsets.zero,
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: const LinearGradient(
              colors: [AppColors.forestMid, AppColors.moss],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.forest.withValues(alpha: 0.35),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth / _items.length;
              return Stack(
                children: [
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 380),
                    curve: Curves.easeOutCubic,
                    left: w * currentIndex + 6,
                    top: 8,
                    bottom: 8,
                    width: w - 12,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (int i = 0; i < _items.length; i++)
                        Expanded(
                          child: _NavButton(
                            data: _items[i],
                            selected: i == currentIndex,
                            highlight: i == _highlightIndex,
                            onTap: () => onTap(i),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final _NavItemData data;
  final bool selected;
  final bool highlight;
  final VoidCallback onTap;

  const _NavButton({
    required this.data,
    required this.selected,
    required this.highlight,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Widget icon = highlight
        ? Container(
            padding: const EdgeInsets.all(6),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [AppColors.lime, AppColors.mint],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Icon(data.activeIcon, size: 20, color: AppColors.forest),
          )
        : Icon(
            selected ? data.activeIcon : data.icon,
            size: 24,
            color: selected ? Colors.white : AppColors.mint,
          );

    return Pressable(
      onTap: onTap,
      scale: 0.9,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedScale(
            scale: selected ? 1.15 : 1.0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutBack,
            child: icon,
          ),
          const SizedBox(height: 3),
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 250),
            style: TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected
                  ? Colors.white
                  : AppColors.mint.withValues(alpha: 0.85),
            ),
            child: Text(
              data.label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
