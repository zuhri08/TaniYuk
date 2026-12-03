import 'package:flutter/material.dart';

class TipsTrikScreen extends StatefulWidget {
  const TipsTrikScreen({super.key});

  @override
  State<TipsTrikScreen> createState() => _TipsTrikScreenState();
}

class _TipsTrikScreenState extends State<TipsTrikScreen> {
  int _selectedChip = 0;
  final List<String> _categories = ['Semua', 'Budidaya', 'Perawatan', 'Hama'];
  String _searchQuery = '';

  void _showArticleDetailModal({
    required String title,
    required String category,
    required String readTime,
    required String content,
    required String author,
    required IconData icon,
    required Color color,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(22.0),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        category,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF132E25),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F2937),
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.menu_book_rounded, size: 14, color: Colors.grey),
                    const SizedBox(width: 6),
                    Text(
                      '$author • $readTime',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 12),
                Text(
                  content,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF374151),
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        const SnackBar(
                          content: Text('📌 Artikel berhasil disimpan ke Konten Tersimpan!'),
                          backgroundColor: Color(0xFF132E25),
                        ),
                      );
                    },
                    icon: const Icon(Icons.bookmark_add_rounded, size: 20),
                    label: const Text('Simpan Artikel Ini', style: TextStyle(fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF132E25),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF4E1),
      appBar: AppBar(
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'Tips & Trik',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Ilmu baru untuk hasil panen lebih baik',
              style: TextStyle(color: Colors.white70, fontSize: 11),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search Bar
            TextField(
              onChanged: (val) {
                setState(() {
                  _searchQuery = val.trim().toLowerCase();
                });
              },
              decoration: InputDecoration(
                hintText: 'Temukan tips bertani...',
                hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
                prefixIcon: const Icon(Icons.search_rounded, color: Colors.grey),
                suffixIcon: const Icon(Icons.tune_rounded, color: Color(0xFF132E25)),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade200),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Categories Filter Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(_categories.length, (index) {
                  final isSelected = _selectedChip == index;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: ChoiceChip(
                      label: Text(_categories[index]),
                      selected: isSelected,
                      selectedColor: const Color(0xFF132E25),
                      backgroundColor: Colors.white,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : const Color(0xFF4B5563),
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        fontSize: 13,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      side: BorderSide(color: Colors.grey.shade200),
                      onSelected: (selected) {
                        setState(() {
                          _selectedChip = index;
                        });
                      },
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 20),

            // Panduan Pilihan Featured Banner (Klik untuk Buka)
            GestureDetector(
              onTap: () {
                _showArticleDetailModal(
                  title: 'Rahasia Tanaman Subur dan Panen Melimpah',
                  category: 'PANDUAN PILIHAN',
                  readTime: '5 menit baca',
                  author: 'Tim Ahli TaniYuk',
                  color: Colors.amber.shade200,
                  icon: Icons.menu_book_rounded,
                  content:
                      'Pertanian yang produktif membutuhkan pemahaman dasar mengenai 4 pilar utama: Kualitas Tanah, Manajemen Air, Pemupukan Berimbang, dan Pengendalian Hama Hayati.\n\n'
                      '1. Pengolahan Tanah Humus:\n'
                      'Pastikan pH tanah berada di kisaran 6.0 - 7.0. Tambahkan pupuk kandang atau kompos terdekomposisi sempurna saat pengolahan bedengan.\n\n'
                      '2. Jadwal Penyiraman Konsisten:\n'
                      'Lakukan penyiraman pada pagi hari pukul 06.00 - 08.00 WIB untuk mencegah pembusukan akar dan penguapan berlebih.\n\n'
                      '3. Rotasi Tanaman:\n'
                      'Selalu selingi tanaman kacang-kacangan setelah panen padi atau tomat untuk mengembalikan ikatan Nitrogen alami di dalam tanah.',
                );
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF132E25), Color(0xFF428475)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [
                    BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade400,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'PANDUAN PILIHAN',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1F2937),
                            ),
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white70, size: 14),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Rahasia Tanaman Subur\ndan Panen Melimpah',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: const [
                        Icon(Icons.menu_book_rounded, color: Colors.white70, size: 14),
                        SizedBox(width: 6),
                        Text(
                          'Tim TaniYuk • 5 menit baca (Ketuk untuk membaca)',
                          style: TextStyle(fontSize: 11, color: Colors.white70, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Artikel Terbaru Section Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                Text(
                  'Artikel Terbaru',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F2937),
                  ),
                ),
                Text(
                  'Ketuk untuk baca',
                  style: TextStyle(fontSize: 12, color: Color(0xFF132E25), fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 14),

            _articleCard(
              title: 'Cara Membuat Pupuk Organik Sendiri',
              readTime: 'Hama & Penyakit • 5 menit baca',
              color: Colors.green.shade100,
              icon: Icons.eco_outlined,
              onTap: () {
                _showArticleDetailModal(
                  title: 'Cara Membuat Pupuk Organik Sendiri',
                  category: 'Hama & Penyakit',
                  readTime: '5 menit baca',
                  author: 'Tim Peneliti TaniYuk',
                  color: Colors.green.shade100,
                  icon: Icons.eco_outlined,
                  content:
                      'Membuat Pupuk Organik Cair (POC) dari limbah rumah tangga & pertanian sangat mudah dan hemat biaya.\n\n'
                      'Bahan-bahan:\n'
                      '• Jerami / Daun Hijauan (2 kg)\n'
                      '• Air Cucian Beras (5 Liter)\n'
                      '• Gula Merah (250 gram)\n'
                      '• Bio-Dekomposer EM4 (100 ml)\n\n'
                      'Langkah Pembuatan:\n'
                      '1. Cincang halus bahan organik dan masukkan ke dalam wadah ember kedap udara.\n'
                      '2. Larutkan gula merah dan EM4 ke dalam air cucian beras, lalu tuangkan ke ember.\n'
                      '3. Tutup rapat dan fermentasi selama 14 hari. Buka penutup setiap 2 hari sekali untuk membuang gas.\n'
                      '4. Saring cairan pupuk. Encerkan 100 ml POC dengan 5 Liter air bersih sebelum disemprotkan ke daun.',
                );
              },
            ),
            const SizedBox(height: 12),

            _articleCard(
              title: 'Kenali Hama Sebelum Menyerang',
              readTime: 'Hama & Penyakit • 4 menit baca',
              color: Colors.amber.shade100,
              icon: Icons.bug_report_outlined,
              onTap: () {
                _showArticleDetailModal(
                  title: 'Kenali Hama Sebelum Menyerang',
                  category: 'Hama & Penyakit',
                  readTime: '4 menit baca',
                  author: 'Tim Entomologi TaniYuk',
                  color: Colors.amber.shade100,
                  icon: Icons.bug_report_outlined,
                  content:
                      'Pencegahan hama sejak dini jauh lebih efektif dibandingkan pengobatan saat tanaman sudah terinfeksi parah.\n\n'
                      'Gejala Utama Hama Umum:\n'
                      '1. Kutu Daun (Aphids): Daun melengkung dan menguning akibat cairan sel dihisap.\n'
                      '2. Patek / Antraknosa: Bercak busuk cokelat kehitaman melingkar pada buah cabai/tomat.\n'
                      '3. Ulat Grayak: Terdapat lubang gerek pada daun muda.\n\n'
                      'Pencegahan Nabati:\n'
                      'Semprotkan pestisida nabati dari ekstrak serai wangi, bawang putih, dan lengkuas 3 hari sekali pada sore hari.',
                );
              },
            ),
            const SizedBox(height: 12),

            _articleCard(
              title: 'Teknik Penyiraman yang Tepat',
              readTime: 'Budidaya • 3 menit baca',
              color: Colors.blue.shade100,
              icon: Icons.water_drop_outlined,
              onTap: () {
                _showArticleDetailModal(
                  title: 'Teknik Penyiraman yang Tepat',
                  category: 'Budidaya',
                  readTime: '3 menit baca',
                  author: 'Tim Agronomi TaniYuk',
                  color: Colors.blue.shade100,
                  icon: Icons.water_drop_outlined,
                  content:
                      'Penyiraman yang salah dapat memicu serangan jamur dan pembusukan akar tanaman.\n\n'
                      'Prinsip Utama Penyiraman:\n'
                      '1. Siram langsung pada piringan tanah di sekitar akar, bukan pada daun tanaman.\n'
                      '2. Hindari penyiraman malam hari karena kelembapan berlebih memicu spora jamur Alternaria.\n'
                      '3. Gunakan mulsa jerami atau mulsa plastik untuk menjaga kelembapan tanah di musim kemarau.',
                );
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _articleCard({
    required String title,
    required String readTime,
    required Color color,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    if (_searchQuery.isNotEmpty && !title.toLowerCase().contains(_searchQuery)) {
      return const SizedBox.shrink();
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: const [
            BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2)),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: const Color(0xFF132E25), size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1F2937),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    readTime,
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}
