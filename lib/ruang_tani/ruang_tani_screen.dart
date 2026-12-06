import 'package:flutter/material.dart';
import 'tips_trik_screen.dart';
import '../util/permission_helper.dart';
import '../util/media_picker_service.dart';
import '../akun/notifikasi.dart';
import '../services/ruang_tani_service.dart';
import '../services/geocoding_places_service.dart';
import '../services/app_store.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../widgets/fx.dart';

class RuangTaniScreen extends StatefulWidget {
  const RuangTaniScreen({super.key});

  @override
  State<RuangTaniScreen> createState() => _RuangTaniScreenState();
}

class _RuangTaniScreenState extends State<RuangTaniScreen> {
  int _selectedChip = 0;
  final List<String> _categories = ['Semua', 'Diskusi', 'Keluh Kesah', 'Berita', 'Tips', 'Panen'];
  String _searchQuery = '';

  List<RuangTaniPost> get _filteredPosts {
    final categoryFilter = _categories[_selectedChip];
    return RuangTaniService.getPosts(category: categoryFilter, searchQuery: _searchQuery);
  }

  void _showCreatePostBottomSheet(BuildContext context) {
    final pageContext = context;
    final messenger = ScaffoldMessenger.of(context);
    final textController = TextEditingController();
    PickedMediaResult? attachedMedia;
    String attachedLocation = 'Mendeteksi lokasi GPS...';
    String selectedCategory = 'Diskusi';
    bool isLocLoading = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            if (isLocLoading) {
              GeocodingPlacesService.getCurrentUserAddress().then((addr) {
                if (context.mounted) {
                  setModalState(() {
                    attachedLocation = addr;
                    isLocLoading = false;
                  });
                }
              }).catchError((_) {
                if (context.mounted) {
                  setModalState(() {
                    attachedLocation = 'Surabaya, Jawa Timur';
                    isLocLoading = false;
                  });
                }
              });
            }

            return Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
                top: 24,
                left: 24,
                right: 24,
              ),
              decoration: const BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.edit_note_rounded, color: AppColors.forestMid, size: 24),
                            SizedBox(width: 10),
                            Text(
                              'Buat Postingan Baru',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.forestMid,
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, color: Colors.grey),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Text area
                    TextField(
                      controller: textController,
                      maxLines: 4,
                      style: const TextStyle(fontSize: 14, color: Color(0xFF1F2937)),
                      decoration: InputDecoration(
                        hintText: 'Bagikan cerita, kendala, atau tips pertanianmu...',
                        hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.all(16),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: Colors.grey.shade200),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: AppColors.moss, width: 1.8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Attached photo preview badge
                    if (attachedMedia != null) ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.mint.withValues(alpha: 0.6)),
                          boxShadow: AppShadows.card,
                        ),
                        child: Row(
                          children: [
                            if (attachedMedia!.objectUrl != null)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.network(
                                  attachedMedia!.objectUrl!,
                                  width: 48,
                                  height: 48,
                                  fit: BoxFit.cover,
                                  errorBuilder: (c, e, s) => const Icon(Icons.image, color: AppColors.forestMid),
                                ),
                              )
                            else
                              const Icon(Icons.image_rounded, size: 28, color: AppColors.forestMid),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Foto Terlampir',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.moss,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    attachedMedia!.fileName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFF1F2937),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18, color: Colors.grey),
                              onPressed: () => setModalState(() => attachedMedia = null),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Real-time location badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.mint.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.moss.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isLocLoading)
                            const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.moss),
                            )
                          else
                            const Icon(Icons.location_on_rounded, size: 16, color: AppColors.moss),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              '📍 Lokasi Realtime: $attachedLocation',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.forestMid,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Kategori postingan
                    const Text(
                      'Kategori Postingan',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF374151),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ['Diskusi', 'Keluh Kesah', 'Berita', 'Tips', 'Panen'].map((category) {
                        final isSelected = selectedCategory == category;
                        return ChoiceChip(
                          label: Text(category),
                          selected: isSelected,
                          selectedColor: AppColors.forestMid,
                          backgroundColor: Colors.white,
                          labelStyle: TextStyle(
                            fontSize: 12.5,
                            color: isSelected ? Colors.white : const Color(0xFF4B5563),
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          side: BorderSide(
                            color: isSelected ? AppColors.forestMid : Colors.grey.shade300,
                          ),
                          onSelected: (_) => setModalState(() => selectedCategory = category),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),

                    // Action Buttons Row
                    Row(
                      children: [
                        // Camera/Gallery Attach Button
                        IconButton(
                          icon: const Icon(Icons.photo_camera_rounded, color: AppColors.forestMid, size: 26),
                          tooltip: 'Lampirkan Foto',
                          onPressed: () {
                            _showPhotoSourceSelection(pageContext, (selectedMedia) {
                              setModalState(() {
                                attachedMedia = selectedMedia;
                              });
                            });
                          },
                        ),
                        // Refresh Location Button
                        IconButton(
                          icon: const Icon(Icons.my_location_rounded, color: AppColors.moss, size: 24),
                          tooltip: 'Perbarui Lokasi GPS Realtime',
                          onPressed: () async {
                            setModalState(() => isLocLoading = true);
                            try {
                              final addr = await GeocodingPlacesService.getCurrentUserAddress();
                              setModalState(() {
                                attachedLocation = addr;
                                isLocLoading = false;
                              });
                              if (context.mounted) {
                                messenger.showSnackBar(
                                  SnackBar(content: Text('📍 Lokasi realtime diperbarui: $addr')),
                                );
                              }
                            } catch (_) {
                              setModalState(() => isLocLoading = false);
                            }
                          },
                        ),
                        const Spacer(),

                        // Kirim Button
                        SizedBox(
                          height: 46,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              final text = textController.text.trim();
                              if (text.isEmpty && attachedMedia == null) {
                                messenger.showSnackBar(
                                  const SnackBar(content: Text('Ketik cerita atau lampirkan foto terlebih dahulu!')),
                                );
                                return;
                              }

                              final profile = AppStore.instance.profile;
                              setState(() {
                                RuangTaniService.createPost(
                                  userName: profile.name,
                                  userLocation: attachedLocation,
                                  postText: text.isNotEmpty ? text : 'Membagikan foto kegiatan pertanian.',
                                  attachedImageLabel: attachedMedia?.fileName,
                                  imageUrl: attachedMedia?.objectUrl,
                                  attachedBytes: attachedMedia?.bytes,
                                  category: selectedCategory,
                                );
                              });

                              Navigator.pop(context);

                              messenger.showSnackBar(
                                const SnackBar(
                                  content: Text('✨ Postingan berhasil dibagikan di Ruang Tani!'),
                                  backgroundColor: Color(0xFF132E25),
                                ),
                              );
                            },
                            icon: const Icon(Icons.send_rounded, size: 16),
                            label: const Text('Kirim Postingan'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.forestMid,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showPhotoSourceSelection(BuildContext context, Function(PickedMediaResult) onPhotoSelected) {
    final pageContext = context;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Pilih Sumber Foto',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1F2937)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Option 1: Kamera Live
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: Color(0xFF89D7B7),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.camera_alt_rounded, color: Color(0xFF132E25)),
                ),
                title: const Text('Ambil Foto (Kamera Live)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: const Text('Gunakan kamera HP untuk memotret secara langsung', style: TextStyle(fontSize: 12, color: Colors.grey)),
                onTap: () {
                  Navigator.pop(context);
                  PermissionHelper.requestCameraPermission(
                    pageContext,
                    onGranted: () async {
                      final pickedMedia = await MediaPickerService.pickImageFromCamera();
                      if (pickedMedia != null) {
                        onPhotoSelected(pickedMedia);
                      }
                    },
                  );
                },
              ),
              const Divider(),

              // Option 2: Galeri HP
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: Color(0xFFE0F2FE),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.photo_library_rounded, color: Color(0xFF0284C7)),
                ),
                title: const Text('Pilih dari Galeri HP', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: const Text('Pilih berkas foto dari penyimpanan HP Anda', style: TextStyle(fontSize: 12, color: Colors.grey)),
                onTap: () {
                  Navigator.pop(context);
                  PermissionHelper.requestGalleryPermission(
                    pageContext,
                    onGranted: () async {
                      final media = await MediaPickerService.pickImageFromGallery();
                      if (media != null) {
                        onPhotoSelected(media);
                      }
                    },
                  );
                },
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  void _showCommentsModal(RuangTaniPost post) {
    final commentController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                top: 20,
                left: 20,
                right: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Komentar (${post.comments.length})',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1F2937)),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  if (post.comments.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20.0),
                      child: Center(
                        child: Text(
                          'Belum ada komentar. Jadi yang pertama berkomentar!',
                          style: TextStyle(color: Colors.grey, fontSize: 13),
                        ),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 200),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: post.comments.length,
                        itemBuilder: (context, idx) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF9FAFB),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Text(
                              post.comments[idx],
                              style: const TextStyle(fontSize: 13, color: Color(0xFF374151)),
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: commentController,
                          decoration: InputDecoration(
                            hintText: 'Tulis balasan untuk petani...',
                            hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
                            filled: true,
                            fillColor: const Color(0xFFF3F4F6),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.send_rounded, color: Color(0xFF132E25)),
                        onPressed: () {
                          final cText = commentController.text.trim();
                          if (cText.isNotEmpty) {
                            final myName = AppStore.instance.profile.name;
                            RuangTaniService.addComment(post.id, myName, cText);
                            commentController.clear();
                            setModalState(() {});
                            setState(() {});
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  static const List<IconData> _categoryIcons = [
    Icons.apps_rounded,
    Icons.forum_outlined,
    Icons.sentiment_dissatisfied_rounded,
    Icons.newspaper_rounded,
    Icons.lightbulb_outline_rounded,
    Icons.agriculture_rounded,
  ];

  /// [warna latar, warna teks] label kategori pada kartu postingan.
  List<Color> _categoryStyle(String category) {
    switch (category) {
      case 'Keluh Kesah':
        return const [Color(0xFFFFE4E6), Color(0xFFB91C1C)];
      case 'Berita':
        return const [Color(0xFFE0F2FE), Color(0xFF0369A1)];
      case 'Tips':
        return const [Color(0xFFFEF3C7), Color(0xFF92400E)];
      case 'Panen':
        return const [Color(0xFFF3E8FF), Color(0xFF6B21A8)];
      default:
        return const [Color(0xFFD7F2E4), AppColors.moss];
    }
  }

  @override
  Widget build(BuildContext context) {
    final posts = _filteredPosts;
    final topInset = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: CustomScrollView(
          slivers: [
            SliverPersistentHeader(
              pinned: true,
              delegate: _CollapsingHeaderDelegate(
                topInset: topInset,
                top: _buildHeaderTop(context),
                chips: _buildChips(),
              ),
            ),
            if (posts.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _buildEmpty(context),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 96),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final post = posts[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Reveal(
                          key: ValueKey<String>('${_selectedChip}_${post.id}'),
                          delay: Duration(milliseconds: (index < 4 ? index : 4) * 90),
                          from: const Offset(0, 0.12),
                          child: _buildPostCard(post),
                        ),
                      );
                    },
                    childCount: posts.length,
                  ),
                ),
              ),
          ],
        ),
      ),
      floatingActionButton: GlowPulse(
        color: AppColors.lime,
        borderRadius: BorderRadius.circular(28),
        child: Pressable(
          onTap: () => _showCreatePostBottomSheet(context),
          scale: 0.94,
          child: Container(
            height: 54,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(
                colors: [AppColors.forestMid, AppColors.moss],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.edit_rounded, color: AppColors.lime, size: 20),
                SizedBox(width: 8),
                Text(
                  'Tulis Cerita',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  //  HEADER (judul + pencarian) dan CHIP KATEGORI
  // ------------------------------------------------------------

  Widget _buildHeaderTop(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 52,
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ruang Tani',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Berbagi cerita, tumbuh bersama',
                      style: TextStyle(fontSize: 12.5, color: Colors.white70),
                    ),
                  ],
                ),
              ),
              GlassIconButton(
                icon: Icons.lightbulb_outline_rounded,
                tooltip: 'Tips & Trik',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const TipsTrikScreen()),
                  );
                },
              ),
              const SizedBox(width: 8),
              GlassIconButton(
                icon: Icons.notifications_none_rounded,
                tooltip: 'Notifikasi',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const NotifikasiScreen()),
                  );
                },
              ),
              const SizedBox(width: 8),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: SizedBox(
            height: 48,
            child: TextField(
              onChanged: (val) {
                setState(() {
                  _searchQuery = val;
                });
              },
              style: const TextStyle(fontSize: 14, color: Color(0xFF1F2937)),
              decoration: InputDecoration(
                hintText: 'Cari cerita, tips, atau petani...',
                hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.moss),
                suffixIcon: const Icon(Icons.tune_rounded, color: AppColors.forestMid),
                filled: true,
                fillColor: Colors.white,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.lime, width: 2),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildChips() {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      itemCount: _categories.length,
      separatorBuilder: (context, index) => const SizedBox(width: 8),
      itemBuilder: (context, index) {
        final selected = _selectedChip == index;
        return Pressable(
          scale: 0.94,
          onTap: () {
            if (index == _selectedChip) return;
            HapticFeedback.selectionClick();
            setState(() {
              _selectedChip = index;
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: selected ? AppColors.cream : Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected ? AppColors.cream : Colors.white.withValues(alpha: 0.22),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _categoryIcons[index],
                  size: 15,
                  color: selected ? AppColors.moss : AppColors.mint,
                ),
                const SizedBox(width: 6),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 260),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? AppColors.forestMid : Colors.white,
                  ),
                  child: Text(_categories[index]),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ------------------------------------------------------------
  //  KONDISI KOSONG
  // ------------------------------------------------------------

  Widget _buildEmpty(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: 1),
              duration: const Duration(milliseconds: 900),
              curve: Curves.elasticOut,
              builder: (context, v, child) => Transform.scale(scale: v, child: child),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.mint.withValues(alpha: 0.30),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.forum_outlined,
                  size: 54,
                  color: AppColors.forestMid,
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Reveal(
              delay: Duration(milliseconds: 250),
              child: Text(
                'Belum Ada Postingan Komunitas',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1F2937),
                ),
              ),
            ),
            const SizedBox(height: 6),
            const Reveal(
              delay: Duration(milliseconds: 350),
              child: Text(
                'Jadilah yang pertama berbagi berita, tips, atau keluh kesah pertanian Anda di Ruang Tani!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF6B7280),
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Reveal(
              delay: const Duration(milliseconds: 450),
              child: Pressable(
                onTap: () => _showCreatePostBottomSheet(context),
                scale: 0.95,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: const LinearGradient(
                      colors: [AppColors.forestMid, AppColors.moss],
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.edit_note_rounded, size: 18, color: AppColors.lime),
                      SizedBox(width: 8),
                      Text(
                        'Buat Postingan Baru',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeletePost(BuildContext context, RuangTaniPost post) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: const [
            Icon(Icons.delete_forever_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Hapus Postingan Ini?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text(
          'Apakah Anda yakin ingin menghapus postingan ini dari Ruang Tani? Data akan terhapus permanen dari Cloud Firestore.',
          style: TextStyle(fontSize: 13, color: Color(0xFF4B5563)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              RuangTaniService.deletePost(post.id);
              Navigator.pop(dialogContext);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('🗑️ Postingan Anda telah dihapus dari Ruang Tani & Cloud Firestore!'),
                  backgroundColor: Color(0xFF132E25),
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Hapus Postingan', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildPostCard(RuangTaniPost post) {
    final catStyle = _categoryStyle(post.category);
    final initial = post.userName.isEmpty ? '?' : post.userName.substring(0, 1);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppShadows.card,
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. IG Header: Avatar, Username, Category badge
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [AppColors.moss, AppColors.forestMid],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Text(
                    initial,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    post.userName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.forestMid,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: catStyle[0],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    post.category,
                    style: TextStyle(
                      fontSize: 10,
                      color: catStyle[1],
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (post.userName.toLowerCase().trim() == AppStore.instance.profile.name.toLowerCase().trim() ||
                    (AppStore.instance.profile.name.isNotEmpty && post.userName.toLowerCase().trim().contains(AppStore.instance.profile.name.toLowerCase().trim())))
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                    tooltip: 'Hapus Postingan Saya',
                    onPressed: () => _confirmDeletePost(context, post),
                  ),
              ],
            ),
          ),

          // 2. IG Media Image (if attached)
          if (post.attachedBytes != null)
            Container(
              width: double.infinity,
              height: 240,
              color: post.imageColor,
              child: Image.memory(
                post.attachedBytes!,
                fit: BoxFit.cover,
              ),
            )
          else if (post.imageUrl != null && post.imageUrl!.isNotEmpty)
            Container(
              width: double.infinity,
              height: 240,
              color: post.imageColor,
              child: Image.network(
                post.imageUrl!,
                fit: BoxFit.cover,
                frameBuilder: (context, child, frame, wasSync) => AnimatedOpacity(
                  opacity: frame == null ? 0 : 1,
                  duration: const Duration(milliseconds: 500),
                  child: child,
                ),
                errorBuilder: (context, error, stackTrace) {
                  return Center(
                    child: Text(
                      post.attachedImageLabel ?? '📷 Foto Terlampir',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  );
                },
              ),
            )
          else if (post.attachedImageLabel != null)
            Container(
              width: double.infinity,
              height: 160,
              color: post.imageColor,
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.image_rounded, color: AppColors.forestMid, size: 28),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        post.attachedImageLabel!,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // 3. IG Action Bar (Like, Comment, Share)
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
            child: Row(
              children: [
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: TweenAnimationBuilder<double>(
                    key: ValueKey<bool>(post.isLiked),
                    tween: Tween<double>(begin: post.isLiked ? 0.5 : 1.0, end: 1.0),
                    duration: const Duration(milliseconds: 550),
                    curve: Curves.elasticOut,
                    builder: (context, v, child) => Transform.scale(scale: v, child: child),
                    child: Icon(
                      post.isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      size: 24,
                      color: post.isLiked ? Colors.red : AppColors.forestMid,
                    ),
                  ),
                  onPressed: () {
                    setState(() {
                      RuangTaniService.toggleLike(post.id);
                    });
                  },
                ),
                const SizedBox(width: 14),
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 22, color: AppColors.forestMid),
                  onPressed: () => _showCommentsModal(post),
                ),
                const SizedBox(width: 14),
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(Icons.share_outlined, size: 22, color: AppColors.forestMid),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Tautan postingan disalin! Siap dibagikan.')),
                    );
                  },
                ),
                const Spacer(),
                Text(
                  '${post.likeCount} suka',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.forestMid,
                  ),
                ),
              ],
            ),
          ),

          // 4. IG Caption, Date, and Location (below date!)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 2, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Username + Caption
                RichText(
                  text: TextSpan(
                    style: const TextStyle(fontSize: 13.5, color: Color(0xFF1F2937), height: 1.35),
                    children: [
                      TextSpan(
                        text: '${post.userName} ',
                        style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.forestMid),
                      ),
                      TextSpan(text: post.postText),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                if (post.commentCount > 0)
                  GestureDetector(
                    onTap: () => _showCommentsModal(post),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        'Lihat semua ${post.commentCount} komentar',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                const SizedBox(height: 2),
                // Date
                Text(
                  post.timeText,
                  style: TextStyle(fontSize: 10.5, color: Colors.grey.shade500),
                ),
                const SizedBox(height: 3),
                // Location (BELOW post date!)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.location_on_rounded, size: 11, color: AppColors.moss),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        post.userLocation,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.moss,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Header yang menciut: judul dan pencarian memudar saat digulir,
/// sedangkan chip kategori tetap menempel di bawah status bar.
class _CollapsingHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double topInset;
  final Widget top;
  final Widget chips;

  const _CollapsingHeaderDelegate({
    required this.topInset,
    required this.top,
    required this.chips,
  });

  static const double _pad = 10;
  static const double _topH = 52 + 14 + 48;
  static const double _chipsH = 52;

  @override
  double get maxExtent => topInset + _pad + _topH + 12 + _chipsH + _pad;

  @override
  double get minExtent => topInset + 6 + _chipsH + _pad;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final range = maxExtent - minExtent;
    final progress = range <= 0 ? 0.0 : (shrinkOffset / range).clamp(0.0, 1.0).toDouble();

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: Stack(
        children: [
          const Positioned.fill(child: AuroraBackground(intensity: 0.9)),
          Positioned(
            left: 20,
            right: 12,
            top: topInset + _pad,
            height: _topH,
            child: Opacity(
              opacity: 1 - progress,
              child: IgnorePointer(
                ignoring: progress > 0.5,
                child: top,
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: _pad,
            height: _chipsH,
            child: chips,
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _CollapsingHeaderDelegate oldDelegate) => true;
}
