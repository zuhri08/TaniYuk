import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/notif_store.dart';
import '../theme/app_theme.dart';
import '../util/permission_helper.dart';
import '../widgets/fx.dart';

class _KatInfo {
  final String label;
  final String deskripsi;
  final IconData icon;
  const _KatInfo(this.label, this.deskripsi, this.icon);
}

/// Pengaturan pemberitahuan: pengguna sendiri yang menentukan apa yang tampil.
/// Dibuka dari Akun > Kelola Notifikasi.
class KelolaNotifikasiScreen extends StatefulWidget {
  const KelolaNotifikasiScreen({super.key});

  @override
  State<KelolaNotifikasiScreen> createState() => _KelolaNotifikasiScreenState();
}

class _KelolaNotifikasiScreenState extends State<KelolaNotifikasiScreen> {
  final NotifStore _store = NotifStore.instance;

  static const Map<NotifKategori, _KatInfo> _info = {
    NotifKategori.cuaca: _KatInfo(
      'Cuaca',
      'Peringatan hujan, angin, dan cuaca ekstrem di wilayahmu',
      Icons.wb_cloudy_outlined,
    ),
    NotifKategori.harga: _KatInfo(
      'Harga pasar',
      'Kenaikan atau penurunan harga komoditas',
      Icons.trending_up_rounded,
    ),
    NotifKategori.komunitas: _KatInfo(
      'Komunitas',
      'Komentar dan balasan di Ruang Tani',
      Icons.forum_outlined,
    ),
    NotifKategori.pengingat: _KatInfo(
      'Pengingat',
      'Pengingat untuk mencatat aktivitas tani',
      Icons.edit_note_rounded,
    ),
  };

  BoxDecoration get _cardDecoration => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppShadows.card,
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: ListenableBuilder(
          listenable: _store,
          builder: (context, _) {
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(context),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Reveal(
                          delay: const Duration(milliseconds: 100),
                          child: _buildKategoriCard(),
                        ),
                        const SizedBox(height: 18),
                        Reveal(
                          delay: const Duration(milliseconds: 220),
                          child: _buildPerangkatCard(),
                        ),
                        const SizedBox(height: 18),
                        Reveal(
                          delay: const Duration(milliseconds: 340),
                          child: _buildCatatan(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final aktif = NotifKategori.values.where(_store.isAktif).length;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: Stack(
        children: [
          const Positioned.fill(child: AuroraBackground(intensity: 0.9)),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
              child: Row(
                children: [
                  GlassIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Kembali',
                    onTap: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Kelola Notifikasi',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          '$aktif dari ${NotifKategori.values.length} jenis aktif',
                          style: const TextStyle(fontSize: 12.5, color: Colors.white70),
                        ),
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

  Widget _buildKategoriCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 12, 8),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Jenis pemberitahuan',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.forestMid,
            ),
          ),
          const SizedBox(height: 2),
          const Padding(
            padding: EdgeInsets.only(right: 6),
            child: Text(
              'Pilih yang ingin kamu lihat di Beranda dan layar Notifikasi.',
              style: TextStyle(fontSize: 11.5, color: Colors.grey, height: 1.3),
            ),
          ),
          const SizedBox(height: 8),
          for (final k in NotifKategori.values)
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              activeTrackColor: AppColors.moss,
              secondary: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.mint.withValues(alpha: 0.30),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(_info[k]!.icon, color: AppColors.moss, size: 21),
              ),
              title: Text(
                _info[k]!.label,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                _info[k]!.deskripsi,
                style: const TextStyle(fontSize: 11.5, color: Colors.grey, height: 1.3),
              ),
              value: _store.isAktif(k),
              onChanged: (v) => _store.setAktif(k, v),
            ),
        ],
      ),
    );
  }

  Widget _buildPerangkatCard() {
    final granted = PermissionHelper.isNotificationGranted;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.mint.withValues(alpha: 0.30),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(Icons.phone_android_rounded, color: AppColors.moss, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Notifikasi di bilah status HP',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  granted ? 'Diizinkan' : 'Belum diizinkan (opsional)',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: granted ? Colors.green.shade700 : Colors.grey,
                    fontWeight: granted ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          if (!granted)
            TextButton(
              onPressed: () {
                // Izin hanya diminta saat pengguna menekan tombol ini.
                PermissionHelper.requestNotificationPermission(
                  context,
                  onGranted: () {
                    if (mounted) setState(() {});
                  },
                );
              },
              child: const Text(
                'Izinkan',
                style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.moss),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCatatan() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.mint.withValues(alpha: 0.20),
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: AppColors.moss),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Pemberitahuan hanya tampil di dalam aplikasi, tanpa pop-up atau suara. '
              'Kamu bisa membacanya kapan saja di menu Notifikasi.',
              style: TextStyle(fontSize: 12, color: Color(0xFF3C5A4D), height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
