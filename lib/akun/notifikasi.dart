import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/notif_store.dart';
import '../theme/app_theme.dart';
import '../widgets/fx.dart';

class NotifikasiScreen extends StatefulWidget {
  const NotifikasiScreen({super.key});

  @override
  State<NotifikasiScreen> createState() => _NotifikasiScreenState();
}

class _NotifikasiScreenState extends State<NotifikasiScreen> {
  final NotifStore _store = NotifStore.instance;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: ListenableBuilder(
          listenable: _store,
          builder: (context, _) {
            final items = _store.visibleItems;
            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _buildHeader(context)),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      Row(
                        children: [
                          const Text(
                            'Pemberitahuan',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.forestMid,
                            ),
                          ),
                          const Spacer(),
                          const Text(
                            'Geser untuk menghapus',
                            style: TextStyle(fontSize: 11, color: Colors.grey),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (items.isEmpty) _emptyState(),
                      for (int i = 0; i < items.length; i++)
                        Reveal(
                          key: ObjectKey(items[i]),
                          delay: Duration(milliseconds: (i < 5 ? i : 5) * 70),
                          from: const Offset(0, 0.1),
                          child: _notifTile(items[i]),
                        ),
                    ]),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final unread = _store.unreadCount;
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
                          'Notifikasi',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          unread == 0 ? 'Semua sudah dibaca' : '$unread belum dibaca',
                          style: const TextStyle(fontSize: 12.5, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  GlassIconButton(
                    icon: Icons.done_all_rounded,
                    tooltip: 'Tandai semua dibaca',
                    onTap: _store.markAllRead,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  //  DAFTAR
  // ------------------------------------------------------------

  Widget _emptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.mint.withValues(alpha: 0.30),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.notifications_off_outlined, size: 34, color: AppColors.forestMid),
          ),
          const SizedBox(height: 12),
          const Text(
            'Tidak ada pemberitahuan',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.forestMid),
          ),
          const SizedBox(height: 4),
          const Text(
            'Semua tenang. Kami akan memberi kabar jika ada yang penting.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          const Text(
            'Atur jenis pemberitahuan di Akun > Kelola Notifikasi.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: AppColors.moss, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _notifTile(NotifikasiItem item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Dismissible(
        key: ObjectKey(item),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 22),
          decoration: BoxDecoration(
            color: Colors.red.shade400,
            borderRadius: BorderRadius.circular(22),
          ),
          child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
        ),
        onDismissed: (_) {
          final index = _store.indexOf(item);
          _store.remove(item);
          final messenger = ScaffoldMessenger.of(context);
          messenger.hideCurrentSnackBar();
          messenger.showSnackBar(
            SnackBar(
              duration: const Duration(seconds: 3),
              content: const Text('Pemberitahuan dihapus'),
              action: SnackBarAction(
                label: 'Urungkan',
                textColor: AppColors.lime,
                onPressed: () => _store.restore(item, index),
              ),
            ),
          );
        },
        child: Pressable(
          scale: 0.98,
          onTap: () => _store.markRead(item),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: item.isNew ? AppColors.mint : Colors.transparent,
                width: 1.4,
              ),
              boxShadow: AppShadows.card,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: item.color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(item.icon, color: item.color, size: 22),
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
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AppColors.forestMid,
                              ),
                            ),
                          ),
                          if (item.isNew)
                            Container(
                              width: 8,
                              height: 8,
                              margin: const EdgeInsets.only(left: 6, right: 6),
                              decoration: const BoxDecoration(
                                color: AppColors.moss,
                                shape: BoxShape.circle,
                              ),
                            ),
                          Text(item.time, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.desc,
                        style: const TextStyle(fontSize: 12.5, color: Color(0xFF4B5563), height: 1.35),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
