import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../widgets/fx.dart';

/// Satu catatan aktivitas. Semua isinya bisa diubah (diedit).
class CatatanItem {
  String title;
  DateTime waktu;
  String description;
  String kategori;

  CatatanItem({
    required this.title,
    required this.waktu,
    required this.description,
    required this.kategori,
  });
}

class _Kat {
  final Color bg;
  final Color fg;
  final IconData icon;
  const _Kat(this.bg, this.fg, this.icon);
}

const Map<String, _Kat> _kategoriMap = {
  'Perawatan': _Kat(Color(0xFFE0F2FE), Color(0xFF1E40AF), Icons.water_drop_outlined),
  'Pemupukan': _Kat(Color(0xFFFEF3C7), Color(0xFF92400E), Icons.compost_rounded),
  'Pengecekan': _Kat(Color(0xFFFEE2E2), Color(0xFF991B1B), Icons.bug_report_outlined),
  'Panen': _Kat(Color(0xFFD7F2E4), Color(0xFF2C5E4A), Icons.eco_outlined),
};

const List<String> _bulan = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

String _two(int v) => v.toString().padLeft(2, '0');

String _formatTanggal(DateTime d) => '${_two(d.day)} ${_bulan[d.month - 1]} ${d.year}';

String _formatJam(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';

String _formatWaktu(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Hari ini, ${_formatJam(d)}';
  if (diff == 1) return 'Kemarin, ${_formatJam(d)}';
  return '${_formatTanggal(d)}, ${_formatJam(d)}';
}

class CatatanAktivitasScreen extends StatefulWidget {
  const CatatanAktivitasScreen({super.key});

  @override
  State<CatatanAktivitasScreen> createState() => _CatatanAktivitasScreenState();
}

class _CatatanAktivitasScreenState extends State<CatatanAktivitasScreen> {
  int _selectedChip = 0;
  final List<String> _filters = ['Semua', 'Perawatan', 'Panen', 'Pemupukan', 'Pengecekan'];
  String _searchQuery = '';

  late final List<CatatanItem> _catatanList = _seed();

  static List<CatatanItem> _seed() {
    final now = DateTime.now();
    return [
      CatatanItem(
        title: 'Penyiraman Lahan Tomat',
        waktu: DateTime(now.year, now.month, now.day, 7, 0),
        description: 'Penyiraman pagi selesai. Kondisi tanah lembap, tanaman tumbuh baik.',
        kategori: 'Perawatan',
      ),
      CatatanItem(
        title: 'Pemupukan Lahan Cabai',
        waktu: DateTime(now.year, now.month, now.day, 8, 30).subtract(const Duration(days: 1)),
        description: 'Pupuk organik 10 kg diberikan merata pada lahan cabai.',
        kategori: 'Pemupukan',
      ),
      CatatanItem(
        title: 'Pengecekan Hama',
        waktu: DateTime(2026, 10, 10, 16, 0),
        description: 'Ditemukan ulat pada beberapa daun. Lakukan penanganan besok pagi.',
        kategori: 'Pengecekan',
      ),
      CatatanItem(
        title: 'Panen Tomat Musim Pertama',
        waktu: DateTime(2026, 10, 5, 9, 0),
        description: 'Hasil panen 45 kg tomat segar kualitas A.',
        kategori: 'Panen',
      ),
    ];
  }

  List<CatatanItem> get _filteredList {
    final q = _searchQuery.toLowerCase();
    final list = _catatanList.where((item) {
      final filterTag = _filters[_selectedChip];
      final matchesFilter = filterTag == 'Semua' || item.kategori == filterTag;
      final matchesQuery = q.isEmpty ||
          item.title.toLowerCase().contains(q) ||
          item.description.toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList();
    list.sort((a, b) => b.waktu.compareTo(a.waktu));
    return list;
  }

  // ------------------------------------------------------------
  //  TAMBAH / EDIT
  // ------------------------------------------------------------

  void _openForm({CatatanItem? existing}) {
    final titleController = TextEditingController(text: existing?.title ?? '');
    final descController = TextEditingController(text: existing?.description ?? '');
    String kategori = existing?.kategori ?? 'Perawatan';
    DateTime waktu = existing?.waktu ?? DateTime.now();
    String? titleError;
    final bool isEdit = existing != null;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            const labelStyle = TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF374151),
            );

            InputDecoration deco(String hint, {String? error}) => InputDecoration(
                  hintText: hint,
                  hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
                  errorText: error,
                  filled: true,
                  fillColor: const Color(0xFFF6F8F6),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.moss, width: 1.8),
                  ),
                );

            Widget pickBox(IconData icon, String text, VoidCallback onTap) {
              return Pressable(
                scale: 0.97,
                onTap: onTap,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6F8F6),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Row(
                    children: [
                      Icon(icon, size: 18, color: AppColors.moss),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.forestMid,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                0,
                20,
                MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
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
                          child: Icon(
                            isEdit ? Icons.edit_rounded : Icons.edit_note_rounded,
                            color: AppColors.forestMid,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            isEdit ? 'Edit Catatan' : 'Tambah Catatan',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.forestMid,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, color: Colors.grey),
                          onPressed: () => Navigator.pop(sheetContext),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text('Judul Aktivitas', style: labelStyle),
                    const SizedBox(height: 6),
                    TextField(
                      controller: titleController,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (_) {
                        if (titleError != null) setModalState(() => titleError = null);
                      },
                      decoration: deco('Contoh: Pemupukan Lahan Tomat', error: titleError),
                    ),
                    const SizedBox(height: 16),
                    const Text('Kategori', style: labelStyle),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final entry in _kategoriMap.entries)
                          Pressable(
                            scale: 0.94,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setModalState(() => kategori = entry.key);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                              decoration: BoxDecoration(
                                color: kategori == entry.key ? entry.value.bg : const Color(0xFFF6F8F6),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: kategori == entry.key ? entry.value.fg : Colors.grey.shade300,
                                  width: kategori == entry.key ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    entry.value.icon,
                                    size: 16,
                                    color: kategori == entry.key ? entry.value.fg : Colors.grey,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    entry.key,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: kategori == entry.key ? entry.value.fg : Colors.grey.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text('Waktu Aktivitas', style: labelStyle),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: pickBox(Icons.calendar_month_outlined, _formatTanggal(waktu), () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: waktu,
                              firstDate: DateTime(2020),
                              lastDate: DateTime.now().add(const Duration(days: 365)),
                            );
                            if (picked != null) {
                              setModalState(() {
                                waktu = DateTime(picked.year, picked.month, picked.day, waktu.hour, waktu.minute);
                              });
                            }
                          }),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: pickBox(Icons.schedule_rounded, _formatJam(waktu), () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: TimeOfDay.fromDateTime(waktu),
                            );
                            if (picked != null) {
                              setModalState(() {
                                waktu = DateTime(waktu.year, waktu.month, waktu.day, picked.hour, picked.minute);
                              });
                            }
                          }),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text('Catatan / Detail Aktivitas', style: labelStyle),
                    const SizedBox(height: 6),
                    TextField(
                      controller: descController,
                      maxLines: 4,
                      minLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: deco('Tuliskan detail aktivitas pertanianmu di sini...'),
                    ),
                    const SizedBox(height: 22),
                    Pressable(
                      scale: 0.97,
                      onTap: () {
                        final title = titleController.text.trim();
                        if (title.isEmpty) {
                          setModalState(() => titleError = 'Judul aktivitas tidak boleh kosong');
                          return;
                        }
                        final desc = descController.text.trim().isNotEmpty
                            ? descController.text.trim()
                            : 'Tidak ada detail catatan tambahan.';

                        setState(() {
                          if (existing != null) {
                            existing.title = title;
                            existing.description = desc;
                            existing.kategori = kategori;
                            existing.waktu = waktu;
                          } else {
                            _catatanList.insert(
                              0,
                              CatatanItem(
                                title: title,
                                waktu: waktu,
                                description: desc,
                                kategori: kategori,
                              ),
                            );
                          }
                        });

                        Navigator.pop(sheetContext);
                        final messenger = ScaffoldMessenger.of(this.context);
                        messenger.hideCurrentSnackBar();
                        messenger.showSnackBar(
                          SnackBar(
                            duration: const Duration(seconds: 2),
                            content: Text(isEdit ? 'Catatan diperbarui' : 'Catatan ditambahkan'),
                          ),
                        );
                      },
                      child: Container(
                        height: 52,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          gradient: const LinearGradient(
                            colors: [AppColors.forestMid, AppColors.moss],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: Text(
                          isEdit ? 'Simpan Perubahan' : 'Simpan Catatan',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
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

  // ------------------------------------------------------------
  //  HAPUS (bisa diurungkan)
  // ------------------------------------------------------------

  void _delete(CatatanItem item) {
    final index = _catatanList.indexOf(item);
    if (index < 0) return;
    setState(() => _catatanList.removeAt(index));

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 4),
        content: const Text('Catatan dihapus'),
        action: SnackBarAction(
          label: 'Urungkan',
          textColor: AppColors.lime,
          onPressed: () {
            setState(() {
              _catatanList.insert(index.clamp(0, _catatanList.length).toInt(), item);
            });
          },
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  //  TAMPILAN
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final list = _filteredList;

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _buildHeader(context)),
            SliverToBoxAdapter(child: _buildFilters()),
            SliverToBoxAdapter(child: _buildSummary()),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Catatan Terbaru',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.forestMid,
                        ),
                      ),
                      Text(
                        '${_bulan[DateTime.now().month - 1]} ${DateTime.now().year}',
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Ketuk catatan untuk mengedit, geser ke kiri untuk menghapus',
                    style: TextStyle(fontSize: 11.5, color: Colors.grey),
                  ),
                  const SizedBox(height: 14),
                  if (list.isEmpty) _emptyState(),
                  for (int i = 0; i < list.length; i++)
                    Reveal(
                      key: ObjectKey(list[i]),
                      delay: Duration(milliseconds: (i < 5 ? i : 5) * 70),
                      from: const Offset(0, 0.1),
                      child: _noteCard(list[i]),
                    ),
                ]),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: GlowPulse(
        color: AppColors.lime,
        borderRadius: BorderRadius.circular(28),
        child: Pressable(
          onTap: () => _openForm(),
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
                Icon(Icons.add_rounded, color: AppColors.lime, size: 22),
                SizedBox(width: 8),
                Text(
                  'Tambah Catatan',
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

  Widget _buildHeader(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
      child: Stack(
        children: [
          const Positioned.fill(child: AuroraBackground(intensity: 0.9)),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 12, 18),
              child: Column(
                children: [
                  Row(
                    children: [
                      GlassIconButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: 'Kembali',
                        onTap: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Catatan Tani',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              'Rekam aktivitas, pantau perkembangan',
                              style: TextStyle(fontSize: 12, color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                      GlassIconButton(
                        icon: Icons.edit_note_rounded,
                        tooltip: 'Tambah catatan',
                        onTap: () => _openForm(),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: SizedBox(
                      height: 48,
                      child: TextField(
                        onChanged: (val) => setState(() => _searchQuery = val),
                        style: const TextStyle(fontSize: 14, color: Color(0xFF1F2937)),
                        decoration: InputDecoration(
                          hintText: 'Cari catatan aktivitas...',
                          hintStyle: const TextStyle(fontSize: 12.5, color: Colors.grey),
                          prefixIcon: const Icon(Icons.search_rounded, color: AppColors.moss),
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
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 14),
      child: SizedBox(
        height: 42,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
          itemCount: _filters.length,
          separatorBuilder: (context, index) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final selected = _selectedChip == index;
            return Pressable(
              scale: 0.94,
              onTap: () {
                if (selected) return;
                HapticFeedback.selectionClick();
                setState(() => _selectedChip = index);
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
                      color: AppColors.forest.withValues(alpha: selected ? 0.30 : 0.07),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 250),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? Colors.white : const Color(0xFF4B5563),
                  ),
                  child: Text(_filters[index]),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSummary() {
    final now = DateTime.now();
    final monthCount = _catatanList
        .where((e) => e.waktu.year == now.year && e.waktu.month == now.month)
        .length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
      child: Reveal(
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              colors: [AppColors.moss, AppColors.forestMid],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.moss.withValues(alpha: 0.30),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.task_alt_rounded, color: AppColors.lime, size: 22),
                  ),
                  const SizedBox(width: 14),
                  CountUp(
                    value: monthCount.toDouble(),
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Aktivitas Bulan Ini',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Total ${_catatanList.length} catatan tersimpan',
                          style: const TextStyle(fontSize: 11.5, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in _kategoriMap.entries)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(entry.value.icon, size: 14, color: AppColors.mint),
                          const SizedBox(width: 5),
                          Text(
                            '${entry.key} ${_catatanList.where((e) => e.kategori == entry.key).length}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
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
            child: const Icon(Icons.notes_rounded, size: 34, color: AppColors.forestMid),
          ),
          const SizedBox(height: 12),
          const Text(
            'Belum ada catatan aktivitas',
            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.forestMid),
          ),
          const SizedBox(height: 4),
          const Text(
            'Ketuk "Tambah Catatan" untuk mulai mencatat.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _noteCard(CatatanItem item) {
    final k = _kategoriMap[item.kategori] ?? _kategoriMap['Perawatan']!;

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
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
        ),
        onDismissed: (_) => _delete(item),
        child: Pressable(
          scale: 0.98,
          onTap: () => _openForm(existing: item),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: AppShadows.card,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: k.bg,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(k.icon, color: k.fg, size: 23),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          item.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.forestMid,
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(Icons.schedule_rounded, size: 12, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text(
                            _formatWaktu(item.waktu),
                            style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item.description,
                        style: const TextStyle(fontSize: 13, color: Color(0xFF4B5563), height: 1.4),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: k.bg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          item.kategori,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: k.fg,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Menu catatan',
                  icon: const Icon(Icons.more_vert_rounded, color: Colors.grey, size: 20),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  onSelected: (value) {
                    if (value == 'edit') {
                      _openForm(existing: item);
                    } else if (value == 'hapus') {
                      _delete(item);
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem<String>(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 18, color: AppColors.moss),
                          SizedBox(width: 10),
                          Text('Edit'),
                        ],
                      ),
                    ),
                    PopupMenuItem<String>(
                      value: 'hapus',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline_rounded, size: 18, color: Colors.red),
                          SizedBox(width: 10),
                          Text('Hapus'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
